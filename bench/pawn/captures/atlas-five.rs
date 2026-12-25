// Reverse all double captures against five White men, grouped by the
// four surviving White pieces. Only the first four Atlas 5 buckets
// can occur for Black's promotion on rank one.
use std::{
    env, fs,
    io::Read,
    path::Path,
    process::{Command, Stdio},
};

const STRIDE: usize = 65usize.pow(4);
const TYPES: &[u8; 5] = b"NBRQK";
fn bucket(path: &Path) -> Vec<u8> {
    let mut child = Command::new("zstd")
        .args(["-dfqc", "--"])
        .arg(path)
        .stdout(Stdio::piped())
        .spawn()
        .unwrap();
    let mut data = vec![0; 16 * STRIDE];
    child
        .stdout
        .as_mut()
        .unwrap()
        .read_exact(&mut data)
        .unwrap();
    // Input ranks must come from verified archives. The seven unused
    // triangle buckets and zstd trailer are outside this prefix check.
    let _ = child.kill();
    child.wait().unwrap();
    data
}
fn bit_name(m: usize) -> String {
    if m == 0 {
        return "-".into();
    }
    TYPES
        .iter()
        .enumerate()
        .filter(|(i, _)| m & (1 << i) != 0)
        .map(|(_, c)| *c as char)
        .collect()
}
fn bits(s: &str) -> usize {
    let m = s.bytes().filter(|&ch| ch != b'-').fold(0, |m, ch| {
        m | (1 << TYPES.iter().position(|&k| k == ch).unwrap())
    });
    assert_eq!(bit_name(m), s);
    m
}
// A triple of (role,square) digits, sorted by role then square. Each
// digit lies in 0..320. Colexicographic rank is collision-free.
fn triple([a, b, c]: [usize; 3]) -> usize {
    a + b * (b - 1) / 2 + c * (c - 1) * (c - 2) / 6
}
type Block = [u8; 10];
fn fill<const WDL: bool>(blocks: &mut [Block], dir: &Path, m: [usize; 4]) {
    let name: String = m.map(|i| TYPES[i] as char).into_iter().collect();
    let tb = TYPES.map(|p| bucket(&dir.join(format!("{name}v{}.i16.zst", p as char))));
    for j in 0..4 {
        if j != 0 && m[j] == m[j - 1] {
            continue;
        }
        let other: Vec<_> = (0..4).filter(|&i| i != j).map(|i| m[i]).collect();
        for source in 1..=3 {
            let excluded = (1u64 << (source + 8)) | (1u64 << (source - 1)) | (1u64 << (source + 1));
            for right in [false, true] {
                let (target, remaining) = if right {
                    (source + 1, source - 1)
                } else {
                    (source - 1, source + 1)
                };
                let mirror = if target >= 4 { 7 } else { 0 };
                let anchor = target ^ mirror;
                let pos = usize::from(right) * 5 + m[j];
                for a in 0..64usize {
                    if excluded & (1 << a) != 0 {
                        continue;
                    }
                    for b in 0..64usize {
                        if a == b || excluded & (1 << b) != 0 || (other[0] == other[1] && a > b) {
                            continue;
                        }
                        for c in 0..64usize {
                            if a == c
                                || b == c
                                || excluded & (1 << c) != 0
                                || (other[1] == other[2] && b > c)
                            {
                                continue;
                            }
                            let key = 3 * triple([
                                64 * other[0] + a,
                                64 * other[1] + b,
                                64 * other[2] + c,
                            ]) + source
                                - 1;
                            let mut sq = [a ^ mirror, b ^ mirror, c ^ mirror, remaining ^ mirror];
                            sq[j..].rotate_right(1);
                            // Atlas stores equal pieces in increasing square order.
                            for i in 1..4 {
                                for k in 0..i {
                                    if m[k] == m[i] && sq[k] > sq[i] {
                                        sq.swap(k, i);
                                    }
                                }
                            }
                            let index = sq.into_iter().rev().fold(anchor, |k, x| 65 * k + x);
                            let mut mask = 0u8;
                            let mut immediate = 0;
                            for (k, data) in tb.iter().enumerate() {
                                // Little-endian signed i16. White is to move.
                                let r = i16::from_le_bytes([data[4 * index], data[4 * index + 1]]);
                                if r == -2 {
                                    immediate += 1;
                                }
                                if WDL {
                                    mask += 3u8.pow(k as u32) * (1 - r.signum()) as u8;
                                } else if r < 0 {
                                    mask |= 1 << k;
                                }
                            }
                            assert_eq!(blocks[key][pos], 255);
                            assert!(immediate == 0 || immediate == 5);
                            blocks[key][pos] = if !WDL && immediate == 5 { 63 } else { mask };
                        }
                    }
                }
            }
        }
    }
}
fn example<const WDL: bool>(fen: &str, blocks: &[Block]) -> [usize; 2] {
    let board = fen.strip_suffix(" b - - 0 1").unwrap();
    let rows: Vec<_> = board.split('/').rev().collect();
    assert_eq!(rows.len(), 8);
    let mut source = None;
    let mut men = Vec::new();
    for (y, row) in rows.into_iter().enumerate() {
        let mut x = 0;
        for ch in row.bytes() {
            if (b'1'..=b'8').contains(&ch) {
                x += usize::from(ch - b'0');
                continue;
            }
            assert!(x < 8);
            if ch == b'p' {
                assert_eq!(y, 1);
                assert!(source.replace(x).is_none());
            } else {
                men.push((TYPES.iter().position(|&k| k == ch).unwrap(), 8 * y + x));
            }
            x += 1;
        }
        assert_eq!(x, 8);
    }
    let f = source.unwrap();
    assert!((1..=3).contains(&f) && men.len() == 5);
    let mut digit = Vec::new();
    let mut targets = [None; 2];
    for (role, sq) in men {
        if sq.abs_diff(f) == 1 {
            targets[usize::from(sq > f)] = Some(role);
        } else {
            digit.push(64 * role + sq);
        }
    }
    digit.sort_unstable();
    let b = blocks[3 * triple(digit.try_into().unwrap()) + f - 1];
    [
        usize::from(b[targets[1].unwrap()] & if WDL { 255 } else { 31 }),
        usize::from(b[5 + targets[0].unwrap()] & if WDL { 255 } else { 31 }),
    ]
}
fn main() {
    let args: Vec<_> = env::args().collect();
    assert_eq!(args.len(), 3, "usage: atlas-five ARCHIVE_DIR five.csv");
    let mut blocks = vec![[255u8; 10]; 3 * 320 * 319 * 318 / 6];
    for a in 0..5 {
        for b in a..5 {
            for c in b..5 {
                for d in c..5 {
                    fill::<false>(&mut blocks, Path::new(&args[1]), [a, b, c, d]);
                }
            }
        }
        eprintln!("completed {}*", TYPES[a] as char);
    }
    let mut counts = [[0u64; 32]; 32];
    let mut total = 0;
    let mut transitions = [[0u64; 3]; 3];
    for b in &blocks {
        if *b == [255; 10] {
            continue;
        }
        assert!(b.iter().all(|&x| x < 32 || x == 63));
        for &x in &b[..5] {
            for &y in &b[5..] {
                let forced = usize::from(x == 63) + usize::from(y == 63);
                let (x, y) = (x & 31, y & 31);
                let full = usize::from(x == 31) + usize::from(y == 31);
                transitions[forced][full] += 2;
                counts[usize::from(x.min(y))][usize::from(x.max(y))] += 2;

                total += 2;
            }
        }
    }
    assert_eq!(total, 6 * 61 * 60 * 59 / 6 * 3125);
    println!("immediate x all-five {transitions:?}");
    let mut pairs = 0;
    for row in fs::read_to_string(&args[2]).unwrap().lines().skip(1) {
        let col: Vec<_> = row.split(',').collect();
        let (x, y) = (bits(col[0]), bits(col[1]));
        let n = col[2].parse::<u64>().unwrap();
        assert!(n > 0);
        assert_eq!(std::mem::take(&mut counts[x][y]), n, "{row}");
        let [l, r] = example::<false>(col[5], &blocks);
        assert_eq!([l, r], [bits(col[3]), bits(col[4])]);
        assert_eq!([l.min(r), l.max(r)], [x, y]);
        pairs += 1;
    }
    assert_eq!(counts, [[0; 32]; 32]);
    println!("verified {total} positions, {pairs} pairs and {pairs} examples");
}
