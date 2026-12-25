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
