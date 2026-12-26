// Validate both turns of each representative with independent movegen.
use shakmaty::{CastlingMode, Color, Position, fen::Fen, uci::UciMove, variant::Antichess};
use shakmaty_syzygy::{Tablebase, Wdl};
use std::{
    collections::{BTreeMap, HashSet},
    env, fs,
};
fn sign(w: Wdl) -> i8 {
    match w {
        Wdl::Win | Wdl::CursedWin => 1,
        Wdl::Draw => 0,
        _ => -1,
    }
}
fn main() {
    let a: Vec<_> = env::args().collect();
    let mut tb = Tablebase::<Antichess>::new();
    assert_eq!(tb.add_directory(&a[1]).unwrap(), 1260);
    let probe = |p: &Antichess| tb.probe_wdl_after_zeroing(p).unwrap();
    let mut starts = BTreeMap::new();
    for row in fs::read_to_string(format!("{}/records.csv", a[2]))
        .unwrap()
        .lines()
        .skip(1)
    {
        let r: Vec<_> = row.split(',').collect();
        for side in [Color::White, Color::Black] {
            let fen = format!("{} {} - - 0 1", r[4], side.char());
            let p: Antichess = fen
                .parse::<Fen>()
                .unwrap()
                .into_position(CastlingMode::Standard)
                .unwrap();
            starts.insert(format!("{}-{}-{}", r[0], r[2], side.char()), p);
        }
    }
    println!("key,root_after_reset,plies,legal_edges,max_quiet");
    for row in fs::read_to_string(format!("{}/proofs.csv", a[2]))
        .unwrap()
        .lines()
        .skip(1)
    {
        let r: Vec<_> = row.split(',').collect();
        let mut p = starts.remove(r[0]).unwrap();
        let root = probe(&p);
        let mut expected = if r[2] == "win" { 1 } else { -1 };
        assert_eq!(sign(root), expected);
        assert_eq!(root == Wdl::CursedWin, r[1] == "unclocked");
        let mut path = HashSet::new();
        let (mut edges, mut quiet, mut longest) = (0, 0, 0);
        for u in r[7].split_whitespace() {
            assert!(path.insert(p.clone()));
            let m = u.parse::<UciMove>().unwrap().to_move(&p).unwrap();
            let mut best = -2;
            for &move_ in &p.legal_moves() {
                let mut q = p.clone();
                q.play_unchecked(move_);
                edges += 1;
                best = best.max(-sign(probe(&q)));
            }
            assert_eq!(best, expected);
            quiet = if m.is_capture() { 0 } else { quiet + 1 };
            longest = longest.max(quiet);
            p.play_unchecked(m);
            expected = -expected;
            assert_eq!(sign(probe(&p)), expected);
        }
        assert!(p.us().is_empty() || p.legal_moves().is_empty());
        assert_eq!(path.len(), r[3].parse::<usize>().unwrap());
        println!("{},{root:?},{},{edges},{longest}", r[0], path.len());
    }
    assert!(starts.is_empty());
}
