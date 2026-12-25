#[path = "../cross-check/cache.rs"]
mod cache;
mod policy;
use shakmaty::{CastlingMode, Color, FromSetup, Position, Role, Setup, Square, variant::Antichess};
use shakmaty_syzygy::{Tablebase, Wdl};
use std::sync::Arc;
fn main() {
    let mut tb = Tablebase::<Antichess>::with_filesystem(Arc::new(cache::Cache));
    assert_eq!(tb.add_directory("build/cross-check/tables").unwrap(), 1260);
    let trial = std::env::args().nth(1).as_deref() == Some("trial");
    let mut seed = if trial { 20261227u64 } else { 20261226u64 };
    let mut draw = |n: u64| {
        seed ^= seed << 13;
        seed ^= seed >> 7;
        seed ^= seed << 17;
        seed % n
    };
    if !trial {
        println!(
            "material,kind,rule,positions,mean_win,mean_loss,all_top_moves_win,all_top_moves_lose"
        );
    }
    for (w, b) in [(2, 2), (2, 3), (3, 2)] {
        let mut scores = [[(0u64, 0.0, 0, 0, 0.0); 8]; 2];
        for id in 0..if trial { 10000 } else { 1000000 } {
            let mut s = Setup::empty();
            for i in 0..w + b {
                let sq = loop {
                    let x = Square::new(draw(64) as u32);
                    if !s.board.occupied().contains(x) {
                        break x;
                    }
                };
                s.board.set_piece_at(
                    sq,
                    [
                        Role::Knight,
                        Role::Bishop,
                        Role::Rook,
                        Role::Queen,
                        Role::King,
                    ][draw(5) as usize]
                        .of(if i < w { Color::White } else { Color::Black }),
                );
            }
            let p = Antichess::from_setup(s, CastlingMode::Standard).unwrap();
            let moves = p.legal_moves();
            if moves.len() < 2 {
                continue;
            }
            let mut v = Vec::new();
            for m in &moves {
                let mut q = p.clone();
                q.play_unchecked(*m);
                let result = match tb.probe_wdl_after_zeroing(&q).unwrap() {
                    Wdl::Loss | Wdl::BlessedLoss => 1,
                    Wdl::Draw => 0,
                    _ => -1,
                };
                v.push((policy::ranks(&p, m), result));
            }
            if v.iter().all(|x| x.1 == 1) || v.iter().all(|x| x.1 != 1) {
                continue;
            }
            assert!(matches!(
                tb.probe_wdl_after_zeroing(&p).unwrap(),
                Wdl::Win | Wdl::CursedWin
            ));
            if trial {
                policy::trial(&p, w, b, id);
                continue;
            }
            for (i, a) in scores[moves[0].is_capture() as usize]
                .iter_mut()
                .enumerate()
            {
                let max = v.iter().map(|x| x.0[i]).max().unwrap();
                let mut t = [0; 3];
                for x in &v {
                    if x.0[i] == max {
                        t[(x.1 + 1) as usize] += 1;
                    }
                }
                let n = t.iter().sum::<i32>();
                a.0 += 1;
                a.1 += t[2] as f64 / n as f64;
                a.2 += i32::from(t[2] == n);
                a.3 += i32::from(t[0] == n);
                a.4 += t[0] as f64 / n as f64;
            }
        }
        if trial {
            continue;
        }
        for (kind, row) in ["quiet", "capture"].iter().zip(scores) {
            for (name, (n, sum, all, bad, loss)) in [
                "random",
                "few",
                "offer",
                "offer_few",
                "clean",
                "clean_few",
                "fallback",
                "fallback_few",
            ]
            .iter()
            .zip(row)
            {
                println!(
                    "{w}v{b},{kind},{name},{n},{:.6},{:.6},{all},{bad}",
                    sum / n as f64,
                    loss / n as f64
                );
            }
        }
    }
}
