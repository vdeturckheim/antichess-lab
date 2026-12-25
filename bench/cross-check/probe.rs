// Replay five-piece examples using an independent move generator and public
// Syzygy data. No project move generation, rank indexing, or material aliases.
use shakmaty::{CastlingMode, Color, Position, Role, fen::Fen, uci::UciMove, variant::Antichess};
use shakmaty_syzygy::{Tablebase, Wdl};
use std::{
    collections::{BTreeMap, BTreeSet, HashSet},
    env, fs,
};

fn material(p: &Antichess) -> String {
    let mut name = String::new();
    for side in [Color::White, Color::Black] {
        if side == Color::Black {
            name.push('v');
        }
        for role in [
            Role::Knight,
            Role::Bishop,
            Role::Rook,
            Role::Queen,
            Role::King,
        ] {
            for _ in p.board().by_role(role) & p.board().by_color(side) {
                name.push(role.char().to_ascii_uppercase());
            }
        }
    }
    name
}
fn sign(w: Wdl) -> i8 {
    match w {
        Wdl::Win | Wdl::CursedWin => 1,
        Wdl::Draw => 0,
        Wdl::Loss | Wdl::BlessedLoss => -1,
    }
}
#[derive(Default)]
struct Stats {
    positions: usize,
    choices: usize,
    cursed: usize,
    blessed: usize,
}
fn verify(tb: &Tablebase<Antichess>, row: &[&str], trace: Option<&str>) -> (Wdl, Stats) {
    let mut p: Antichess = row[7]
        .parse::<Fen>()
        .unwrap()
        .into_position(CastlingMode::Standard)
        .unwrap();
    assert_eq!(material(&p), row[0]);
    assert_eq!(p.turn().char().to_string(), row[1]);
    assert_eq!(p.board().occupied().count(), 5);
    assert!(row[7].ends_with(" - - 0 1"));
    let depth = row[5].parse::<usize>().unwrap();
    let mut expected = if depth % 2 == 0 { 1 } else { -1 };
    assert_eq!(row[6], if expected == 1 { "win" } else { "loss" });
    let score = |p: &Antichess| {
        tb.probe_wdl_after_zeroing(p)
            .unwrap_or_else(|err| panic!("{} {} {err}", row[0], row[7]))
    };
    let root = score(&p);
    let mut stats = Stats::default();
    let mut line = trace.unwrap_or("").split_whitespace();
    let mut longest = 0;
    if trace.is_some() {
        assert_eq!(line.next(), Some(row[0]));
        assert_eq!(line.next().unwrap(), format!("unclocked={}", row[6]));
        assert_eq!(line.next().unwrap(), format!("plies={depth}"));
        longest = line
            .next()
            .unwrap()
            .strip_prefix("longest_quiet_run=")
            .unwrap()
            .parse::<usize>()
            .unwrap();
    }
    let mut path = HashSet::new();
    let mut quiet = 0;
    let mut span = 0;
    for ply in 0..=depth {
        assert!(path.insert(p.clone()), "repeated board at ply {ply}");
        let w = if ply == 0 { root } else { score(&p) };
        assert_eq!(
            sign(w),
            expected,
            "sign mismatch at ply {ply} of {:?}: {w:?}",
            row
        );
        stats.positions += 1;
        stats.cursed += usize::from(w == Wdl::CursedWin);
        stats.blessed += usize::from(w == Wdl::BlessedLoss);
        if ply == depth {
            assert!(p.us().is_empty() || p.legal_moves().is_empty());
            assert_eq!(line.next(), None);
            assert_eq!(span, longest);
            break;
        }
        assert!(!p.us().is_empty() && !p.them().is_empty());
        // The maximizing WDL sign follows the side to move. Check every alternative
        // against Syzygy, including losing deviations from a winning line.
        let moves = p.legal_moves();
        let mut best = -2;
        for &m in &moves {
            let mut q = p.clone();
            q.play_unchecked(m);
            best = best.max(-sign(score(&q)));
            stats.choices += 1;
        }
        assert_eq!(best, expected, "Bellman mismatch at ply {ply} of {:?}", row);
        if trace.is_none() {
            break;
        }
        let action = line
            .next()
            .unwrap()
            .parse::<UciMove>()
            .unwrap()
            .to_move(&p)
            .unwrap();
        assert!(moves.contains(&action));
        quiet = if action.is_capture() { 0 } else { quiet + 1 };
        span = span.max(quiet);
        p.play_unchecked(action);
        expected = -expected;
    }
    (root, stats)
}
// Enumerate unordered multisets within each side, fixing White as larger.
fn families(n: usize, symbols: &[u8]) -> Vec<String> {
    if n == 0 {
        return vec![String::new()];
    }
    let mut result = vec![];
    for (i, &piece) in symbols.iter().enumerate() {
        for tail in families(n - 1, &symbols[i..]) {
            result.push(format!("{}{tail}", piece as char));
        }
    }
    result
}
fn classes() -> BTreeSet<String> {
    let mut names = BTreeSet::new();
    for k in [1, 2] {
        for white in families(5 - k, b"NBRQK") {
            for black in families(k, b"NBRQK") {
                names.insert(format!("{white}v{black}"));
            }
        }
    }
    names
}

fn main() {
    let args: Vec<_> = env::args().collect();
    assert!(
        (3..=4).contains(&args.len()),
        "usage: check-five DIR RESULTS.csv [LINES.tsv]"
    );
    let mut tables = Tablebase::<Antichess>::new();
    let files = tables.add_directory(&args[1]).unwrap();
    let partial = env::var_os("CHECK_SUBSET").is_some();
    if !partial {
        assert_eq!(files, 1260, "expected all 2-5 piece pawnless .stbw files");
    }
    let source = fs::read_to_string(&args[2]).unwrap();
    let mut rows = BTreeMap::new();
    for row in source.lines().skip(1) {
        let f: Vec<_> = row.split(',').collect();
        assert_eq!(f.len(), 8);
        assert!(rows.insert((f[0], f[1]), f).is_none());
    }
    let lines = args
        .get(3)
        .map(|s| fs::read_to_string(s).unwrap())
        .unwrap_or_default();
    let mut traces = BTreeMap::new();
    for row in lines.lines() {
        if row.starts_with("material\t") {
            continue;
        }
        let f: Vec<_> = row.split('\t').collect();
        assert_eq!(f.len(), 4);
        let key = (f[0], f[1]);
        assert_eq!(rows[&key][7], f[2], "trace FEN mismatch");
        assert!(traces.insert(key, f[3]).is_none());
    }
    if !partial {
        let expected = classes();
        assert_eq!(expected.len(), 875);
        assert_eq!(rows.len(), 1750);
        for name in expected {
            for turn in ["w", "b"] {
                assert!(
                    rows.contains_key(&(name.as_str(), turn)),
                    "missing {name} {turn}"
                );
            }
        }
    }
    if args.len() == 4 {
        assert_eq!(traces.len(), rows.len());
    }
    assert!(!rows.is_empty());
    eprintln!(
        "{} files, {} positions, {} lines",
        files,
        rows.len(),
        traces.len()
    );
    println!("material,turn,max_plies,expected,syzygy,positions,alternatives,cursed,blessed");
    for (key, row) in rows {
        let (root, s) = verify(&tables, &row, traces.get(&key).copied());
        println!(
            "{},{},{},{},{:?},{},{},{},{}",
            key.0, key.1, row[5], row[6], root, s.positions, s.choices, s.cursed, s.blessed
        );
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn coverage() {
        let names = classes();
        assert_eq!(names.len(), 875);
        assert_eq!(names.iter().filter(|n| n.ends_with("vK")).count(), 70);
        assert!(names.contains("BBQvNK"));
        assert_eq!(sign(Wdl::BlessedLoss), -1);
        assert_eq!(sign(Wdl::CursedWin), 1);
        assert_eq!(sign(Wdl::Draw), 0);
    }
    const ROW: &str = "NNNNvN,w,0,0,0,1,loss,8/8/8/8/8/8/2N5/nNNN4 w - - 0 1";
    fn example(m: &str) -> (Wdl, Stats) {
        let fields = ROW.split(',').collect::<Vec<_>>();
        let trace = format!("NNNNvN unclocked=loss plies=1 longest_quiet_run=0 {m}");
        // Taking the last opponent piece is forced. This probe needs no files.
        verify(&Tablebase::new(), &fields, Some(&trace))
    }
    #[test]
    fn capture_loses() {
        let (w, s) = example("c2a1");
        assert_eq!(w, Wdl::Loss);
        assert_eq!((s.positions, s.choices), (2, 1));
    }
    #[test]
    #[should_panic]
    fn quiet_illegal() {
        example("c2b4");
    }
    #[test]
    #[should_panic]
    fn trailing_move() {
        example("c2a1 a1b3");
    }
}
