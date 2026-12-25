// Probe homogeneous 5v1 archives directly, without Syzygy or move generation.
// Enumerate four off-target squares in lexicographic order so the first
// witness in each bin is also checked against the forward census.
use std::{env, path::Path, process::Command};
const TYPES: &[u8; 5] = b"NBRQK";
fn choose(n: usize, k: usize) -> usize {
    if k > n {
        return 0;
    }
    (1..=k).fold(1, |a, i| a * (n + 1 - i) / i)
}
fn read(dir: &Path, white: u8) -> Vec<Vec<u8>> {
    if matches!(white, b'R' | b'Q') {
        return vec![];
    }
    TYPES
        .iter()
        .map(|&black| {
            let pair = format!("{}{}", white as char, black as char);
            let name = format!(
                "{}v{}.i16.zst",
                (white as char).to_string().repeat(5),
                black as char
            );
            let file = dir.join(pair).join(name);
            let out = Command::new("zstd")
                .args(["-dfqc", "--"])
                .arg(&file)
                .output()
                .unwrap();
            assert!(out.status.success(), "{file:?}");
            assert_eq!(out.stdout.len(), 64 * choose(64, 5));
            out.stdout
        })
        .collect()
}

fn mask(data: &[Vec<u8>], mut sq: [usize; 5], t: usize) -> usize {
    // A rank-one rook or queen can always take the other target.
    // Any blocker between them in these classes can also take it.
    if data.is_empty() {
        return 31;
    }
    let flip = if t >= 4 { 7 } else { 0 };
    for x in &mut sq {
        *x ^= flip
    }
    sq.sort_unstable();
    let ix = (t ^ flip) * choose(64, 5)
        + sq.into_iter()
            .enumerate()
            .map(|(i, x)| choose(x, i + 1))
            .sum::<usize>();
    data.iter()
        .enumerate()
        .fold(0, |m, (i, r)| m | (((r[4 * ix + 1] >> 7) as usize) << i))
}
fn name(m: usize) -> String {
    if m == 0 {
        return "-".into();
    }
    TYPES
        .iter()
        .enumerate()
        .filter(|(i, _)| m & (1 << i) != 0)
        .map(|(_, &c)| c as char)
        .collect()
}
fn fen(w: u8, f: usize, men: [usize; 4]) -> String {
    let mut board = [b' '; 64];
    for sq in men {
        board[sq] = w
    }
    board[f - 1] = w;
    board[f + 1] = w;
    board[f + 8] = b'p';
    let mut s = String::new();
    for row in board.chunks(8).rev() {
        if !s.is_empty() {
            s.push('/')
        }
        let mut empty = 0;
        for &c in row {
            if c == b' ' {
                empty += 1;
                continue;
            }
            if empty != 0 {
                s.push((b'0' + empty) as char);
                empty = 0
            }
            s.push(c as char);
        }
        if empty != 0 {
            s.push((b'0' + empty) as char)
        }
    }
    s + " b - - 0 1"
}
fn main() {
    let dir = env::args().nth(1).expect("usage: atlas-six FAMILY_DIR");
    println!("white,mask_a,mask_b,positions,left_wins,right_wins,fen");
    for &w in TYPES {
        let data = read(Path::new(&dir), w);
        let mut bins = vec![(0, String::new()); 1024];
        for f in 1..=3 {
            let slots: Vec<_> = (0..64usize)
                .filter(|&x| ![f - 1, f + 1, f + 8].contains(&x))
                .collect();
            for (i, &a) in slots.iter().enumerate() {
                for (j, &b) in slots.iter().enumerate().skip(i + 1) {
                    for (k, &c) in slots.iter().enumerate().skip(j + 1) {
                        for &d in &slots[k + 1..] {
                            let l = mask(&data, [a, b, c, d, f + 1], f - 1);
                            let r = mask(&data, [a, b, c, d, f - 1], f + 1);
                            let entry = &mut bins[l.min(r) * 32 + l.max(r)];
                            if entry.0 == 0 {
                                entry.1 =
                                    format!("{},{},{}", name(l), name(r), fen(w, f, [a, b, c, d]))
                            }
                            entry.0 += 2;
                        }
                    }
                }
            }
        }
        assert_eq!(bins.iter().map(|x| x.0).sum::<usize>(), 6 * choose(61, 4));
        for (key, (n, example)) in bins.into_iter().enumerate() {
            if n > 0 {
                println!(
                    "{},{},{},{n},{example}",
                    (w as char).to_string().repeat(6),
                    name(key / 32),
                    name(key % 32)
                )
            }
        }
    }
}
