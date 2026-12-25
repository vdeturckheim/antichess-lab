// Reverse enumeration by child material using Atlas 2. No parent
// move generator or Syzygy data involved in this count.
#[allow(dead_code)]
mod atlas {
    include!("../../../atlas/main.rs");

    // Parse the published witness independently, then inspect each
    // possible diagonal by removing its original man.
    pub fn audit_witness(dir: &Path, fen: &str, n: usize, d: usize, expected: [usize; 2]) {
        let board = fen.strip_suffix(" b - - 0 1").unwrap();
        let mut white = vec![];
        let mut file = None;
        let rows: Vec<_> = board.split('/').rev().collect();
        assert_eq!(rows.len(), 8);
        for (rank, row) in rows.into_iter().enumerate() {
            let mut x = 0;
            for ch in row.bytes() {
                if (b'1'..=b'8').contains(&ch) {
                    x += ch - b'0';
                    continue;
                }
                assert!(x < 8);
                if ch == b'p' {
                    assert_eq!(rank, 1);
                    assert!(file.replace(x).is_none());
                } else {
                    white.push((
                        ORDER.iter().position(|&p| p == ch).unwrap(),
                        rank as u8 * 8 + x,
                    ));
                }
                x += 1;
            }
            assert_eq!(x, 8);
        }
        white.sort_unstable();
        assert_eq!(white.len(), n);
        let pawn = file.unwrap();
        let mut targets = 0;
        for (i, t) in [pawn.wrapping_sub(1), pawn + 1].into_iter().enumerate() {
            if t > 7 || !white.iter().any(|&(_, s)| s == t) {
                assert_eq!(expected[i], 0);
                continue;
            }
            targets += 1;
            if n == 1 {
                assert_eq!(expected[i], 0);
                continue;
            }
            let mut positions = [NONE, t, NONE, NONE];
            let mut name = [b'K'; 3];
            for (j, &(r, s)) in white.iter().filter(|&&(_, s)| s != t).enumerate() {
                positions[[0, 2, 3][j]] = s;
                name[j] = ORDER[r];
            }
            let material = std::str::from_utf8(&name).unwrap();
            for (k, &c) in ORDER.iter().enumerate() {
                let tb = Table::load(dir, &format!("{material}v{}", c as char));
                assert_eq!(
                    tb.rank(positions, false) < 0,
                    expected[i] & (1 << k) != 0,
                    "{fen}"
                );
            }
        }
        assert_eq!(targets, d);
    }
    pub fn visit(dir: &Path, mut yield_child: impl FnMut(u8, &[(u8, u8)], usize)) {
        for n in 1..=3 {
            for a in 0..5 {
                for b in (if n >= 2 { a } else { 4 })..5 {
                    for c in (if n == 3 { b } else { 4 })..5 {
                        let letters =
                            String::from_utf8(vec![ORDER[a], ORDER[b], ORDER[c]]).unwrap();
                        let tables =
                            b"NBRQK".map(|p| Table::load(dir, &format!("{letters}v{}", p as char)));
                        for target in 0u8..8 {
                            for u in (0..64).filter(|&s| s != target) {
                                for v in (if n >= 2 { 0..64 } else { 64..65 })
                                    .filter(|&s| s != target && s != u && (a != b || s > u))
                                {
                                    for w in (if n == 3 { 0..64 } else { 64..65 }).filter(|&s| {
                                        s == 64
                                            || (s != target
                                                && s != u
                                                && s != v
                                                && (b != c || s > v))
                                    }) {
                                        let mut mask = 0;
                                        for (i, t) in tables.iter().enumerate() {
                                            if t.rank([u, target, v, w], false) < 0 {
                                                mask |= 1 << i;
                                            }
                                        }
                                        yield_child(
                                            target,
                                            &[(a as u8, u), (b as u8, v), (c as u8, w)][..n],
                                            mask,
                                        );
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
use std::{env, fs, path::Path};
fn bits(name: &str) -> usize {
    name.bytes().filter(|&c| c != b'-').fold(0, |mask, c| {
        mask | (1 << b"NBRQK".iter().position(|&x| x == c).unwrap())
    })
}
fn main() {
    let args: Vec<_> = env::args().collect();
    assert_eq!(
        args.len(),
        4,
        "usage: reverse COMPACT capture.csv pairs.csv"
    );
    let mut bins = [[[0u64; 32]; 2]; 5];
    let mut pairs = [[[0u64; 32]; 32]; 5];
    // If Black takes the only White man, White wins immediately.
    bins[1][0][0] = 14 * 5;
    // With both diagonal targets occupied, the result of promoting
    // on one square is independent of the type removed there. Group
    // the two sets of five results by the surviving off-target men.
    let mut blocks = vec![[255u8; 10]; 6 * 321 * 321];
    atlas::visit(Path::new(&args[1]), |t, white, mask| {
        for file in [t.wrapping_sub(1), t + 1] {
            if file >= 8 || white.iter().any(|&(_, sq)| sq == 8 + file) {
                continue;
            }
            let other = (2 * file).wrapping_sub(t);
            if let Some(&(role, _)) = white.iter().find(|&&(_, sq)| other < 8 && sq == other) {
                let mut key = 0;
                for &(r, sq) in white {
                    if sq != other {
                        key = 321 * key + 64 * usize::from(r) + usize::from(sq) + 1;
                    }
                }
                let block = &mut blocks[6 * key + usize::from(file - 1)];
                let slot = usize::from(t > file) * 5 + usize::from(role);
                assert_eq!(block[slot], 255);
                block[slot] = mask as u8;
            } else {
                bins[white.len() + 1][0][mask] += 5;
            }
        }
    });
    let mut filled = [0; 5];
    for (idx, masks) in blocks.into_iter().enumerate() {
        if masks == [255; 10] {
            continue;
        }
        assert!(masks.iter().all(|&v| v < 32));
        let n = match idx / 6 {
            0 => 2,
            1..=320 => 3,
            _ => 4,
        };
        filled[n] += 1;
        for &a in &masks[..5] {
            for &b in &masks[5..] {
                let (x, y) = (usize::from(a.min(b)), usize::from(a.max(b)));
                bins[n][1][x | y] += 1;
                pairs[n][x][y] += 1;
            }
        }
    }
    assert_eq!(&filled[2..], &[6, 6 * 61 * 5, 6 * 61 * 60 / 2 * 25]);
    let mut total = 0;
    for line in fs::read_to_string(&args[2]).unwrap().lines().skip(1) {
        let row: Vec<_> = line.split(',').collect();
        let n: usize = row[0].parse().unwrap();
        let d: usize = row[1].parse().unwrap();
        let mask = bits(row[2]);
        atlas::audit_witness(
            Path::new(&args[1]),
            row[6],
            n,
            d,
            [bits(row[4]), bits(row[5])],
        );
        assert_eq!(mask, bits(row[4]) | bits(row[5]));
        let count = row[3].parse::<u64>().unwrap();
        assert!(count > 0);
        assert_eq!(std::mem::take(&mut bins[n][d - 1][mask]), count, "{line}");
        total += count;
    }
    assert_eq!(bins, [[[0u64; 32]; 2]; 5]);
    for line in fs::read_to_string(&args[3]).unwrap().lines().skip(1) {
        let row: Vec<_> = line.split(',').collect();
        let n: usize = row[0].parse().unwrap();
        let (x, y) = (bits(row[1]), bits(row[2]));
        let count = row[3].parse::<u64>().unwrap();
        assert!(count > 0);
        assert_eq!(std::mem::take(&mut pairs[n][x][y]), count, "{line}");
    }
    for line in include_str!("small.csv").lines().skip(1) {
        let row: Vec<_> = line.split(',').collect();
        atlas::audit_witness(
            Path::new(&args[1]),
            row[6],
            row[0].parse().unwrap(),
            2,
            [bits(row[4]), bits(row[5])],
        );
    }
    assert_eq!(pairs, [[[0u64; 32]; 32]; 5]);
    println!("all masks and pairs agree on {total} positions");
}
