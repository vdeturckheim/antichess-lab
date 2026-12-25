// Two legal captures against five White men. Each destination's result
// depends on the opposite target's role but not on the removed one.
#[path = "../../cross-check/cache.rs"]
mod cache;
use shakmaty::{CastlingMode, Color, FromSetup, Role, Setup, Square, fen::Fen, variant::Antichess};
use shakmaty_syzygy::{Tablebase, Wdl};
use std::{env, sync::Arc};
type Tb = Tablebase<Antichess>;
const TYPES: [Role; 5] = [
    Role::Knight,
    Role::Bishop,
    Role::Rook,
    Role::Queen,
    Role::King,
];
fn name(mask: usize) -> String {
    if mask == 0 {
        return "-".into();
    }
    TYPES
        .iter()
        .enumerate()
        .filter(|(i, _)| mask & (1 << i) != 0)
        .map(|(_, r)| r.char().to_ascii_uppercase())
        .collect()
}
#[derive(Default)]
struct Cell {
    n: u64,
    fen: String,
    left: usize,
    right: usize,
}
struct Tally<'a> {
    tb: &'a Tb,
    source: Square,
    left: Square,
    right: Square,
    probes: u64,
    counts: Vec<Cell>,
    matrix: [[u64; 3]; 3],
}
impl Tally<'_> {
    fn outcomes(&mut self, p: &mut Setup, t: Square, other: Square) -> [usize; 5] {
        let mut outputs = [0; 5];
        for (i, survivor) in TYPES.iter().enumerate() {
            p.board.set_piece_at(other, survivor.of(Color::White));
            // A mandatory White reply takes the last Black man.
            if p.board
                .attacks_to(t, Color::White, p.board.occupied())
                .any()
            {
                outputs[i] = 63; // low five bits for wins, bit five for immediacy
                continue;
            }
            for (b, role) in TYPES.iter().enumerate() {
                p.board.set_piece_at(t, role.of(Color::Black));
                let q = Antichess::from_setup(p.clone(), CastlingMode::Standard).unwrap();
                self.probes += 1;
                if matches!(
                    self.tb.probe_wdl_after_zeroing(&q).unwrap(),
                    Wdl::Loss | Wdl::BlessedLoss
                ) {
                    outputs[i] |= 1 << b;
                }
            }
            p.board.discard_piece_at(t);
        }
        p.board.discard_piece_at(other);
        outputs
    }
    fn visit(&mut self, p: &mut Setup, left: u32, start: u32) {
        if left > 0 {
            for i in start..=64 - left {
                let sq = Square::new(i);
                if [self.source, self.left, self.right].contains(&sq) {
                    continue;
                }
                for role in TYPES {
                    p.board.set_piece_at(sq, role.of(Color::White));
                    self.visit(p, left - 1, i + 1);
                }
                p.board.discard_piece_at(sq);
            }
            return;
        }
        let a = self.outcomes(p, self.left, self.right);
        let b = self.outcomes(p, self.right, self.left);
        for (right_role, &x) in a.iter().enumerate() {
            for (left_role, &y) in b.iter().enumerate() {
                let immediate = (x >> 5) + (y >> 5);
                let (x, y) = (x & 31, y & 31);
                let full = usize::from(x == 31) + usize::from(y == 31);
                let unusual = full > immediate && self.matrix[immediate][full] == 0;
                self.matrix[immediate][full] += 2;
                let entry = &mut self.counts[32 * x.min(y) + x.max(y)];
                if entry.n == 0 || unusual {
                    let mut witness = p.clone();
                    witness.turn = Color::Black;
                    witness
                        .board
                        .set_piece_at(self.source, Role::Pawn.of(Color::Black));
                    witness
                        .board
                        .set_piece_at(self.left, TYPES[left_role].of(Color::White));
                    witness
                        .board
                        .set_piece_at(self.right, TYPES[right_role].of(Color::White));
                    let diagram = Fen::try_from_setup(witness).unwrap().to_string();
                    if unusual {
                        eprintln!(
                            "immediate={immediate} full={full} left={} right={} {diagram}",
                            name(x),
                            name(y)
                        );
                    }
                    if entry.n == 0 {
                        entry.fen = diagram;
                        entry.left = x;
                        entry.right = y;
                    }
                }
                entry.n += 2;
            }
        }
    }
}
fn main() {
    let path = env::args().nth(1).expect("usage: pairs-five TABLE_DIR");
    let small = env::args().nth(2).is_some_and(|v| v == "--small");
    if small {
        println!("white,mask_a,mask_b,positions,left_wins,right_wins,fen");
    }
    let mut tb = Tb::with_filesystem(Arc::new(cache::Cache));
    assert_eq!(tb.add_directory(path).unwrap(), 1260);
    for n in 2..=if small { 4 } else { 5 } {
        let mut matrix = [[0u64; 3]; 3];
        let mut counts: Vec<Cell> = (0..1024).map(|_| Cell::default()).collect();
        let mut probes = 0;
        for f in 1..=3 {
            let mut tally = Tally {
                tb: &tb,
                source: Square::new(f + 8),
                left: Square::new(f - 1),
                right: Square::new(f + 1),
                probes: 0,
                counts,
                matrix,
            };
            tally.visit(&mut Setup::empty(), n - 2, 0);
            matrix = tally.matrix;
            counts = tally.counts;
            probes += tally.probes;
            eprintln!(
                "source={f} pairs={} probes={probes}",
                counts.iter().filter(|x| x.n != 0).count()
            );
        }
        eprintln!("white={n} immediate x all-five {matrix:?}");
        if n < 5 {
            if small {
                for (i, c) in counts.iter().enumerate() {
                    if c.n > 0 {
                        println!(
                            "{n},{},{},{},{},{},{}",
                            name(i / 32),
                            name(i % 32),
                            c.n,
                            name(c.left),
                            name(c.right),
                            c.fen
                        )
                    }
                }
            }
            continue;
        }
        println!("mask_a,mask_b,positions,left_wins,right_wins,fen");
        let mut total = 0;
        for (index, c) in counts.into_iter().enumerate() {
            if c.n == 0 {
                continue;
            }
            println!(
                "{},{},{},{},{},{}",
                name(index / 32),
                name(index % 32),
                c.n,
                name(c.left),
                name(c.right),
                c.fen
            );
            total += c.n;
        }
        assert_eq!(total, 6 * 61 * 60 * 59 / 6 * 3125);
    }
}
