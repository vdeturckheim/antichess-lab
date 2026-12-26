use shakmaty::{CastlingMode, Color, EnPassantMode, Position, fen::Fen, variant::Antichess};
use shakmaty_syzygy::{Tablebase, Wdl};
use std::collections::HashSet;
fn walk(t: &Tablebase<Antichess>, p: Antichess, seen: &mut HashSet<Antichess>, depth: usize) {
    if !seen.insert(p.clone()) || p.is_game_over() {
        return;
    }
    assert!(depth < 500);
    let mut moves = p.legal_moves();
    if p.turn() == Color::Black {
        let m = moves
            .iter()
            .copied()
            .find(|&m| {
                let mut q = p.clone();
                q.play_unchecked(m);
                let ms = q.legal_moves();
                ms.first().is_some_and(|x| x.is_capture())
                    && t.probe_wdl_after_zeroing(&q).unwrap() == Wdl::Loss
            })
            .unwrap_or_else(|| t.best_move(&p).unwrap().unwrap().0);
        println!(
            "{} {}",
            Fen::from_position(&p, EnPassantMode::Always),
            m.to_uci(CastlingMode::Standard)
        );
        moves.clear();
        moves.push(m);
    }
    for m in moves {
        let mut q = p.clone();
        q.play_unchecked(m);
        walk(t, q, seen, depth + 1)
    }
}
fn main() {
    let mut t = Tablebase::<Antichess>::new();
    for d in std::env::args().skip(2) {
        t.add_directory(d).unwrap();
    }
    let p: Antichess = std::env::args()
        .nth(1)
        .unwrap()
        .parse::<Fen>()
        .unwrap()
        .into_position(CastlingMode::Standard)
        .unwrap();
    assert_eq!(t.probe_wdl_after_zeroing(&p).unwrap(), Wdl::Win);
    let mut s = HashSet::new();
    walk(&t, p, &mut s, 0);
    eprintln!("{}", s.len());
}
