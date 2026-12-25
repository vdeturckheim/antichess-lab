// Homogeneous material against a single piece. Slots 1..=7 hold
// interchangeable pieces, slot zero the lone defender.
use super::{parse_men, Rules, NONE};
use std::{
    fs::File,
    io::{Read, Seek, SeekFrom},
    path::Path,
};
struct Family {
    pcs: [u8; 8],
    tables: Vec<File>,
}
fn choose(n: u64, k: u64) -> u64 {
    if n < k {
        return 0;
    }
    (1..=k).fold(1, |x, i| x * (n - i + 1) / i)
}
fn key(p: [u8; 8]) -> (usize, u64) {
    let mask = if p[0] % 8 >= 4 { 7 } else { 0 } | if p[0] / 8 >= 4 { 56 } else { 0 };
    let a = p[0] ^ mask;
    let mut s: Vec<_> = p[1..]
        .iter()
        .filter(|&&v| v != NONE)
        .map(|v| v ^ mask)
        .collect();
    s.sort_unstable();
    let n = s.len();
    let pos = s.iter().enumerate().fold(
        u64::from(a / 8 * 4 + a % 8) * choose(64, n as u64),
        |i, (j, &x)| i + choose(x.into(), j as u64 + 1),
    );
    (n, pos)
}
impl Rules<8> for Family {
    fn types(&self) -> &[u8; 8] {
        &self.pcs
    }
    fn colors(&self) -> &[bool; 8] {
        &[true, false, false, false, false, false, false, false]
    }
    fn value(&self, p: [u8; 8], turn: bool) -> i32 {
        if p[0] == NONE || p[1..].iter().all(|&v| v == NONE) {
            assert_eq!(p[0] == NONE, turn);
            return 1;
        }
        let (n, idx) = key(p);
        let mut f = &self.tables[n - 1];
        f.seek(SeekFrom::Start(4 * idx + 2 * u64::from(turn)))
            .unwrap();
        let mut data = [0; 2];
        f.read_exact(&mut data).unwrap();
        i16::from_le_bytes(data).into()
    }
}
pub(super) fn probe(dir: &Path, fen: &str) {
    let n = fen
        .split_whitespace()
        .next()
        .unwrap()
        .bytes()
        .filter(u8::is_ascii_alphabetic)
        .count();
    assert!((2..=8).contains(&n));
    let (mut men, side) = parse_men(fen, n);
    let swap = men.iter().filter(|m| m.2).count() > 1;
    let i = men
        .iter()
        .position(|m| m.2 ^ swap)
        .expect("one piece on the smaller side");
    let (alone, anchor, _) = men.remove(i);
    let major = men[0].0;
    assert!(men.iter().all(|m| m.0 == major && m.2 == swap));
    let mut pcs = [major; 8];
    pcs[0] = alone;
    let mut p = [NONE; 8];
    p[0] = anchor;
    let mut tables = vec![];
    let mut name = String::new();
    for (j, m) in men.iter().enumerate() {
        p[j + 1] = m.1;
        name = format!(
            "{}v{}",
            (major as char).to_string().repeat(j + 1),
            alone as char
        );
        let file = File::open(dir.join(format!("{name}.i16"))).expect("missing rank file");
        assert_eq!(
            file.metadata().unwrap().len(),
            64 * choose(64, j as u64 + 1)
        );
        tables.push(file)
    }
    let (rank, line, span) = Family { pcs, tables }.trace(p, side ^ swap);
    let outcome = match rank.signum() {
        1 => "win",
        -1 => "loss",
        _ => "draw",
    };
    let plies = if rank == 0 {
        "-".into()
    } else {
        line.len().to_string()
    };
    println!(
        "{name} unclocked={outcome} plies={plies} longest_quiet_run={span} {}",
        line.join(" ")
    );
}
#[test]
fn quadrant() {
    let s = [27, 58, 59, 60, 61, 62, 63, NONE];
    assert_eq!(key(s), (6, 16 * choose(64, 6) - 1));
    for m in [7, 56, 63] {
        assert_eq!(key(s.map(|x| if x == NONE { NONE } else { x ^ m })), key(s))
    }
    assert_eq!(key([0, 1, 2, 64, 64, 64, 64, 64]), (2, 2));
}
