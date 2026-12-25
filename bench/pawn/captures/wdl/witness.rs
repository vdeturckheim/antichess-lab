// Verify the witness FENs by actually generating and playing each promotion.
#[path = "../../../cross-check/cache.rs"]
mod cache;
use shakmaty::{CastlingMode, Color, Position, Role, fen::Fen, variant::Antichess};
use shakmaty_syzygy::{Tablebase, Wdl};
use std::{collections::HashSet, env, fs, sync::Arc};
fn main() {
    let mut tb = Tablebase::<Antichess>::with_filesystem(Arc::new(cache::Cache));
    assert_eq!(tb.add_directory("build/cross-check/tables").unwrap(), 1260);
    if let Ok(path) = env::var("SIX_DIR") {
        assert_eq!(tb.add_directory(path).unwrap(), 630);
    }
    for path in env::args().skip(1) {
        let mut bins = HashSet::new();
        let mut immediate = 0;
        let mut tested = 0;
        for line in fs::read_to_string(&path).unwrap().lines().skip(1) {
            let c: Vec<_> = line.split(',').collect();
            let p: Antichess = c[6]
                .parse::<Fen>()
                .unwrap()
                .into_position(CastlingMode::Standard)
                .unwrap();
            assert_eq!(p.turn(), Color::Black);
            assert_eq!(p.us().count(), 1);
            assert_eq!(p.us(), p.board().by_role(Role::Pawn));
            assert_eq!(p.them().count(), c[0].parse::<usize>().unwrap());
            let mut labels = [[b'?'; 5]; 2];
            let moves = p.legal_moves();
            assert_eq!(moves.len(), 10);
            for m in moves {
                assert!(m.is_capture());
                let side = usize::from(m.to().file() > m.from().unwrap().file());
                let role = m.promotion().unwrap().char().to_ascii_uppercase() as u8;
                let i = b"NBRQK".iter().position(|&x| x == role).unwrap();
                assert_eq!(labels[side][i], b'?');
                let mut q = p.clone();
                q.play_unchecked(m);
                if q.legal_moves().iter().any(|m| m.is_capture()) {
                    immediate += 1;
                }
                labels[side][i] = match tb.probe_wdl_after_zeroing(&q).unwrap() {
                    Wdl::Win | Wdl::CursedWin => b'L',
                    Wdl::Draw => b'D',
                    _ => b'W',
                };
                tested += 1;
            }
            assert_eq!(c[4].as_bytes(), labels[0], "{line}");
            assert_eq!(c[5].as_bytes(), labels[1], "{line}");
            let mut values = labels.map(|s| {
                s.iter().rev().fold(0u32, |a, b| {
                    3 * a + b"LDW".iter().position(|x| x == b).unwrap() as u32
                })
            });
            values.sort();
            assert_eq!(c[1], values[0].to_string());
            assert_eq!(c[2], values[1].to_string());
            assert!(bins.insert((c[0].to_string(), values)));
        }
        println!(
            "{path} {} examples, {tested} moves, {immediate} immediate captures",
            bins.len()
        );
    }
}
