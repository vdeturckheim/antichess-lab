// Black's result is a base-three digit per promotion, in NBRQK order.
// Enumerate only b2,c2,d2. Restoring reflections swaps the outcomes.
#[path = "../../../cross-check/cache.rs"]
mod cache;
use shakmaty::{CastlingMode, Color, FromSetup, Role, Setup, Square, fen::Fen, variant::Antichess};
use shakmaty_syzygy::{Tablebase, Wdl};
use std::{collections::BTreeMap, env, sync::Arc};
type Tb = Tablebase<Antichess>;
const TYPES: [Role; 5] = [
    Role::Knight,
    Role::Bishop,
    Role::Rook,
    Role::Queen,
    Role::King,
];
fn label(mut x: u16) -> String {
    (0..5)
        .map(|_| {
            let digit = x % 3;
            x /= 3;
            b"LDW"[digit as usize] as char
        })
        .collect()
}
fn score(tb: &Tb, p: &mut Setup, target: Square, other: Square) -> [u16; 5] {
    let mut results = [0; 5];
    for (i, &role) in TYPES.iter().enumerate() {
        p.board.set_piece_at(other, role.of(Color::White));
        if p.board
            .attacks_to(target, Color::White, p.board.occupied())
            .any()
        {
            results[i] = 242;
        } else {
            for &piece in TYPES.iter().rev() {
                p.board.set_piece_at(target, piece.of(Color::Black));
                let q = Antichess::from_setup(p.clone(), CastlingMode::Standard).unwrap();
                results[i] = results[i] * 3
                    + match tb.probe_wdl_after_zeroing(&q).unwrap() {
                        Wdl::Loss | Wdl::BlessedLoss => 2,
                        Wdl::Draw => 1,
                        _ => 0,
                    };
            }
            p.board.discard_piece_at(target);
        }
    }
    p.board.discard_piece_at(other);
    results
}
type Bins = BTreeMap<(u16, u16), (u64, String)>;
fn enumerate(tb: &Tb, file: u32, p: &mut Setup, more: u32, from: u32, bins: &mut Bins) {
    let (left, right, pawn) = (
        Square::new(file - 1),
        Square::new(file + 1),
        Square::new(file + 8),
    );
    if more > 0 {
        for s in from..=64 - more {
            let sq = Square::new(s);
            if [left, right, pawn].contains(&sq) {
                continue;
            }
            for role in TYPES {
                p.board.set_piece_at(sq, role.of(Color::White));
                enumerate(tb, file, p, more - 1, s + 1, bins);
            }
            p.board.discard_piece_at(sq);
        }
        return;
    }
    record(tb, file, p, bins);
}
fn record(tb: &Tb, file: u32, p: &mut Setup, bins: &mut Bins) {
    let (left, right, pawn) = (
        Square::new(file - 1),
        Square::new(file + 1),
        Square::new(file + 8),
    );
    let l = score(tb, p, left, right);
    let r = score(tb, p, right, left);
    for (i, &a) in l.iter().enumerate() {
        for (j, &b) in r.iter().enumerate() {
            let entry = bins.entry((a.min(b), a.max(b))).or_insert_with(|| {
                let mut q = p.clone();
                q.turn = Color::Black;
                q.board.set_piece_at(left, TYPES[j].of(Color::White));
                q.board.set_piece_at(right, TYPES[i].of(Color::White));
                q.board.set_piece_at(pawn, Role::Pawn.of(Color::Black));
                (
                    0,
                    format!(
                        "{},{},{}",
                        label(a),
                        label(b),
                        Fen::try_from_setup(q).unwrap()
                    ),
                )
            });
            entry.0 += 2;
        }
    }
}
fn main() {
    if env::args().len() == 4 {
        return six();
    }
    let mut tb = Tb::with_filesystem(Arc::new(cache::Cache));
    assert_eq!(tb.add_directory(env::args().nth(1).unwrap()).unwrap(), 1260);
    println!("white,code_a,code_b,positions,left,right,fen");
    for n in 2..=5 {
        let mut result = Bins::new();
        std::thread::scope(|scope| {
            let table = &tb;
            let workers: Vec<_> = (1..=3)
                .map(|file| {
                    scope.spawn(move || {
                        let mut counts = Bins::new();
                        enumerate(table, file, &mut Setup::empty(), n - 2, 0, &mut counts);
                        counts
                    })
                })
                .collect();
            for t in workers {
                for (k, (c, s)) in t.join().unwrap() {
                    result.entry(k).or_insert((0, s)).0 += c;
                }
            }
        });
        let mut total = 0;
        for ((a, b), (count, s)) in result {
            total += count;
            println!("{n},{a},{b},{count},{s}");
        }
        assert_eq!(total, [150, 45750, 6862500, 674812500][(n - 2) as usize]);
        eprintln!("n={n} total={total}");
    }
}

// Fix a multiset of four men away from the two promotion squares. Iterate
// every ordered placement, quotienting permutations of identical pieces.
fn fixed(tb: &Tb, file: u32, p: &mut Setup, roles: &[Role], from: u32, bins: &mut Bins) {
    if roles.is_empty() {
        return record(tb, file, p, bins);
    }
    let further = roles.get(1) == Some(&roles[0]);
    for i in from..64 {
        let sq = Square::new(i);
        if [file + 8, file - 1, file + 1].contains(&i) || p.board.piece_at(sq).is_some() {
            continue;
        }
        p.board.set_piece_at(sq, roles[0].of(Color::White));
        fixed(
            tb,
            file,
            p,
            &roles[1..],
            if further { i + 1 } else { 0 },
            bins,
        );
        p.board.discard_piece_at(sq);
    }
}
fn six() {
    let mut args = env::args().skip(1);
    let mut tb = Tb::with_filesystem(Arc::new(cache::Cache));
    assert_eq!(tb.add_directory("build/cross-check/tables").unwrap(),1260);
    assert!((25..=630).contains(&tb.add_directory(args.next().unwrap()).unwrap()));
    let material = args.next().unwrap();
    let roles: Vec<_> = material
        .chars()
        .map(|c| Role::from_char(c).unwrap())
        .collect();
    assert_eq!(roles.len(), 4);
    let mut denominator = 1;
    for &role in &TYPES {
        let n = roles.iter().filter(|&&r| r == role).count();
        denominator *= (1..=n as u64).product::<u64>();
    }
    let order: Vec<_> = roles
        .iter()
        .map(|r| TYPES.iter().position(|v| v == r).unwrap())
        .collect();
    assert!(order.is_sorted());
    let file: u32 = args.next().unwrap().parse().unwrap();
    assert!((1..=3).contains(&file));
    let mut result = Bins::new();
    fixed(&tb, file, &mut Setup::empty(), &roles, 0, &mut result);
    let mut count = 0;
    for ((a, b), (n, s)) in result {
        count += n;
        println!("6,{a},{b},{n},{s}");
    }
    assert_eq!(count, 2 * 25 * 61 * 60 * 59 * 58 / denominator);
}
