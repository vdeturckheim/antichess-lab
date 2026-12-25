// Independent public Syzygy WDL checks and Shakmaty legal replay.
// Every probe assumes a fresh clock. Only the custom DP proves distances.
use shakmaty::{CastlingMode, Color, Position, fen::Fen, uci::UciMove, variant::Antichess};
use shakmaty_syzygy::{Tablebase, Wdl};
use std::{
    collections::{BTreeMap, HashSet},
    env, fs,
    path::Path,
};
fn parse(fen: &str) -> Antichess {
    fen.parse::<Fen>()
        .unwrap()
        .into_position(CastlingMode::Standard)
        .unwrap()
}
fn index(w: Wdl) -> usize {
    match w {
        Wdl::Win => 0,
        Wdl::CursedWin => 1,
        Wdl::Draw => 2,
        Wdl::BlessedLoss => 3,
        Wdl::Loss => 4,
    }
}
fn n(x: &str) -> usize {
    x.parse().unwrap()
}
#[derive(Default)]
struct Check {
    counts: [usize; 5],
    alternatives: usize,
}
struct Test {
    tb: Tablebase<Antichess>,
    report: BTreeMap<String, Check>,
}
impl Test {
    fn probe(&mut self, label: &str, p: &Antichess) -> Wdl {
        let w = self.tb.probe_wdl_after_zeroing(p).unwrap();
        self.report.entry(label.into()).or_default().counts[index(w)] += 1;
        w
    }
    fn white_wins(&mut self, label: &str, p: &Antichess) {
        let expected = if p.turn() == Color::White {
            Wdl::Win
        } else {
            Wdl::Loss
        };
        assert_eq!(self.probe(label, p), expected);
        if p.us().is_empty() {
            return;
        }
        let legal = p.legal_moves();
        assert!(!legal.is_empty());
        // Among moves compatible with a real-clock win, at least one
        // White continuation wins even if given a fresh clock. At a Black
        // turn every reply must leave White winning with a fresh clock.
        let mut best = 0;
        for &m in &legal {
            let mut child = p.clone();
            child.play_unchecked(m);
            best = best.max(index(self.tb.probe_wdl_after_zeroing(&child).unwrap()));
        }
        assert_eq!(4 - best, index(expected));
        self.report.get_mut(label).unwrap().alternatives += legal.len();
    }
    fn trace(&mut self, label: &str, src: &Path, d: usize, first: bool) {
        let mut p = parse("7K/6K1/8/B7/8/8/8/k3B3 w - - 4 1");
        let mut h = if first { 4 } else { 0 };
        let csv = fs::read_to_string(src.join(format!("{label}.csv"))).unwrap();
        let mut seen = HashSet::new();
        for (i, l) in csv.lines().skip(1).enumerate() {
            let row: Vec<_> = l.split(',').collect();
            let (move_text, cap) = if first {
                assert_eq!((n(row[0]), n(row[1]), n(row[2])), (i + 1, h, d - 1 - i));
                (row[3], row[4])
            } else {
                let q = parse(row[0]);
                if i == 0 {
                    p = q.clone();
                }
                assert_eq!(q, p);
                assert_eq!(n(row[0].split_whitespace().nth(4).unwrap()), h);
                assert_eq!(n(row[1]), d - i);
                assert_eq!(n(row[2]), p.legal_moves().len());
                (row[4], row[5])
            };
            assert!(seen.insert(p.clone()));
            self.white_wins(label, &p);
            let action = move_text.parse::<UciMove>().unwrap().to_move(&p).unwrap();
            assert_eq!(usize::from(action.is_capture()), n(cap));
            h = if action.is_capture() { 0 } else { h + 1 };
            assert!(h < 100);
            p.play_unchecked(action);
        }
        assert_eq!(seen.len(), d);
        self.white_wins(label, &p);
        if first {
            assert_eq!(p.board().occupied().count(), 4);
            assert_eq!(h, 0);
        } else {
            assert!(p.us().is_empty());
        }
    }
    fn first(&mut self, src: &Path, material: &str, depths: &[usize]) {
        let key = format!("{material}-first");
        let lines = fs::read_to_string(src.join(format!("{key}.csv"))).unwrap();
        let mut current = None;
        let mut seen = HashSet::new();
        let (mut example, mut ply) = (0, 0);
        for line in lines.lines().skip(1) {
            let r: Vec<_> = line.split(',').collect();
            let depth = depths[example];
            assert_eq!(n(r[0]), 1 + example);
            let mut p = parse(r[1]);
            if ply == 0 {
                seen.clear();
                assert_eq!(self.probe("quiet-extrema", &p), Wdl::CursedWin);
            } else {
                assert_eq!(Some(&p), current.as_ref());
            }
            assert!(seen.insert(p.clone()));
            assert_eq!(n(r[2]), depth - ply);
            let score = self.probe(&key, &p);
            if p.turn() == Color::White {
                assert!(index(score) < 2)
            } else {
                assert!(index(score) > 2)
            }
            let legal = p.legal_moves();
            assert_eq!(n(r[3]), legal.len());
            let mut best = 0;
            for &m in &legal {
                let mut q = p.clone();
                q.play_unchecked(m);
                best = best.max(index(self.tb.probe_wdl_after_zeroing(&q).unwrap()));
            }
            if p.turn() == Color::White {
                assert!(best > 2)
            } else {
                assert!(best < 2)
            }
            self.report.get_mut(&key).unwrap().alternatives += legal.len();
            let m = r[5].parse::<UciMove>().unwrap().to_move(&p).unwrap();
            assert_eq!(m.is_capture(), ply == depth - 1);
            assert_eq!(usize::from(m.is_capture()), n(r[6]));
            p.play_unchecked(m);
            if m.is_capture() {
                assert!(index(self.probe(&key, &p)) < 2);
            }
            current = Some(p);
            ply += 1;
            if ply == depth {
                example += 1;
                ply = 0;
            }
        }
        assert_eq!((example, ply), (depths.len(), 0));
    }
    fn diversion(&mut self, src: &Path) {
        let mut p = parse("7K/6K1/8/8/8/8/8/rk1N4 w - - 0 1");
        let mut seen = HashSet::new();
        let mut choices = HashSet::new();
        let mut successes = 0;
        let data = fs::read_to_string(src.join("diversion.csv")).unwrap();
        for line in data.lines().skip(1) {
            let r: Vec<_> = line.split(',').collect();
            let ply = n(r[0]);
            assert_eq!(ply, n(r[1]) + 1);
            assert_eq!(ply + n(r[2]), 177);
            let m = r[4].parse::<UciMove>().unwrap().to_move(&p).unwrap();
            assert!(!m.is_capture());
            let mut q = p.clone();
            q.play_unchecked(m);
            let value = r[5].parse::<i32>().unwrap();
            let after = self.probe("diversion", &q);
            let sign = match index(after) {
                0 | 1 => 1,
                2 => 0,
                _ => -1,
            };
            assert_eq!(
                sign,
                if q.turn() == Color::White {
                    value.signum()
                } else {
                    -value.signum()
                }
            );
            if ply < 123 {
                assert!(seen.insert(p));
                assert_eq!(ply, seen.len());
                assert_eq!((r[6], r[7]), ("1", "1"));
                p = q;
            } else {
                assert_eq!(ply, 123);
                assert!(choices.insert(r[4]));
                if r[6] == "1" {
                    successes += 1;
                    assert_eq!(r[4], "g2f4");
                }
            }
        }
        assert_eq!(p, parse("8/r7/8/2K5/8/4K3/6N1/1k6 w - - 122 62"));
        assert_eq!(choices.len(), p.legal_moves().len());
        assert_eq!(successes, 1);
    }
    fn lifts(&mut self, src: &Path) {
        let data = fs::read_to_string(src.join("threshold-lifts.csv")).unwrap();
        let mut roots = HashSet::new();
        let mut children = HashSet::new();
        for line in data.lines().skip(1) {
            let r: Vec<_> = line.split(',').collect();
            let mut p = parse(r[0]);
            assert!(roots.insert(p.clone()));
            assert_eq!(self.probe("threshold-lifts", &p), Wdl::BlessedLoss);
            assert_eq!(p.legal_moves().len(), 1);
            let m = r[1].parse::<UciMove>().unwrap().to_move(&p).unwrap();
            assert!(m.is_capture());
            p.play_unchecked(m);
            assert_eq!(p, parse(r[2]));
            if children.insert(p.clone()) {
                assert_eq!(self.probe("threshold-children", &p), Wdl::CursedWin);
            }
        }
        assert_eq!(roots.len(), 880);
        assert_eq!(children.len(), 40);
    }
    fn ties(&mut self, src: &Path) {
        let examples = fs::read_to_string(src.join("ties.csv")).unwrap();
        let mut roots = HashSet::new();
        for line in examples.lines().skip(1) {
            let p = parse(line.split(',').next().unwrap());
            let expected = if p.turn() == Color::White {
                Wdl::Loss
            } else {
                Wdl::Win
            };
            assert_eq!(self.probe("ties", &p), expected);
            assert!(roots.insert(p));
        }
        let lines = fs::read_to_string(src.join("ties-line.csv")).unwrap();
        let mut current = None;
        let mut seen = HashSet::new();
        for (i, line) in lines.lines().skip(1).enumerate() {
            let r: Vec<_> = line.split(',').collect();
            let mut p = parse(r[0]);
            if let Some(ref old) = current {
                assert_eq!(&p, old)
            } else {
                assert!(roots.contains(&p));
            }
            assert_eq!(n(r[0].split_whitespace().nth(4).unwrap()), i);
            assert!(seen.insert(p.clone()));
            let expected = if p.turn() == Color::White {
                Wdl::Loss
            } else {
                Wdl::Win
            };
            assert_eq!(self.probe("ties-line", &p), expected);
            let m = r[4].parse::<UciMove>().unwrap().to_move(&p).unwrap();
            assert!(!m.is_capture());
            p.play_unchecked(m);
            current = Some(p);
        }
        assert_eq!(seen.len(), 100);
        let p = current.unwrap();
        assert!(!p.legal_moves().is_empty());
        assert_eq!(self.probe("ties-line", &p), Wdl::Win);
    }
    fn clocks(&mut self, path: &str) {
        let rows = fs::read_to_string(path).unwrap();
        for line in rows.lines().skip(1) {
            let r: Vec<_> = line.split(',').collect();
            let h = n(r[3]);
            let win = r[2] == "win";
            for (j, label) in [(12, "delay"), (13, "hidden")] {
                if r[j].is_empty() {
                    continue;
                }
                assert_eq!(n(r[j].split_whitespace().nth(4).unwrap()), h);
                assert_eq!(r[j].split_whitespace().nth(1), Some(r[1]));
                let key = format!("{label}-{}", if h == 0 { "fresh" } else { "later" });
                let score = self.probe(&key, &parse(r[j]));
                let strong = if win { Wdl::Win } else { Wdl::Loss };
                let weak = if win {
                    Wdl::CursedWin
                } else {
                    Wdl::BlessedLoss
                };
                // A later draw might have been decisive at clock zero.
                if j == 12 {
                    assert_eq!(score, strong, "{}", r[j]);
                } else if h == 0 {
                    assert_eq!(score, weak, "{}", r[j]);
                } else {
                    assert!(score == strong || score == weak, "{}", r[j]);
                }
            }
        }
    }
}
fn main() {
    let args: Vec<_> = env::args().collect();
    assert!(
        args.len() >= 4,
        "usage: check-clock TABLES RESULTS CLOCKS.csv ..."
    );
    let src = Path::new(&args[2]);
    let mut tb = Tablebase::<Antichess>::new();
    assert_eq!(tb.add_directory(&args[1]).unwrap(), 1260);
    let mut test = Test {
        tb,
        report: BTreeMap::new(),
    };
    for file in ["bbkk", "longest-positions"] {
        let block = fs::read_to_string(src.join(format!("{file}.csv"))).unwrap();
        for line in block.lines().skip(1) {
            test.white_wins(file, &parse(line.split(',').next().unwrap()));
        }
    }
    test.trace("bbkk-line", src, 96, true);
    test.trace("longest-line", src, 144, false);
    test.trace("delay-line", src, 140, false);
    test.ties(src);
    test.lifts(src);
    test.diversion(src);
    let horizon = fs::read_to_string(src.join("horizon.csv")).unwrap();
    for line in horizon.lines().skip(1) {
        let f = line.rsplit(',').next().unwrap();
        if !f.is_empty() {
            let p = parse(f);
            let expected = if p.turn() == Color::White {
                Wdl::CursedWin
            } else {
                Wdl::BlessedLoss
            };
            assert_eq!(test.probe("horizon", &p), expected);
        }
    }
    test.first(src, "threshold", &[144; 5]);
    test.first(src, "NKKvRK", &[112; 3]);
    test.first(src, "RKKvNK", &[110]);
    test.first(src, "policy", &[152, 162]);
    for (mat, d) in [("NKKvRK", 176), ("RKKvNK", 144)] {
        test.trace(&format!("{mat}-line"), src, d, false);
        let summary = fs::read_to_string(src.join(format!("{mat}-summary.csv"))).unwrap();
        for line in summary.lines().skip(1) {
            let r: Vec<_> = line.split(',').collect();
            if n(r[0]) >= 100 && n(r[3]) != 0 {
                let p = parse(r[8]);
                let expected = if p.turn() == Color::White {
                    Wdl::CursedWin
                } else {
                    Wdl::BlessedLoss
                };
                assert_eq!(test.probe("missed-first-capture", &p), expected);
            }
        }
    }
    for path in &args[3..] {
        test.clocks(path);
    }
    println!("source,position_visits,legal_alternatives,win,cursed_win,draw,blessed_loss,loss");
    for (label, a) in test.report {
        let [w, c, d, b, l] = a.counts;
        println!(
            "{label},{},{},{w},{c},{d},{b},{l}",
            w + c + d + b + l,
            a.alternatives
        );
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn all_forced_lifts_reach_the_claimed_child() {
        let mut parents = HashSet::new();
        let mut children = HashSet::new();
        for line in include_str!("results/threshold-lifts.csv").lines().skip(1) {
            let r: Vec<_> = line.split(',').collect();
            let mut p = parse(r[0]);
            assert!(parents.insert(p.clone()));
            let legal = p.legal_moves();
            assert_eq!(legal.len(), 1);
            assert!(legal[0].is_capture());
            p.play_unchecked(legal[0]);
            assert_eq!(p, parse(r[2]));
            children.insert(p);
        }
        assert_eq!((parents.len(), children.len()), (880, 40));
    }

    #[test]
    fn tied_policy_lines_cross_the_clock() {
        for (kind, plies) in [(1, 152), (2, 162)] {
            let mut p = parse("7K/6K1/8/8/8/8/8/rk1N4 w - - 0 1");
            let mut seen = HashSet::new();
            for line in include_str!("results/policy-first.csv").lines().skip(1) {
                let r: Vec<_> = line.split(',').collect();
                if n(r[0]) != kind {
                    continue;
                }
                assert_eq!(p, parse(r[1]));
                assert_eq!(n(r[2]), plies - seen.len());
                assert_eq!(n(r[2]), n(r[7 + kind]));
                assert!(seen.insert(p.clone()));
                let m = r[5].parse::<UciMove>().unwrap().to_move(&p).unwrap();
                assert_eq!(m.is_capture(), seen.len() == plies);
                p.play_unchecked(m);
            }
            assert_eq!(seen.len(), plies);
        }
    }

    #[test]
    fn full_clocked_longest_line() {
        let mut p = parse("8/6K1/8/3N4/r7/8/8/k6K w - - 0 1");
        let mut seen = HashSet::new();
        let mut h = 0;
        for line in include_str!("results/NKKvRK-line.csv").lines().skip(1) {
            let r: Vec<_> = line.split(',').collect();
            assert_eq!(p, parse(r[0]));
            assert_eq!(n(r[1]), 176 - seen.len());
            assert_eq!(p.legal_moves().len(), n(r[2]));
            assert!(seen.insert(p.clone()));
            let m = r[4].parse::<UciMove>().unwrap().to_move(&p).unwrap();
            h = if m.is_capture() { 0 } else { h + 1 };
            assert!(h < 100);
            p.play_unchecked(m);
        }
        assert_eq!(seen.len(), 176);
        assert_eq!(p.turn(), Color::White);
        assert!(p.us().is_empty());
    }
}
