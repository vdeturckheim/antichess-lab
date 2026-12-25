// Exhaust every valid stored rook anchor and white subset. Compare both
// mover signs to Syzygy after a reset. No ranks are used by the oracle.
#[path = "../../cross-check/cache.rs"]
mod cache;
use shakmaty::{CastlingMode, Color, FromSetup, Role, Setup, Square, variant::Antichess};
use shakmaty_syzygy::{Tablebase, Wdl};
use std::{env, fs, thread};
fn main() {
    let args: Vec<_> = env::args().collect();
    assert_eq!(args.len(), 3);
    let mut tb = Tablebase::<Antichess>::with_filesystem(std::sync::Arc::new(cache::Cache));
    assert!(tb.add_directory(&args[1]).unwrap() >= 4);
    println!("material,positions,wins,draws,losses");
    for n in 1..=4 {
        let name = format!("{}vR", "K".repeat(n));
        let raw = fs::read(format!("{}/{}.i16", args[2], name)).unwrap();
        let span = raw.len() / 64;
        let mut totals = [0u64; 3];
        thread::scope(|scope| {
            let mut jobs = vec![];
            for anchor in 0..16 {
                let tb = &tb;
                let raw = &raw;
                jobs.push(scope.spawn(move || {
                    let rook = anchor % 4 + 8 * (anchor / 4);
                    let mut counts = [0u64; 3];
                    let mut kings = (1u64 << n) - 1;
                    for rank in 0..span {
                        if kings & (1u64 << rook) == 0 {
                            let mut pos = Setup::empty();
                            pos.board.set_piece_at(
                                Square::new(rook as u32),
                                Role::Rook.of(Color::Black),
                            );
                            let mut bits = kings;
                            while bits != 0 {
                                pos.board.set_piece_at(
                                    Square::new(bits.trailing_zeros()),
                                    Role::King.of(Color::White),
                                );
                                bits &= bits - 1;
                            }
                            for side in 0..2 {
                                pos.turn = if side == 0 {
                                    Color::White
                                } else {
                                    Color::Black
                                };
                                let p = Antichess::from_setup(pos.clone(), CastlingMode::Standard)
                                    .unwrap();
                                let expected = match tb.probe_wdl_after_zeroing(&p).unwrap() {
                                    Wdl::Win => 1,
                                    Wdl::Draw => 0,
                                    Wdl::Loss => -1,
                                    other => panic!("unexpected {other:?}"),
                                };
                                let j = 4 * (anchor * span + rank) + 2 * side;
                                assert_eq!(
                                    i16::from_le_bytes([raw[j], raw[j + 1]]).signum(),
                                    expected
                                );
                                counts[(1 - expected) as usize] += 1;
                            }
                        }
                        let lower = kings & kings.wrapping_neg();
                        let next = kings.wrapping_add(lower);
                        kings = next | (((next ^ kings) >> 2) / lower);
                    }
                    counts
                }));
            }
            for j in jobs {
                for (i, count) in j.join().unwrap().iter().enumerate() {
                    totals[i] += count;
                }
            }
        });
        println!(
            "{name},{},{},{},{}",
            totals.iter().sum::<u64>(),
            totals[0],
            totals[1],
            totals[2]
        );
    }
}
