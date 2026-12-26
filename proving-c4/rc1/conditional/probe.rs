use shakmaty::{CastlingMode, Color, EnPassantMode, Position, fen::Fen, variant::Antichess};
use shakmaty_syzygy::{Tablebase, Wdl};
use std::collections::HashSet;
fn step(p: &Antichess, s: &str) -> Antichess {
    let m = p
        .legal_moves()
        .into_iter()
        .find(|m| m.to_uci(CastlingMode::Standard).to_string() == s)
        .expect("illegal move");
    let mut q = p.clone();
    q.play_unchecked(m);
    q
}
fn main() {
    let mut tb = Tablebase::<Antichess>::new();
    tb.add_file(std::env::args_os().nth(1).unwrap()).unwrap();
    let mut p: Antichess = "r1b5/8/np2p3/8/4P3/8/6PP/2N5 b - - 0 20"
        .parse::<Fen>()
        .unwrap()
        .into_position(CastlingMode::Standard)
        .unwrap();
    let prefix = "c8d7 c1e2 a8c8 e2g3 c8f8 g3h1 d7b5";
    for m in prefix.split_whitespace() {
        p = step(&p, m)
    }
    let checked: HashSet<_> = std::fs::read_to_string("proofs.list")
        .unwrap()
        .lines()
        .map(|row| row.split_once(' ').unwrap().1.to_owned())
        .collect();
    let mut frontier = HashSet::new();
    let mut explicit = 0;
    for m in p.legal_moves() {
        let code = m.to_uci(CastlingMode::Standard).to_string();
        let path = format!("{prefix} {code}");
        if code != "h1f2" {
            assert!(checked.contains(&path));
            explicit += 1;
            continue;
        }
        let q = step(&step(&p, &code), "f8f2");
        for n in q.legal_moves() {
            let u = n.to_uci(CastlingMode::Standard).to_string();
            if checked.contains(&format!("{path} f8f2 {u}")) {
                explicit += 1;
                continue;
            }
            let r = step(&step(&q, &u), "f2g2");
            assert!(!r.legal_moves().is_empty());
            for k in r.legal_moves() {
                let v = k.to_uci(CastlingMode::Standard).to_string();
                let z = step(&r, &v);
                let target = if v == "h4h5" {
                    "g2g6"
                } else if z.board().piece_at(shakmaty::Square::H4).is_some() {
                    "g2g5"
                } else {
                    "g2g4"
                };
                let w = step(&z, target);
                assert_eq!(w.legal_moves().len(), 1);
                let a = w.legal_moves()[0];
                assert!(a.is_capture());
                let mut leaf = w.clone();
                leaf.play_unchecked(a);
                assert_eq!(leaf.halfmoves(), 0);
                assert_eq!(leaf.turn(), Color::Black);
                assert_eq!(tb.probe_wdl_after_zeroing(&leaf).unwrap(), Wdl::Win);
                frontier.insert(leaf.clone());
                println!(
                    "{} {} {} {} {}",
                    u,
                    v,
                    target,
                    a.to_uci(CastlingMode::Standard),
                    Fen::from_position(&leaf, EnPassantMode::Always)
                );
            }
        }
    }
    assert_eq!(explicit, 8);
    assert_eq!(frontier.len(), 4);
}
