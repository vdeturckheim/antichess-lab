// Look for the first witness of each remaining destination pair, per
// four-man off-target inventory. This is a search for examples, not counts.
#[path = "../../cross-check/cache.rs"]
mod cache;
use shakmaty::{CastlingMode, Color, FromSetup, Role, Setup, Square, fen::Fen, variant::Antichess};
use shakmaty_syzygy::{Tablebase, Wdl};
use std::{env, sync::Arc};
type Tb = Tablebase<Antichess>;
fn decisive() -> bool {
    static MODE: std::sync::OnceLock<bool> = std::sync::OnceLock::new();
    *MODE.get_or_init(|| std::env::var_os("DECISIVE").is_some())
}
const TYPES: [Role; 5] = [
    Role::Knight,
    Role::Bishop,
    Role::Rook,
    Role::Queen,
    Role::King,
];
const CORE: [Role; 3] = [Role::Knight, Role::Bishop, Role::King];
fn name(m: usize) -> String {
    if m == 0 {
        return "-".into();
    }
    "NBRQK"
        .chars()
        .enumerate()
        .filter(|(i, _)| m & (1 << i) != 0)
        .map(|(_, c)| c)
        .collect()
}
fn mask(s: &str) -> usize {
    let m = s
        .chars()
        .filter(|&c| c != '-')
        .fold(0, |m, c| m | 1 << "NBRQK".find(c).unwrap());
    assert_eq!(name(m), s);
    m
}
fn permutations(roles: &[Role]) -> Vec<[Role; 4]> {
    let mut v = vec![];
    for i in 0..4 {
        for j in 0..4 {
            for k in 0..4 {
                if i == j || i == k || j == k {
                    continue;
                }
                let a = [roles[i], roles[j], roles[k], roles[6 - i - j - k]];
                if !v.contains(&a) {
                    v.push(a)
                }
            }
        }
    }
    v
}
struct Solver<'a> {
    tb: &'a Tb,
    roles: &'a [Role],
    hits: Vec<String>,
    candidates: u32,
    partners: [u32; 32],
    probes: usize,
}
impl Solver<'_> {
    // Each bit in allowed represents a complete winning subset. Once the
    // queried promotion bits exclude every such subset, stop probing.
    fn evaluate(&mut self, p: &mut Setup, t: Square, mut allowed: u32) -> Option<usize> {
        if p.board
            .attacks_to(t, Color::White, p.board.occupied())
            .any()
        {
            return None;
        }
        let mut m = 0;
        for (i, bits) in [
            (1, 0xcccccccc),
            (2, 0xf0f0f0f0),
            (3, 0xff00ff00),
            (4, 0xffff0000),
            (0, 0xaaaaaaaa),
        ] {
            if allowed == 0 {
                break;
            }
            p.board.set_piece_at(t, TYPES[i].of(Color::Black));
            let q = Antichess::from_setup(p.clone(), CastlingMode::Standard).unwrap();
            self.probes += 1;
            let outcome = self.tb.probe_wdl_after_zeroing(&q).unwrap();
            if decisive() && outcome == Wdl::Draw {
                allowed = 0;
                break;
            }
            if matches!(outcome, Wdl::Loss | Wdl::BlessedLoss) {
                m |= 1 << i;
                allowed &= bits;
            } else {
                allowed &= !bits;
            }
        }
        p.board.discard_piece_at(t);
        if allowed == 0 {
            None
        } else {
            assert_eq!(allowed, 1 << m);
            Some(m)
        }
    }
    fn visit(&mut self, p: &mut Setup, f: u32) {
        let (left, right) = (Square::new(f - 1), Square::new(f + 1));
        // The captured man disappears. The other target remains occupied.
        // Any attack by an off-target man forces a full set, outside the gaps.
        let occupied = p.board.occupied() | left | right;
        if [left, right]
            .into_iter()
            .any(|s| p.board.attacks_to(s, Color::White, occupied).any())
        {
            return;
        }
        let mut by_right = [None; 5];
        let mut wanted = 0;
        for (i, &r) in self.roles.iter().enumerate() {
            p.board.set_piece_at(right, r.of(Color::White));
            if let Some(x) = self.evaluate(p, left, self.candidates) {
                by_right[i] = Some(x);
                wanted |= self.partners[x];
            }
        }
        p.board.discard_piece_at(right);
        if wanted == 0 {
            return;
        }
        for &l in self.roles {
            p.board.set_piece_at(left, l.of(Color::White));
            let Some(y) = self.evaluate(p, right, wanted) else {
                continue;
            };
            for (i, &r) in self.roles.iter().enumerate() {
                let Some(x) = by_right[i] else { continue };
                if self.partners[x] & (1 << y) == 0 {
                    continue;
                }
                let mut q = p.clone();
                q.turn = Color::Black;
                q.board
                    .set_piece_at(Square::new(f + 8), Role::Pawn.of(Color::Black));
                q.board.set_piece_at(right, r.of(Color::White));
                let fen = Fen::try_from_setup(q).unwrap();
                let key = 32 * x.min(y) + x.max(y);
                self.hits[key] = format!(
                    "{},{},{},{},{}",
                    name(x.min(y)),
                    name(x.max(y)),
                    name(x),
                    name(y),
                    fen
                );
                eprintln!("{}", self.hits[key]);
                for (a, b) in [(x, y), (y, x)] {
                    self.partners[a] &= !(1 << b);
                    if self.partners[a] == 0 {
                        self.candidates &= !(1 << a)
                    }
                }
            }
        }
        p.board.discard_piece_at(left);
    }
}
fn main() {
    let args: Vec<_> = env::args().collect();
    assert!(
        matches!(args.len(), 3 | 5),
        "usage: search-mixed CACHE_DIR FOUR_TYPES [SURVIVORS MASK_A,MASK_B]"
    );
    let off: Vec<_> = args[2]
        .chars()
        .map(|c| Role::from_char(c).unwrap())
        .collect();
    assert_eq!(off.len(), 4);
    let mut explicit = Vec::new();
    let survivors: &[Role] = if args.len() == 5 {
        for c in args[3].chars() {
            let r = Role::from_char(c).unwrap();
            assert!(TYPES.contains(&r));
            explicit.push(r)
        }
        &explicit
    } else if off.iter().all(|&r| r == off[0]) {
        &TYPES
    } else if off.iter().all(|r| CORE.contains(r)) {
        &CORE
    } else {
        assert!(
            off[..3].iter().all(|&r| r == off[0]) && matches!(off[3], Role::Queen | Role::Rook)
        );
        &off[..1]
    };
    assert!(CORE.contains(&off[0]));
    let perm = permutations(&off);
    let mut tb = Tb::with_filesystem(Arc::new(cache::Cache));
    for (dir, n) in [("tables", 1260), ("tables6", 25), ("mixed", 130)] {
        assert_eq!(
            tb.add_directory(std::path::Path::new(&args[1]).join(dir))
                .unwrap(),
            n
        )
    }
    if let Some(path) = env::var_os("PAIR_EXTRA") {
        assert_eq!(tb.add_directory(path).unwrap(), 155);
    }
    let targeted = if args.len() == 5 {
        Some(args[4].as_str())
    } else {
        None
    };
    let mut s = Solver {
        tb: &tb,
        roles: survivors,
        hits: vec![String::new(); 1024],
        candidates: 0,
        partners: [0; 32],
        probes: 0,
    };
    let pairs = if decisive() {
        (0..31)
            .flat_map(|a| (a..31).map(move |b| format!("{},{},no", name(a), name(b))))
            .collect::<Vec<_>>()
            .join("\n")
    } else {
        include_str!("gaps.csv")
            .lines()
            .skip(1)
            .collect::<Vec<_>>()
            .join("\n")
    };
    let subset = env::var_os("PAIR_SUBSET").map(|path| std::fs::read_to_string(path).unwrap());
    for line in pairs.lines() {
        let g: Vec<_> = line.split(',').collect();
        if let Some(list) = &subset
            && !list.lines().any(|s| s == format!("{},{}", g[0], g[1]))
        {
            continue;
        }
        if g[2] != "no" {
            continue;
        }
        if let Some(required) = targeted.filter(|v| *v != "*")
            && required != format!("{},{}", g[0], g[1])
        {
            continue;
        }
        let (a, b) = (mask(g[0]), mask(g[1]));
        assert!(a <= b && b < 31);
        s.candidates |= 1 << a | 1 << b;
        s.partners[a] |= 1 << b;
        s.partners[b] |= 1 << a;
    }
    assert_ne!(s.candidates, 0);
    let mut total = 0;
    for f in 1..=3 {
        let mut p = Setup::empty();
        let free: Vec<_> = (0..64)
            .filter(|x| ![f - 1, f + 1, f + 8].contains(x))
            .map(Square::new)
            .collect();
        for (i, &a) in free.iter().enumerate() {
            for (j, &b) in free.iter().enumerate().skip(i + 1) {
                for (k, &c) in free.iter().enumerate().skip(j + 1) {
                    for &d in &free[k + 1..] {
                        let squares = [a, b, c, d];
                        for roles in &perm {
                            for (&sq, &r) in squares.iter().zip(roles) {
                                p.board.set_piece_at(sq, r.of(Color::White));
                            }
                            s.visit(&mut p, f);
                            total += 1;
                        }
                        for sq in squares {
                            p.board.discard_piece_at(sq);
                        }
                    }
                }
            }
        }
        eprintln!("source={f} groups={total} probes={}", s.probes);
    }
    assert_eq!(total, 3 * 61 * 60 * 59 * 58 / 24 * perm.len());
    for line in s.hits {
        if !line.is_empty() {
            println!("{line}")
        }
    }
}
