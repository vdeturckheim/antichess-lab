mod five;
mod promotions;
mod single;
mod symmetry;
fn classes() -> Vec<String> {
    let pieces = ['N', 'B', 'R', 'Q', 'K'];
    let mut pairs = vec![];
    let mut names = vec![];
    for (i, a) in pieces.iter().enumerate() {
        for (j, b) in pieces.iter().enumerate().skip(i) {
            pairs.push(format!("{a}{b}"));
            for c in &pieces[j..] {
                for d in pieces {
                    names.push(format!("{a}{b}{c}v{d}"));
                }
            }
        }
    }
    for (i, a) in pairs.iter().enumerate() {
        for b in &pairs[i..] {
            names.push(format!("{a}v{b}"));
        }
    }
    names
}
use std::{collections::BTreeMap, env, fs, path::Path, process::Command};
const ORDER: &[u8] = b"NBRQK";
const NONE: u8 = 64;
type Pos = [u8; 4];
struct Table {
    pieces: [u8; 4],
    black: [bool; 4],
    data: Vec<u8>,
}
fn parse_men(s: &str, count: usize) -> (Vec<(u8, u8, bool)>, bool) {
    let mut fields = s.split_whitespace();
    let mut men = Vec::new();
    let rows: Vec<_> = fields.next().unwrap().split('/').collect();
    assert_eq!(rows.len(), 8);
    for (r, row) in rows.iter().rev().enumerate() {
        let mut f = 0;
        for c in row.bytes() {
            if (b'1'..=b'8').contains(&c) {
                f += c - b'0';
            } else {
                assert!(f < 8 && ORDER.contains(&c.to_ascii_uppercase()));
                men.push((
                    c.to_ascii_uppercase(),
                    8 * r as u8 + f,
                    c.is_ascii_lowercase(),
                ));
                f += 1;
            }
        }
        assert_eq!(f, 8);
    }
    assert_eq!(men.len(), count);
    let turn = match fields.next() {
        Some("w") => false,
        Some("b") => true,
        _ => panic!("invalid turn"),
    };
    assert_eq!(fields.next(), Some("-"));
    assert_eq!(fields.next(), Some("-"));
    assert_eq!(fields.next(), Some("0"), "expected a fresh clock");
    (men, turn)
}
fn square(s: u8) -> String {
    format!("{}{}", char::from(b'a' + s % 8), 1 + s / 8)
}
impl Table {
    fn empty(name: &str) -> Self {
        let n = name.as_bytes();
        let (pieces, black) = if n[2] == b'v' {
            ([n[0], n[3], n[1], n[4]], [false, true, false, true])
        } else {
            ([n[0], n[4], n[1], n[2]], [false, true, false, false])
        };
        Self {
            pieces,
            black,
            data: vec![],
        }
    }
    fn load(dir: &Path, name: &str) -> Self {
        let mut table = Self::empty(name);
        let path = dir.join(format!("{name}.tri"));
        if path.exists() {
            table.data = fs::read(path).unwrap();
            assert_eq!(table.data.len(), 4 * symmetry::TRI.len() * 65usize.pow(3));
        } else {
            table.data = fs::read(dir.join(format!("{name}.i16"))).unwrap();
            assert_eq!(table.data.len(), 4 * 65usize.pow(4));
        }
        table
    }
    fn same(&self, i: usize, j: usize) -> bool {
        self.black[i] == self.black[j] && self.pieces[i] == self.pieces[j]
    }
    fn position(&self, s: &str, swap: bool) -> (Pos, bool) {
        let (mut men, turn) = parse_men(s, 4);
        let mut p = [NONE; 4];
        for (i, sq) in p.iter_mut().enumerate() {
            let j = men
                .iter()
                .position(|&(piece, _, b)| piece == self.pieces[i] && (b ^ swap) == self.black[i])
                .expect("material mismatch");
            *sq = men.remove(j).1;
        }
        (p, turn ^ swap)
    }
    fn order(&self, p: &mut Pos) {
        for i in 0..4 {
            for j in i + 1..4 {
                if self.black[i] == self.black[j] && self.pieces[i] == self.pieces[j] && p[i] > p[j]
                {
                    p.swap(i, j);
                }
            }
        }
    }
    fn rank(&self, mut p: Pos, t: bool) -> i32 {
        let key = if self.data.len() == 4 * 65usize.pow(4) {
            self.order(&mut p);
            p.iter().rev().fold(0usize, |k, &s| k * 65 + s as usize)
        } else {
            self.compact_key(p)
        };
        let i = 4 * key + 2 * usize::from(t);
        i16::from_le_bytes([self.data[i], self.data[i + 1]]) as i32
    }
}
impl Rules<4> for Table {
    fn types(&self) -> &[u8; 4] {
        &self.pieces
    }
    fn colors(&self) -> &[bool; 4] {
        &self.black
    }
    fn value(&self, p: Pos, t: bool) -> i32 {
        self.rank(p, t)
    }
}
trait Rules<const N: usize> {
    fn types(&self) -> &[u8; N];
    fn colors(&self) -> &[bool; N];
    fn value(&self, p: [u8; N], t: bool) -> i32;
    fn moves(&self, p: [u8; N], t: bool) -> Vec<([u8; N], String, bool)> {
        let mut list = Vec::new();
        let mut capture = false;
        for (i, &s) in p.iter().enumerate() {
            if s == NONE || self.colors()[i] != t {
                continue;
            }
            let pc = self.types()[i];
            for dy in -2i16..=2 {
                for dx in -2i16..=2 {
                    if !match pc {
                        b'N' => dx * dx + dy * dy == 5,
                        b'B' => dx.abs() == 1 && dy.abs() == 1,
                        b'R' => dx.abs() + dy.abs() == 1,
                        _ => dx.abs().max(dy.abs()) == 1,
                    } {
                        continue;
                    }
                    let (mut x, mut y) = ((s % 8) as i16, (s / 8) as i16);
                    loop {
                        x += dx;
                        y += dy;
                        if !(0..8).contains(&x) || !(0..8).contains(&y) {
                            break;
                        }
                        let to = (8 * y + x) as u8;
                        let mut q = p;
                        q[i] = to;
                        let victim = p.iter().position(|&z| z == to);
                        if let Some(j) = victim {
                            if self.colors()[j] == t {
                                break;
                            }
                            q[j] = NONE;
                            if !capture {
                                list.clear();
                                capture = true;
                            }
                        }
                        if !capture || victim.is_some() {
                            list.push((
                                q,
                                format!("{}{}", square(s), square(to)),
                                victim.is_some(),
                            ));
                        }
                        if victim.is_some() || matches!(pc, b'N' | b'K') {
                            break;
                        }
                    }
                }
            }
        }
        list
    }
    // Recompute all one-ply alternatives at every point on one optimal line.
    fn trace(&self, mut p: [u8; N], mut t: bool) -> (i32, Vec<String>, usize) {
        let root = self.value(p, t);
        let mut line = vec![];
        let (mut span, mut longest) = (0, 0);
        loop {
            let r = self.value(p, t);
            if !p
                .iter()
                .enumerate()
                .any(|(i, &s)| s != NONE && self.colors()[i] != t)
            {
                assert_eq!(r, -1);
                break;
            }
            let moves = self.moves(p, t);
            if moves.is_empty() {
                assert_eq!(r, 1);
                break;
            }
            let ranks: Vec<_> = moves.iter().map(|m| self.value(m.0, !t)).collect();
            let best = *ranks.iter().filter(|&&x| x < 0).max().unwrap_or_else(|| {
                if ranks.contains(&0) {
                    &0
                } else {
                    ranks.iter().max().unwrap()
                }
            });
            assert_eq!(r, -best.signum() - best);
            if r == 0 {
                break;
            }
            let (q, m, c) = &moves[ranks.iter().position(|&x| x == best).unwrap()];
            span = if *c { 0 } else { span + 1 };
            longest = longest.max(span);
            line.push(m.clone());
            p = *q;
            t = !t;
        }
        (root, line, longest)
    }
}
fn audit(dir: &Path) {
    let mut rows = BTreeMap::new();
    for line in fs::read_to_string(dir.join("atlas.csv"))
        .unwrap()
        .lines()
        .skip(1)
    {
        let f: Vec<_> = line.split(',').map(String::from).collect();
        assert_eq!(f.len(), 8);
        assert!(rows.insert((f[0].clone(), f[1].clone()), f).is_none());
    }
    let names = classes();
    assert_eq!(rows.len(), names.len() * 2);
    println!("material,turn,plies,max_quiet_run,line");
    for name in names {
        let table = Table::load(dir, &name);
        let mut count = 64 * 63 * 62 * 61;
        for i in 0..4 {
            count /= 1
                + (0..i)
                    .filter(|&j| {
                        table.black[i] == table.black[j] && table.pieces[i] == table.pieces[j]
                    })
                    .count();
        }
        for turn in ["w", "b"] {
            let f = &rows[&(name.clone(), turn.into())];
            assert_eq!(
                f[2..5]
                    .iter()
                    .map(|x| x.parse::<usize>().unwrap())
                    .sum::<usize>(),
                count
            );
            let (p, t) = table.position(&f[7], false);
            assert_eq!(t, turn == "b");
            let (r, line, quiet) = table.trace(p, t);
            assert_eq!(line.len().to_string(), f[5]);
            assert_eq!(if r > 0 { "win" } else { "loss" }, f[6]);
            println!("{name},{turn},{},{quiet},{}", line.len(), line.join(" "));
        }
    }
}
fn probe(dir: &Path, s: &str) {
    let (men, _) = parse_men(s, 4);
    for swap in [false, true] {
        let mut sides = [vec![], vec![]];
        for &(pc, _, b) in &men {
            sides[usize::from(b ^ swap)].push(pc);
        }
        if sides[0].len() < 2 || sides[1].is_empty() {
            continue;
        }
        for v in &mut sides {
            v.sort_by_key(|c| ORDER.iter().position(|k| k == c));
        }
        let name = format!(
            "{}v{}",
            std::str::from_utf8(&sides[0]).unwrap(),
            std::str::from_utf8(&sides[1]).unwrap()
        );
        if !classes().contains(&name) {
            continue;
        }
        let table = Table::load(dir, &name);
        let (p, t) = table.position(s, swap);
        let (r, line, quiet) = table.trace(p, t);
        let outcome = if r == 0 {
            "draw"
        } else if r > 0 {
            "win"
        } else {
            "loss"
        };
        let distance = if r == 0 {
            "-".into()
        } else {
            line.len().to_string()
        };
        println!(
            "{name} unclocked={outcome} plies={distance} longest_quiet_run={quiet} {}",
            line.join(" ")
        );
        return;
    }
    panic!("unsupported material");
}
fn unpack(source: &Path, target: &Path, subset: &[String]) {
    fs::create_dir_all(target).unwrap();
    let all = classes();
    let names = if subset.is_empty() { &all } else { subset };
    assert!(names.iter().all(|name| all.contains(name)));
    std::thread::scope(|scope| {
        for chunk in names.chunks(names.len().div_ceil(6)) {
            scope.spawn(move || {
                for name in chunk {
                    assert!(source.join(format!("{name}.tri")).exists());
                    let table = Table::load(source, name);
                    fs::write(target.join(format!("{name}.i16")), table.unpack()).unwrap();
                }
            });
        }
    });
}
fn main() {
    let args: Vec<_> = env::args().collect();
    match args.get(1).map(String::as_str) {
        Some("promotions") => promotions::run(Path::new(&args[2])),
        Some("probe5")=>five::probe(Path::new(&args[2]),&args[3]),
        Some("single")=>single::probe(Path::new(&args[2]),&args[3]),
        Some("classes") => {
            for name in classes() {
                println!("{name}");
            }
        }
        Some("check") => audit(Path::new(&args[2])),
        Some("unpack") => unpack(Path::new(&args[2]), Path::new(&args[3]), &args[4..]),
        Some("probe") => probe(Path::new(&args[2]), &args[3]),
        Some("generate" | "quiet") => {
            let dir = Path::new(&args[2]);
            fs::create_dir_all(dir).unwrap();
            let exe = dir.join("retrograde");
            let status = Command::new("nvcc")
                .args([
                    "-std=c++20",
                    "-O3",
                    "-arch=native",
                    "-Xcompiler=-fopenmp",
                    "src/retrograde.cu",
                    "-o",
                ])
                .arg(&exe)
                .status()
                .unwrap();
            assert!(status.success());
            let names = classes();
            let subset = if args.len() > 3 { &args[3..] } else { &names };
            assert!(Command::new(exe)
                .arg(if args[1] == "quiet" { "quiet" } else { "census" })
                .arg(dir)
                .args(subset)
                .status()
                .unwrap()
                .success());
        }
        _ => panic!("usage: atlas classes | generate DIR [MATERIAL...] | quiet DIR [MATERIAL...] | check DIR | unpack DIR OUT | probe DIR FEN | probe5 DIR FEN | single DIR FEN"),
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn census_size() {
        let names = classes();
        let unique: std::collections::BTreeSet<_> = names.iter().collect();
        assert_eq!(unique.len(), 295);
        assert_eq!(
            names.iter().filter(|s| s.as_bytes()[3] == b'v').count(),
            175
        );
    }
    #[test]
    fn captures_and_reversed_colors() {
        let table = Table::empty("NNNvK");
        let (p, t) = table.position("8/8/8/8/8/8/2K5/nnn5 b - - 0 1", true);
        assert!(!t);
        let moves = table.moves(p, t);
        assert_eq!(moves.len(), 1);
        assert_eq!(moves[0].1, "a1c2");
        assert!(moves[0].2);
        assert_eq!(moves[0].0[1], NONE);
    }
    #[test]
    fn adjacent_kings() {
        let table = Table::empty("KKvKK");
        let (p, t) = table.position("K6k/8/8/8/8/8/8/Kk6 w - - 0 1", false);
        let moves = table.moves(p, t);
        assert_eq!(moves.len(), 1);
        assert_eq!(moves[0].1, "a1b1");
    }
}
