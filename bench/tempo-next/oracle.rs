// Probe both turns of every candidate placement from a class reaching
// 100 plies. No reset outcome is inferred from DTM alone.
#[path = "../cross-check/cache.rs"]
mod cache;
use shakmaty::{CastlingMode, Color, FromSetup, Role, Setup, Square, variant::Antichess};
use shakmaty_syzygy::{Tablebase, Wdl};
use std::{env, fs, thread};
fn main() {
    let args: Vec<_> = env::args().collect();
    assert_eq!(args.len(), 4);
    let mut tb = Tablebase::<Antichess>::with_filesystem(std::sync::Arc::new(cache::Cache));
    assert_eq!(tb.add_directory(&args[1]).unwrap(), 1260);
    println!("material,probes,dLL,dLD,dLW,dDL,dDD,dDW,dWL,dWD,dWW,LL_lost,WW_lost");
    for name in fs::read_to_string(&args[3]).unwrap().lines() {
        let raw = fs::read(format!("{}/{}.bin", args[2], name)).unwrap();
        assert_eq!(raw.len() % 10, 5);
        let pieces: Vec<_> = raw[..5]
            .iter()
            .map(|p| {
                Role::from_char("  nbrqk".chars().nth((p & 7) as usize).unwrap())
                    .unwrap()
                    .of(if p & 8 == 0 {
                        Color::White
                    } else {
                        Color::Black
                    })
            })
            .collect();
        let mut sum = [0i64; 12];
        thread::scope(|scope| {
            let mut jobs = vec![];
            let pieces = &pieces;
            let tb = &tb;
            let size = 10 * ((raw.len() - 5) / 10).div_ceil(8).max(1);
            for block in raw[5..].chunks(size) {
                jobs.push(scope.spawn(move || {
                    let mut delta = [0i64; 12];
                    for row in block.chunks_exact(10) {
                        let mut pos = Setup::empty();
                        for j in 0..5 {
                            pos.board
                                .set_piece_at(Square::new(row[j] as u32), pieces[j]);
                        }
                        let weight = row[5] as i64;
                        let mut old = 0usize;
                        let mut fresh = 0usize;
                        for side in 0..2 {
                            pos.turn = if side == 0 {
                                Color::White
                            } else {
                                Color::Black
                            };
                            let rank = i16::from_le_bytes([row[6 + 2 * side], row[7 + 2 * side]]);
                            let p =
                                Antichess::from_setup(pos.clone(), CastlingMode::Standard).unwrap();
                            let result = tb.probe_wdl_after_zeroing(&p).unwrap();
                            let sign = match result {
                                Wdl::Win | Wdl::CursedWin => 1,
                                Wdl::Draw => 0,
                                _ => -1,
                            };
                            assert_eq!(rank.signum(), sign);
                            old = 3 * old + (sign + 1) as usize;
                            let preserved = match result {
                                Wdl::Win => 2,
                                Wdl::Loss => 0,
                                Wdl::Draw => 1,
                                Wdl::CursedWin | Wdl::BlessedLoss => {
                                    assert!(rank.abs() > 100);
                                    1
                                }
                            };
                            fresh = 3 * fresh + preserved;
                        }
                        delta[old] -= weight;
                        delta[fresh] += weight;
                        if old == 0 && fresh != 0 {
                            delta[9] += weight;
                        }
                        if old == 8 && fresh != 8 {
                            delta[10] += weight;
                        }
                        delta[11] += 2;
                    }
                    delta
                }));
            }
            for job in jobs {
                for (i, v) in job.join().unwrap().iter().enumerate() {
                    sum[i] += v;
                }
            }
        });
        print!("{name},{}", sum[11]);
        for n in &sum[..11] {
            print!(",{n}");
        }
        println!();
    }
}
