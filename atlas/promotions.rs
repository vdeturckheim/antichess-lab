// Minimum pawnless opposition realizing each subset of winning promotions.
// A black pawn is the only black unit. Independent white sets, no empty side.
use super::{Table, NONE, ORDER};
use std::path::Path;

fn fen(s: &[(u8, u8)], x: u8) -> String {
    let mut board = [b' '; 64];
    for &(a, pc) in s {
        board[a as usize] = pc;
    }
    board[(8 + x) as usize] = b'p';
    let mut f = String::new();
    for row in board.chunks(8).rev() {
        if !f.is_empty() {
            f.push('/')
        }
        let mut gap = 0;
        for &c in row {
            if c == b' ' {
                gap += 1;
                continue;
            }
            if gap > 0 {
                f.push(char::from(b'0' + gap));
                gap = 0;
            }
            f.push(char::from(c));
        }
        if gap > 0 {
            f.push(char::from(b'0' + gap));
        }
    }
    f + " b - - 0 1"
}
fn name(mask: usize) -> String {
    if mask == 0 {
        return "-".into();
    }
    ORDER
        .iter()
        .enumerate()
        .filter(|(k, _)| mask >> k & 1 != 0)
        .map(|(_, x)| char::from(*x))
        .collect()
}
pub(super) fn run(dir: &Path) {
    println!("white,winning_types,black_NBRQK,positions,fen");
    for n in 1..=3 {
        for (i, &a) in ORDER.iter().enumerate() {
            for (j, &b) in ORDER.iter().enumerate().skip(if n >= 2 { i } else { 4 }) {
                for &c in ORDER.iter().skip(if n >= 3 { j } else { 4 }) {
                    let mat = String::from_utf8(vec![a, b, c]).unwrap();
                    let tb =
                        b"NBRQK".map(|pc| Table::load(dir, &format!("{mat}v{}", char::from(pc))));
                    let mut counts = [0u64; 1024];
                    let mut witness: [String; 1024] = std::array::from_fn(|_| String::new());
                    for x in 0u8..4 {
                        let ok = |s: u8| s != 8 + x && s.abs_diff(x) > 1;
                        for u in (0..64).filter(|&s| ok(s)) {
                            for v in (if n >= 2 { 0..64 } else { 64..65 })
                                .filter(|&s| ok(s) && s != u && (a != b || s > u))
                            {
                                for w in (if n >= 3 { 0..64 } else { 64..65 }).filter(|&s| {
                                    s == NONE || (ok(s) && s != v && s != u && (b != c || s > v))
                                }) {
                                    let mut mask = 0;
                                    for (k, t) in tb.iter().enumerate() {
                                        let rank = t.rank([u, x, v, w], false);
                                        if rank < 0 {
                                            mask |= 1 << k
                                        }
                                        if rank == 0 {
                                            mask |= 32 << k
                                        }
                                    }
                                    if counts[mask] == 0 {
                                        witness[mask] = fen(&[(u, a), (v, b), (w, c)][..n], x);
                                    }
                                    counts[mask] += 2;
                                }
                            }
                        }
                    }
                    for (k, &total) in counts.iter().enumerate() {
                        if total != 0 {
                            let outcomes: String = (0..5)
                                .map(|i| {
                                    if k & (1 << i) != 0 {
                                        'W'
                                    } else if k & (32 << i) != 0 {
                                        'D'
                                    } else {
                                        'L'
                                    }
                                })
                                .collect();
                            println!(
                                "{},{},{},{},{}",
                                &mat[..n],
                                name(k & 31),
                                outcomes,
                                total,
                                witness[k]
                            );
                        }
                    }
                }
            }
        }
    }
}
