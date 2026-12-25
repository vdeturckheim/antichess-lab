// Forward census by legal moves. White is pawnless. Black's pawn must
// promote by capture, with one or two possible destination squares.
#[path = "../../cross-check/cache.rs"]
mod cache;
use shakmaty::{
    CastlingMode, Color, EnPassantMode, FromSetup, Position, Role, Setup, Square, fen::Fen,
    variant::Antichess,
};
use shakmaty_syzygy::{Tablebase, Wdl};
use std::{env, sync::Arc};

type Tb = Tablebase<Antichess>;
const PIECES: [Role; 5] = [
    Role::Knight,
    Role::Bishop,
    Role::Rook,
    Role::Queen,
    Role::King,
];
fn name(bits: usize) -> String {
    if bits == 0 {
        return "-".to_string();
    }
    PIECES
        .iter()
        .enumerate()
        .filter(|(i, _)| bits & (1 << i) != 0)
        .map(|(_, p)| p.char().to_ascii_uppercase())
        .collect()
}
fn masks(tb: &Tb, p: &Antichess) -> [usize; 2] {
    let mut result = [0; 2];
    let moves = p.legal_moves();
    assert!(matches!(moves.len(), 5 | 10));
    for m in moves {
        assert!(m.is_capture());
        let role = m.promotion().unwrap();
        let mut q = p.clone();
        q.play_unchecked(m);
        if matches!(
            tb.probe_wdl_after_zeroing(&q).unwrap(),
            Wdl::Loss | Wdl::BlessedLoss
        ) {
            let d = usize::from(m.to().file() > m.from().unwrap().file());
            result[d] |= 1 << PIECES.iter().position(|&r| r == role).unwrap();
        }
    }
    result
}
#[derive(Clone, Default)]
struct Bin {
    count: u64,
    fen: String,
    sides: [usize; 2],
}
struct Census {
    n: u32,
    destinations: u32,
    bins: [Bin; 32],
    // Unordered pair of destination masks for a split capture.
    pairs: [[u64; 32]; 32],
}
fn walk(tb: &Tb, totals: &mut Census, setup: &mut Setup, left: u32, start: u32, blocked: u64) {
    if left != 0 {
        for i in start..=64 - left {
            if blocked & (1 << i) != 0 {
                continue;
            }
            let s = Square::new(i);
            for role in PIECES {
                setup.board.set_piece_at(s, role.of(Color::White));
                walk(tb, totals, setup, left - 1, i + 1, blocked);
            }
            setup.board.discard_piece_at(s);
        }
        return;
    }
    let p = Antichess::from_setup(setup.clone(), CastlingMode::Standard).unwrap();
    let [a, b] = masks(tb, &p);
    let bin = &mut totals.bins[a | b];
    if bin.count == 0 {
        bin.fen = Fen::from_position(&p, EnPassantMode::Legal).to_string();
        bin.sides = [a, b];
    }
    // Mirror by file. With a sole target, its captured role is immaterial.
    bin.count += if totals.destinations == 1 { 10 } else { 2 };
    if totals.destinations == 2 {
        totals.pairs[a.min(b)][a.max(b)] += 2;
    }
}
fn enumerate(tb: &Tb, n: u32, d: u32) -> Census {
    let mut result = Census {
        n,
        destinations: d,
        bins: std::array::from_fn(|_| Bin::default()),
        pairs: [[0; 32]; 32],
    };
    for file in 0..4u32 {
        let mut s = Setup::empty();
        s.turn = Color::Black;
        s.board
            .set_piece_at(Square::new(file + 8), Role::Pawn.of(Color::Black));
        let mut blocked = 1 << (file + 8);
        let right = Square::new(file + 1);
        blocked |= 1 << (file + 1);
        if file > 0 {
            blocked |= 1 << (file - 1);
        }
        if d == 1 {
            for i in [file.wrapping_sub(1), file + 1] {
                if i > 7 {
                    continue;
                }
                let t = Square::new(i);
                s.board.set_piece_at(t, Role::Knight.of(Color::White));
                walk(tb, &mut result, &mut s, n - 1, 0, blocked);
                s.board.discard_piece_at(t);
            }
        } else if file > 0 {
            let left = Square::new(file - 1);
            for a in PIECES {
                s.board.set_piece_at(left, a.of(Color::White));
                for b in PIECES {
                    s.board.set_piece_at(right, b.of(Color::White));
                    walk(tb, &mut result, &mut s, n - 2, 0, blocked);
                }
            }
        }
    }
    let choose = |size: u64, k: u32| (1..=k as u64).fold(1, |a, i| a * (size + 1 - i) / i);
    let expected = if d == 1 {
        2 * choose(62, n - 1) + 12 * choose(61, n - 1)
    } else {
        6 * choose(61, n - 2)
    } * 5u64.pow(n);
    assert_eq!(result.bins.iter().map(|b| b.count).sum::<u64>(), expected);
    result
}
fn main() {
    let args: Vec<_> = env::args().collect();
    assert_eq!(args.len(), 3, "usage: capture-masks TABLE_DIR pairs.csv");
    let mut tb = Tb::with_filesystem(Arc::new(cache::Cache));
    assert_eq!(tb.add_directory(&args[1]).unwrap(), 1260);
    let mut pairs = String::from("white,mask_a,mask_b,positions\n");
    println!("white,destinations,winning_types,positions,left_wins,right_wins,fen");
    for n in 1..=4 {
        for d in (1..=n.min(2)).rev() {
            let c = enumerate(&tb, n, d);
            let mut distinct = 0;
            for (i, b) in c.bins.iter().enumerate() {
                if b.count == 0 {
                    continue;
                }
                let [a, z] = b.sides;
                println!(
                    "{},{},{},{},{},{},{}",
                    c.n,
                    d,
                    name(i),
                    b.count,
                    name(a),
                    name(z),
                    b.fen
                );
                distinct += 1;
            }
            if d == 2 {
                for (i, row) in c.pairs.iter().enumerate() {
                    for (j, &total) in row.iter().enumerate() {
                        if total != 0 {
                            pairs.push_str(&format!("{n},{},{},{total}\n", name(i), name(j)));
                        }
                    }
                }
            }
            eprintln!("n={n} d={d} distinct={distinct}");
        }
    }
    std::fs::write(&args[2], pairs).unwrap();
}
