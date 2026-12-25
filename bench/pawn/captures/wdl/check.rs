// Different index and enumeration from count.rs. Atlas 2 takes padded
// parent positions through four and Atlas 5 reverses promotion children.
#[allow(dead_code)]
mod big {
    include!("../atlas-five.rs");
    pub fn read(dir: &Path) -> Vec<Block> {
        let mut blocks = vec![[255; 10]; 3 * 320 * 319 * 318 / 6];
        for a in 0..5 {
            for b in a..5 {
                for c in b..5 {
                    for d in c..5 {
                        fill::<true>(&mut blocks, dir, [a, b, c, d]);
                    }
                }
            }
        }
        blocks
    }
    pub fn probe(fen: &str, b: &[Block]) -> [usize; 2] {
        example::<true>(fen, b)
    }
}
#[allow(dead_code)]
mod small {
    include!("../../../../atlas/main.rs");
    pub struct Db(Vec<Option<[Table; 5]>>);
    impl Db {
        pub fn new(dir: &Path) -> Self {
            Self(
                (0..125)
                    .map(|id| {
                        let roles = [id / 25, id / 5 % 5, id % 5];
                        if !roles.is_sorted() {
                            return None;
                        }
                        let letters = String::from_utf8(roles.map(|r| ORDER[r]).to_vec()).unwrap();
                        Some(
                            b"NBRQK".map(|piece| {
                                Table::load(dir, &format!("{letters}v{}", piece as char))
                            }),
                        )
                    })
                    .collect(),
            )
        }
        pub fn probe(&self, men: &[(u8, u8)], target: u8) -> usize {
            let mut array = [(4, NONE); 3];
            let mut j = 0;
            for &(role, sq) in men {
                if sq != target {
                    array[j] = (role, sq);
                    j += 1;
                }
            }
            assert_eq!(j + 1, men.len());
            array.sort_unstable();
            let id = array.iter().fold(0, |a, t| 5 * a + t.0 as usize);
            self.0[id].as_ref().unwrap().iter().rev().fold(0, |x, t| {
                let rank = t.rank([array[0].1, target, array[1].1, array[2].1], false);
                3 * x + (1 - rank.signum()) as usize
            })
        }
    }
}
use std::{env, fs, path::Path};
fn label(mut code: usize) -> String {
    (0..5)
        .map(|_| {
            let c = b"LDW"[code % 3];
            code /= 3;
            c as char
        })
        .collect()
}
fn bin(a: usize, b: usize) -> usize {
    243 * a.min(b) + a.max(b)
}
fn exhaustive(
    db: &small::Db,
    n: usize,
    f: u8,
    start: u8,
    men: &mut Vec<(u8, u8)>,
    hist: &mut [u64],
) {
    if men.len() < n {
        for s in start..64 {
            if [f + 8, f - 1, f + 1].contains(&s) {
                continue;
            }
            for role in 0..5 {
                men.push((role, s));
                exhaustive(db, n, f, s + 1, men, hist);
                men.pop();
            }
        }
    } else {
        for left in 0..5 {
            men[0].0 = left;
            for right in 0..5 {
                men[1].0 = right;
                hist[bin(db.probe(men, f - 1), db.probe(men, f + 1))] += 1;
            }
        }
    }
}
fn parse(fen: &str, n: usize) -> (u8, Vec<(u8, u8)>) {
    let board = fen.strip_suffix(" b - - 0 1").unwrap();
    let mut source = None;
    let mut men = Vec::new();
    assert_eq!(board.split('/').count(), 8);
    for (y, row) in board.split('/').rev().enumerate() {
        let mut x = 0;
        for c in row.bytes() {
            if (b'1'..=b'8').contains(&c) {
                x += c - b'0';
                continue;
            }
            if c == b'p' {
                assert!(y == 1 && source.replace(x).is_none());
            } else {
                men.push((
                    b"NBRQK".iter().position(|&k| k == c).unwrap() as u8,
                    y as u8 * 8 + x,
                ));
            }
            x += 1;
        }
        assert_eq!(x, 8);
    }
    let f = source.unwrap();
    assert!((1..=3).contains(&f) && men.len() == n);
    for s in [f - 1, f + 1] {
        assert!(men.iter().any(|&(_, x)| x == s));
    }
    (f, men)
}
fn main() {
    let args: Vec<_> = env::args().collect();
    let data = fs::read_to_string(&args[1]).unwrap();
    let small = small::Db::new(Path::new(&args[2]));
    let limit = if args.len() == 4 { 5 } else { 4 };
    for n in 2..=limit {
        let mut h = vec![0u64; 243 * 243];
        let mut blocks = vec![];
        if n <= 4 {
            for f in 1..=6 {
                exhaustive(&small, n, f, 0, &mut vec![(0, f - 1), (0, f + 1)], &mut h);
            }
        } else {
            blocks = big::read(Path::new(&args[3]));
            for b in &blocks {
                if *b == [255; 10] {
                    continue;
                }
                assert!(b.iter().all(|&x| x < 243));
                for &a in &b[..5] {
                    for &c in &b[5..] {
                        h[bin(a as usize, c as usize)] += 2;
                    }
                }
            }
        }
        let total: u64 = h.iter().sum();
        assert_eq!(total, [150, 45750, 6862500, 674812500][n - 2]);
        let mut checked = 0;
        for line in data.lines().skip(1) {
            let row: Vec<_> = line.split(',').collect();
            if row[0].parse::<usize>().unwrap() != n {
                continue;
            }
            let (f, men) = parse(row[6], n);
            let [a, b] = if n == 5 {
                big::probe(row[6], &blocks)
            } else {
                [small.probe(&men, f - 1), small.probe(&men, f + 1)]
            };
            assert_eq!([label(a), label(b)], [row[4], row[5]]);
            assert_eq!(a.min(b).to_string(), row[1]);
            assert_eq!(a.max(b).to_string(), row[2]);
            let count = row[3].parse::<u64>().unwrap();
            assert!(count > 0);
            assert_eq!(std::mem::take(&mut h[bin(a, b)]), count, "{line}");
            checked += 1;
        }
        assert!(h.iter().all(|&x| x == 0));
        println!("{n} white, {total} diagrams, {checked} verified bins and witnesses");
    }
}
