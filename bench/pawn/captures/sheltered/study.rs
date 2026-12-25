// Screen both targets for an immediate White capture. A full destination
// must pass all five single-type tests before we probe any partner set.
#[path = "../../../cross-check/cache.rs"]
mod cache;
use shakmaty::{CastlingMode, Color, FromSetup, Role, Setup, Square, fen::Fen, variant::Antichess};
use shakmaty_syzygy::{Tablebase, Wdl};
use std::{env, path::Path, sync::Arc};

type Tb = Tablebase<Antichess>;
const TYPES: [Role; 5] = [
    Role::Knight,
    Role::Bishop,
    Role::Rook,
    Role::Queen,
    Role::King,
];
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
fn permutations(v: &[Role]) -> Vec<Vec<Role>> {
    if v.is_empty() {
        return vec![vec![]];
    }
    let mut all = vec![];
    for i in 0..v.len() {
        if v[..i].contains(&v[i]) {
            continue;
        }
        let mut tail = v.to_vec();
        let x = tail.remove(i);
        for mut p in permutations(&tail) {
            p.push(x);
            all.push(p)
        }
    }
    all
}
fn child_name(off: &[Role], survivor: Role) -> String {
    let mut roles = off.to_vec();
    roles.push(survivor);
    roles.sort_by_key(|r| "kqrbn".find(r.char()).unwrap());
    roles
        .iter()
        .map(|r| r.char().to_ascii_uppercase())
        .collect()
}
#[derive(Default)]
struct Bin {
    count: u64,
    fen: String,
    l: usize,
    r: usize,
}
struct Scan<'a> {
    tb: &'a Tb,
    f: u32,
    roles: Vec<Role>,
    bins: [Bin; 32],
    groups: u64,
    quiet: u64,
    probes: u64,
}
impl Scan<'_> {
    fn wins(&mut self, p: &mut Setup, t: Square, short: bool) -> usize {
        let mut mask = 0;
        for i in [1, 2, 3, 4, 0] {
            p.board.set_piece_at(t, TYPES[i].of(Color::Black));
            let q = Antichess::from_setup(p.clone(), CastlingMode::Standard).unwrap();
            self.probes += 1;
            if matches!(
                self.tb.probe_wdl_after_zeroing(&q).unwrap(),
                Wdl::Loss | Wdl::BlessedLoss
            ) {
                mask |= 1 << i
            } else if short {
                break;
            }
        }
        p.board.discard_piece_at(t);
        mask
    }
    fn visit(&mut self, p: &mut Setup) {
        self.groups += 1;
        let (l, r) = (Square::new(self.f - 1), Square::new(self.f + 1));
        let occ = p.board.occupied() | l | r;
        if [l, r]
            .into_iter()
            .any(|s| p.board.attacks_to(s, Color::White, occ).any())
        {
            return;
        }
        self.quiet += 1;
        for (full, partner) in [(l, r), (r, l)] {
            for i in 0..self.roles.len() {
                let role = self.roles[i];
                p.board.set_piece_at(partner, role.of(Color::White));
                let ok = !p
                    .board
                    .attacks_to(full, Color::White, p.board.occupied())
                    .any()
                    && self.wins(p, full, true) == 31;
                p.board.discard_piece_at(partner);
                if !ok {
                    continue;
                }
                for j in 0..self.roles.len() {
                    p.board.set_piece_at(full, self.roles[j].of(Color::White));
                    if !p
                        .board
                        .attacks_to(partner, Color::White, p.board.occupied())
                        .any()
                    {
                        let m = self.wins(p, partner, false);
                        // If both sets are full, count the parent from the left only.
                        if m != 31 || full == l {
                            if self.roles.len() == 5 && p.board.occupied().count() == 4 {
                                let mut q = p.clone();
                                q.turn = Color::Black;
                                q.board.set_piece_at(partner, role.of(Color::White));
                                q.board.set_piece_at(
                                    Square::new(self.f + 8),
                                    Role::Pawn.of(Color::Black),
                                );
                                let (a, b) = if full == l { (31, m) } else { (m, 31) };
                                eprintln!(
                                    "row {},{},{}",
                                    name(a),
                                    name(b),
                                    Fen::try_from_setup(q).unwrap()
                                );
                            }
                            let b = &mut self.bins[m];
                            if b.count == 0 {
                                let mut q = p.clone();
                                q.turn = Color::Black;
                                q.board.set_piece_at(partner, role.of(Color::White));
                                q.board.set_piece_at(
                                    Square::new(self.f + 8),
                                    Role::Pawn.of(Color::Black),
                                );
                                b.fen = Fen::try_from_setup(q).unwrap().to_string();
                                (b.l, b.r) = if full == l { (31, m) } else { (m, 31) };
                                eprintln!("hit {},{},{},{}", name(m), name(b.l), name(b.r), b.fen);
                            }
                            b.count += 2;
                        }
                    }
                    p.board.discard_piece_at(full);
                }
            }
        }
    }
    fn place(&mut self, p: &mut Setup, v: &[Role], start: u32) {
        if v.is_empty() {
            self.visit(p);
            return;
        }
        for i in start..=64 - v.len() as u32 {
            if [self.f - 1, self.f + 1, self.f + 8].contains(&i) {
                continue;
            }
            let s = Square::new(i);
            p.board.set_piece_at(s, v[0].of(Color::White));
            self.place(p, &v[1..], i + 1);
            p.board.discard_piece_at(s);
        }
    }
}
fn main() {
    let args: Vec<_> = env::args().collect();
    assert_eq!(
        args.len(),
        4,
        "usage: sheltered CACHE_DIR OFF_TARGET_MATERIAL PAWN_FILE(1..3)"
    );
    let dir = Path::new(&args[1]);
    let mut tb = Tb::with_filesystem(Arc::new(cache::Cache));
    assert_eq!(tb.add_directory(dir.join("tables")).unwrap(), 1260);
    let off: Vec<_> = args[2]
        .chars()
        .map(|x| Role::from_char(x).unwrap())
        .collect();
    assert!(off.len() <= 4 && off.iter().all(|x| TYPES.contains(x)));
    let mut roles = TYPES.to_vec();
    if off.len() == 4 {
        for (key, count) in [("tables6", 25), ("mixed", 130)] {
            assert_eq!(tb.add_directory(dir.join(key)).unwrap(), count)
        }
        roles.retain(|&r| {
            let mat = child_name(&off, r);
            ["tables6", "mixed"]
                .iter()
                .any(|k| dir.join(k).join(format!("{mat}vN.stbw")).exists())
        });
        assert!(!roles.is_empty());
    }
    let f = args[3].parse::<u32>().unwrap();
    assert!((1..=3).contains(&f));
    let mut scan = Scan {
        tb: &tb,
        f,
        roles,
        bins: std::array::from_fn(|_| Bin::default()),
        groups: 0,
        quiet: 0,
        probes: 0,
    };
    let rows = permutations(&off);
    for row in &rows {
        scan.place(&mut Setup::empty(), row, 0)
    }
    let choose = (1..=off.len() as u64).fold(1, |n, i| n * (62 - i) / i);
    assert_eq!(scan.groups, choose * rows.len() as u64);
    eprintln!(
        "groups={} quiet={} probes={}",
        scan.groups, scan.quiet, scan.probes
    );
    for (m, b) in scan.bins.iter().enumerate() {
        if b.count != 0 {
            println!(
                "{},{},{},{},{},{},{},{}",
                off.len() + 2,
                args[2],
                f,
                name(m),
                b.count,
                name(b.l),
                name(b.r),
                b.fen
            )
        }
    }
}
