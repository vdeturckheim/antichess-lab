mod cache;
// Independent enumeration of the smaller last-rank populations. Explicit
// file placements on all eight files, without mirroring or rank indexing.
use shakmaty::{CastlingMode, Color, FromSetup, Position, Role, Setup, Square, variant::Antichess};
use shakmaty_syzygy::{Tablebase, Wdl};
use std::env;

const TYPES: &str = "NBRQK";
type Counts = [[u64; 32]; 2];

fn visit(
    tb: &Tablebase<Antichess>,
    pos: &mut Setup,
    role: Role,
    left: u32,
    start: u32,
    counts: &mut Counts,
) {
    if left != 0 {
        for i in start..=64 - left {
            let s = Square::new(i);
            if pos.board.occupied().contains(s) {
                continue;
            }
            pos.board.set_piece_at(s, role.of(Color::White));
            visit(tb, pos, role, left - 1, i + 1, counts);
            pos.board.discard_piece_at(s);
        }
        return;
    }
    let p = Antichess::from_setup(pos.clone(), CastlingMode::Standard).unwrap();
    let moves = p.legal_moves();
    let Some(first) = moves.first() else {
        return;
    };
    let takes = usize::from(first.is_capture());
    let mut mask = 0;
    for m in moves {
        let mut q = p.clone();
        q.play_unchecked(m);
        let w = tb.probe_wdl_after_zeroing(&q).unwrap();
        if matches!(w, Wdl::Loss | Wdl::BlessedLoss) {
            mask |= 1
                << TYPES
                    .find(m.promotion().unwrap().char().to_ascii_uppercase())
                    .unwrap();
        }
    }
    counts[takes][mask] += 1;
}
fn enumerate(tb: &Tablebase<Antichess>, role: Role, n: u32) -> Counts {
    let mut counts = [[0; 32]; 2];
    for f in 0..8 {
        let mut pos = Setup::empty();
        pos.turn = Color::Black;
        pos.board
            .set_piece_at(Square::new(f + 8), Role::Pawn.of(Color::Black));
        visit(tb, &mut pos, role, n, 0, &mut counts);
    }
    counts
}

// Reverse the final Black move. The same five-man White occupancy
// and promoted square can arise from a push or from either capture.
// It needs probing only once for all these possible predecessors.
fn outcomes(tb: &Tablebase<Antichess>, board: &mut Setup, t: Square) -> usize {
    // If White has to take the only Black man, every promotion wins.
    if board
        .board
        .attacks_to(t, Color::White, board.board.occupied())
        .any()
    {
        return 31;
    }
    let mut result = 0;
    for (i, c) in TYPES.chars().enumerate() {
        board
            .board
            .set_piece_at(t, Role::from_char(c).unwrap().of(Color::Black));
        let q = Antichess::from_setup(board.clone(), CastlingMode::Standard).unwrap();
        board.board.discard_piece_at(t);
        if matches!(
            tb.probe_wdl_after_zeroing(&q).unwrap(),
            Wdl::Loss | Wdl::BlessedLoss
        ) {
            result |= 1 << i;
        }
    }
    result
}

struct Reverse<'a> {
    tb: &'a Tablebase<Antichess>,
    target: u32,
    role: Role,
    counts: Counts,
}
impl Reverse<'_> {
    fn visit(&mut self, pos: &mut Setup, left: u32, start: u32) {
        if left != 0 {
            for i in start..=64 - left {
                if i == self.target {
                    continue;
                }
                let s = Square::new(i);
                pos.board.set_piece_at(s, self.role.of(Color::White));
                self.visit(pos, left - 1, i + 1);
                pos.board.discard_piece_at(s);
            }
            return;
        }
        let t = self.target;
        let target = Square::new(t);
        let occ = pos.board.occupied();
        let occupied = |i| occ.contains(Square::new(i));
        let win = outcomes(self.tb, pos, target);
        // Count only pawn files a-d and double by file reflection. The
        // promoted piece can stand on file e after a capture from d.
        if t < 4 && !occupied(t + 8) && !occupied(t + 1) && (t == 0 || !occupied(t - 1)) {
            self.counts[0][win] += 2;
        }
        for file in [t.wrapping_sub(1), t + 1] {
            if file >= 4 || occupied(file + 8) {
                continue;
            }
            // Restore a White man on t before Black's capture. When
            // another capture is possible, count only from the lower
            // destination file and take the union over both choices.
            let other = (2 * file).wrapping_sub(t);
            let both = other < 8 && occupied(other);
            if both && other < t {
                continue;
            }
            let mut union = win;
            if both {
                let second = Square::new(other);
                pos.board.discard_piece_at(second);
                pos.board.set_piece_at(target, self.role.of(Color::White));
                union |= outcomes(self.tb, pos, second);
                pos.board.discard_piece_at(target);
                pos.board.set_piece_at(second, self.role.of(Color::White));
            }
            self.counts[1][union] += 2;
        }
    }
}
fn reverse(tb: &Tablebase<Antichess>, role: Role, n: u32) -> Counts {
    let mut pass = Reverse {
        tb,
        role,
        target: 0,
        counts: [[0; 32]; 2],
    };
    for t in 0..=4 {
        pass.target = t;
        pass.visit(&mut Setup::empty(), n, 0);
    }
    pass.counts
}
fn emit(name: &str, action: &str, counts: [u64; 32]) {
    for (mask, total) in counts.into_iter().enumerate() {
        if total == 0 {
            continue;
        }
        let mut win: String = TYPES
            .chars()
            .enumerate()
            .filter(|(k, _)| mask & (1 << k) != 0)
            .map(|(_, x)| x)
            .collect();
        if win.is_empty() {
            win.push('-');
        }
        println!("{name},{action},{win},{total}");
    }
}
fn main() {
    let args: Vec<_> = env::args().collect();
    assert_eq!(args.len(), 3, "usage: count-promotions TABLE_DIR SIX_DIR");
    let mut tb = Tablebase::<Antichess>::with_filesystem(std::sync::Arc::new(cache::Cache));
    assert_eq!(tb.add_directory(&args[1]).unwrap(), 1260);
    assert_eq!(tb.add_directory(&args[2]).unwrap(), 25);
    for c in TYPES.chars() {
        let role = Role::from_char(c).unwrap();
        let name = |n| format!("{}vP", c.to_string().repeat(n));
        let mut fourth = [0; 32];
        for n in 1..=4 {
            let [push, capture] = enumerate(&tb, role, n);
            if n == 4 {
                fourth = push;
            }
            emit(&name(n as usize), "push", push);
            emit(&name(n as usize), "capture", capture);
        }
        let [again, take_five] = reverse(&tb, role, 4);
        assert_eq!(fourth, again, "forward/reverse disagreement {c}");
        let [push_five, take_six] = reverse(&tb, role, 5);
        emit(&name(5), "push", push_five);
        emit(&name(5), "capture", take_five);
        emit(&name(6), "capture", take_six);
        eprintln!("completed {c}");
    }
}
