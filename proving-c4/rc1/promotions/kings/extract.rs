use shakmaty::{Board, CastlingMode, Color, Position, fen::Fen, uci::UciMove, variant::Antichess};
use shakmaty_syzygy::Tablebase;
use std::collections::HashSet;
use std::io::{BufWriter, Write};
type T = Tablebase<Antichess>;
fn walk(
    t: &mut T,
    p: Antichess,
    seen: &mut HashSet<(Board, Color, Option<shakmaty::Square>)>,
    done: &mut HashSet<(Board, Color, Option<shakmaty::Square>)>,
    w: &mut dyn Write,
    depth: usize,
) {
    if !seen.insert((
        p.board().clone(),
        p.turn(),
        p.ep_square(shakmaty::EnPassantMode::Always),
    )) {
        return;
    }
    assert!(depth < 500 && seen.len() < 19100000);
    if seen.len() % 100000 == 0 {
        eprintln!("{} {}", seen.len(), depth)
    }
    if p.is_game_over() {
        return;
    }
    if p.turn() == Color::Black {
        let option = p
            .legal_moves()
            .into_iter()
            .filter_map(|m| {
                let mut q = p.clone();
                q.play_unchecked(m);
                if m.is_zeroing()
                    && done.contains(&(
                        q.board().clone(),
                        q.turn(),
                        q.ep_square(shakmaty::EnPassantMode::Always),
                    ))
                {
                    return Some((0usize, m));
                }
                if q.is_game_over() {
                    return None;
                }
                let replies = q.legal_moves();
                if !m.is_zeroing() && !replies.first().is_some_and(|r| r.is_capture()) {
                    return None;
                }
                if let Ok(shakmaty_syzygy::Wdl::Loss) = t.probe_wdl_after_zeroing(&q) {
                    return Some((
                        replies.len()
                            + if replies.first().unwrap().is_capture() {
                                0
                            } else {
                                20
                            },
                        m,
                    ));
                }
                None
            })
            .min_by_key(|x| x.0);
        let m = if let Some((_, m)) = option {
            m
        } else if p.legal_moves().len() == 1 {
            p.legal_moves()[0]
        } else if let Ok(Some((m, _))) = t.best_move(&p) {
            m
        } else {
            t.add_directory("tables").unwrap();
            if let Ok(Some((m, _))) = t.best_move(&p) {
                m
            } else {
                let a = p
                    .legal_moves()
                    .into_iter()
                    .filter_map(|m| {
                        let mut q = p.clone();
                        q.play_unchecked(m);
                        let dtz = t.probe_dtz(&q).ok()?.ignore_rounding().0;
                        if dtz < 0 && dtz >= -100 {
                            Some((dtz, m))
                        } else {
                            None
                        }
                    })
                    .max_by_key(|x| x.0);
                if let Some((_, m)) = a {
                    m
                } else {
                    loop {
                        match t.best_move(&p) {
                            Ok(best) => break best.unwrap().0,
                            Err(err) => {
                                panic!(
                                    "Missing dependency, please add it under tables and restart: {err:?}"
                                );
                            }
                        }
                    }
                }
            }
        };
        writeln!(w, "{}", UciMove::from_move(m, CastlingMode::Standard)).unwrap();
        let mut q = p.clone();
        q.play_unchecked(m);
        walk(t, q, seen, done, w, depth + 1);
    } else {
        let mut moves = p.legal_moves();
        moves.sort_by_key(|m| UciMove::from_move(*m, CastlingMode::Standard).to_string());
        for m in moves {
            let mut q = p.clone();
            q.play_unchecked(m);
            walk(t, q, seen, done, w, depth + 1);
        }
    }
    done.insert((
        p.board().clone(),
        p.turn(),
        p.ep_square(shakmaty::EnPassantMode::Always),
    ));
}
fn main() {
    let mut t = T::new();
    t.add_directory("tables").unwrap();
    let f = std::env::args().nth(1).unwrap();
    let mut p: Antichess = f
        .parse::<Fen>()
        .unwrap()
        .into_position(CastlingMode::Standard)
        .unwrap();
    for m in std::env::args().skip(2) {
        let mv = m.parse::<UciMove>().unwrap().to_move(&p).unwrap();
        p.play_unchecked(mv)
    }
    eprintln!(
        "{}",
        Fen::from_position(&p, shakmaty::EnPassantMode::Always)
    );
    let mut s = HashSet::new();
    let mut out = BufWriter::new(std::io::stdout().lock());
    walk(&mut t, p, &mut s, &mut HashSet::new(), &mut out, 0);
    eprintln!("states {}", s.len());
}
