// Random access probe for headerless five-piece raw tables. No GPU needed.
use super::{parse_men, Rules, NONE, ORDER};
use std::{
    fs::File,
    io::{Read, Seek, SeekFrom},
    path::Path,
};
type Squares = [u8; 5];
struct Five {
    pcs: [u8; 5],
    black: [bool; 5],
    data: File,
}
fn layout(name: &str) -> ([u8; 5], [bool; 5]) {
    let mut men = vec![];
    let mut side = false;
    for c in name.bytes() {
        if c == b'v' {
            side = true;
            continue;
        }
        men.push((side, ORDER.iter().position(|&k| k == c).unwrap()));
    }
    let anchor = (0..5)
        .rev()
        .find(|&i| men.iter().filter(|&&x| x == men[i]).count() == 1)
        .unwrap_or(4);
    men.swap(0, anchor);
    men[1..].sort();
    (
        std::array::from_fn(|j| ORDER[men[j].1]),
        std::array::from_fn(|j| men[j].0),
    )
}
fn transform(s: u8, m: u8) -> u8 {
    if s == NONE {
        return NONE;
    }
    let (mut x, mut y) = (s % 8, s / 8);
    if m & 1 != 0 {
        x = 7 - x
    }
    if m & 2 != 0 {
        y = 7 - y
    }
    if m & 4 != 0 {
        x * 8 + y
    } else {
        y * 8 + x
    }
}
fn key(p: Squares, pcs: &[u8; 5], black: &[bool; 5]) -> usize {
    let (m, anchor) = (0..8)
        .find_map(|m| {
            super::symmetry::TRI
                .iter()
                .position(|&s| s == transform(p[0], m))
                .map(|a| (m, a))
        })
        .unwrap();
    let mut sq = p.map(|s| transform(s, m));
    for i in 1..5 {
        for j in 1..i {
            if pcs[i] == pcs[j] && black[i] == black[j] && sq[j] > sq[i] {
                sq.swap(i, j)
            }
        }
    }
    sq[1..]
        .iter()
        .rev()
        .fold(anchor, |k, &s| 65 * k + usize::from(s))
}
impl Rules<5> for Five {
    fn types(&self) -> &[u8; 5] {
        &self.pcs
    }
    fn colors(&self) -> &[bool; 5] {
        &self.black
    }
    fn value(&self, p: Squares, turn: bool) -> i32 {
        let offset = key(p, &self.pcs, &self.black) * 4 + usize::from(turn) * 2;
        let mut f = &self.data;
        f.seek(SeekFrom::Start(offset as u64)).unwrap();
        let mut b = [0; 2];
        f.read_exact(&mut b).unwrap();
        i16::from_le_bytes(b) as i32
    }
}
pub(super) fn probe(dir: &Path, fen: &str) {
    let (mut men, turn) = parse_men(fen, 5);
    let dark = men.iter().filter(|m| m.2).count();
    assert!((1..5).contains(&dark), "both sides required");
    let swap = dark >= 3;
    let mut name = String::new();
    for side in [false, true] {
        if side {
            name.push('v')
        }
        for &kind in ORDER {
            for &(pc, _, b) in &men {
                if pc == kind && (b ^ swap) == side {
                    name.push(kind as char)
                }
            }
        }
    }
    let (pcs, black) = layout(&name);
    let p = std::array::from_fn(|i| {
        let j = men
            .iter()
            .position(|&(pc, _, b)| pc == pcs[i] && (b ^ swap) == black[i])
            .unwrap();
        men.remove(j).1
    });
    let data = File::open(dir.join(format!("{name}.i16")))
        .expect("decompress the matching material table first");
    assert_eq!(data.metadata().unwrap().len(), 4 * 11 * 65u64.pow(4));
    let (rank, line, span) = Five { pcs, black, data }.trace(p, turn ^ swap);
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
#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn layouts() {
        let (p, b) = layout("NBKKvK");
        assert_eq!(&p, b"KNBKK");
        assert_eq!(b, [true, false, false, false, false]);
        assert_eq!(layout("NNNvBB").0, *b"BNNNB");
        assert_eq!(layout("NBRvKK").0, *b"RNBKK");
        assert_eq!(key([64; 5], &p, &b), 11 * 65usize.pow(4) - 1);
        let pos = [1, 2, 3, 4, 5];
        for m in 0..8 {
            assert_eq!(key(pos, &p, &b), key(pos.map(|s| transform(s, m)), &p, &b));
        }
    }
}
