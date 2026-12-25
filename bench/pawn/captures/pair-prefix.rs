// Produce strategies that stop at the first capture following promotion.
// Public WDL orders moves. The replay program uses no public WDL tables.
#[path = "../../cross-check/cache.rs"]
mod cache;
use shakmaty::{CastlingMode, Color, Move, Position, fen::Fen, uci::UciMove, variant::Antichess};
use shakmaty_syzygy::{Tablebase, Wdl};
use std::{
    collections::{HashMap, HashSet},
    io::{self, BufRead},
    path::Path,
    sync::Arc,
};
type Tb = Tablebase<Antichess>;
fn decisive() -> bool {
    static MODE: std::sync::OnceLock<bool> = std::sync::OnceLock::new();
    *MODE.get_or_init(|| std::env::var_os("DECISIVE").is_some())
}
struct Strategy<'a> {
    tb: &'a Tb,
    win: bool,
    done: HashMap<Antichess, Option<Move>>,
    stack: HashSet<Antichess>,
    calls: usize,
}
fn black(tb: &Tb, p: &Antichess) -> bool {
    let w = tb.probe_wdl_after_zeroing(p).unwrap();
    match p.turn() {
        Color::White => matches!(w, Wdl::Loss | Wdl::BlessedLoss),
        Color::Black => matches!(w, Wdl::Win | Wdl::CursedWin),
    }
}
fn play(p: &Antichess, m: Move) -> Antichess {
    let mut q = p.clone();
    q.play_unchecked(m);
    q
}
fn uci(m: Move) -> String {
    UciMove::from_move(m, CastlingMode::Standard).to_string()
}
impl Strategy<'_> {
    fn solve(&mut self, p: &Antichess, d: u32) -> bool {
        if self.done.contains_key(p) {
            return true;
        }
        if self.stack.contains(p) {
            return !decisive() && !self.win;
        }
        self.calls += 1;
        if d == 0 || self.calls > 300_000 {
            return false;
        }
        self.stack.insert(p.clone());
        let ans = self.step(p, d);
        self.stack.remove(p);
        if let Some(chosen) = ans {
            self.done.insert(p.clone(), chosen);
            true
        } else {
            false
        }
    }
    fn step(&mut self, p: &Antichess, d: u32) -> Option<Option<Move>> {
        let moves = p.legal_moves();
        let turn = p.turn() == Color::Black;
        if moves.is_empty() {
            return (turn == self.win).then_some(None);
        }
        if !turn && moves[0].is_capture() {
            return self.win.then_some(None);
        }
        if turn != self.win {
            for m in moves {
                let q = play(p, m);
                if m.is_capture() {
                    if black(self.tb, &q) != self.win
                        || (decisive()
                            && !self.win
                            && self.tb.probe_wdl_after_zeroing(&q).unwrap() == Wdl::Draw)
                    {
                        return None;
                    }
                } else if !self.solve(&q, d - 1) {
                    return None;
                }
            }
            return Some(None);
        }
        let mut choices = vec![];
        for m in moves {
            let q = play(p, m);
            if self.done.contains_key(&q) {
                return Some(Some(m));
            }
            if black(self.tb, &q) != self.win
                || (decisive()
                    && !self.win
                    && self.tb.probe_wdl_after_zeroing(&q).unwrap() == Wdl::Draw)
            {
                continue;
            }
            if m.is_capture() {
                return Some(Some(m));
            }
            let replies = q.legal_moves();
            let score = if replies.is_empty() || replies[0].is_capture() {
                0
            } else {
                replies.len()
            };
            choices.push((score, m, q));
        }
        choices.sort_by_key(|(score, _, _)| *score);
        for (_, m, q) in choices {
            if self.solve(&q, d - 1) {
                return Some(Some(m));
            }
            // Fix White's policy deterministically. On failure discard the entire
            // attempt, including any safety cycles depending on this choice.
            if (!self.win && !decisive()) || self.calls > 300_000 {
                break;
            }
        }
        None
    }
    fn emit(&mut self, p: &Antichess, line: &mut String) {
        let Some(sel) = self.done.remove(p) else {
            return;
        };
        if let Some(m) = sel {
            line.push(' ');
            line.push_str(&uci(m));
            if !m.is_capture() {
                self.emit(&play(p, m), line)
            }
        } else {
            let mut moves = p.legal_moves();
            moves.sort_by_key(|m| (m.from().unwrap(), m.to()));
            for m in moves {
                if !m.is_capture() {
                    self.emit(&play(p, m), line)
                }
            }
        }
    }
}
fn proof(tb: &Tb, p: &Antichess, win: bool, line: &mut String) -> bool {
    assert_eq!(black(tb, p), win);
    for d in if win || decisive() {
        vec![4, 6, 8, 12, 16, 24, 36, 64]
    } else {
        vec![400]
    } {
        let mut strategy = Strategy {
            tb,
            win,
            done: HashMap::new(),
            stack: HashSet::new(),
            calls: 0,
        };
        if strategy.solve(p, d) {
            strategy.emit(p, line);
            return true;
        }
    }
    false
}
fn process(tb: &Tb, s: &str) -> Option<String> {
    let fields: Vec<_> = s.split(',').collect();
    let p: Antichess = fields[4]
        .parse::<Fen>()
        .unwrap()
        .into_position(CastlingMode::Standard)
        .unwrap();
    let mut moves = p.legal_moves();
    assert_eq!(moves.len(), 10);
    moves.sort_by_key(|m| uci(*m));
    let mut packed = String::new();
    for m in moves {
        let direction = usize::from(m.from().unwrap().file() < m.to().file());
        let win =
            fields[direction + 2].contains(m.promotion().unwrap().char().to_ascii_uppercase());
        packed.push_str(&uci(m));
        if !proof(tb, &play(&p, m), win, &mut packed) {
            eprintln!("incomplete {} {s}", uci(m));
            return None;
        }
        packed.push('\n');
    }
    Some(packed)
}
fn main() {
    let arg = std::env::args().nth(1).unwrap();
    let mut tb = Tb::with_filesystem(Arc::new(cache::Cache));
    if let Some(all) = std::env::var_os("PAIR_ALL") {
        assert_eq!(
            tb.add_directory(Path::new(&arg).join("tables")).unwrap(),
            1260
        );
        assert_eq!(tb.add_directory(all).unwrap(), 630);
    } else {
        for (dir, n) in [("tables", 1260), ("tables6", 25), ("mixed", 130)] {
            assert_eq!(tb.add_directory(Path::new(&arg).join(dir)).unwrap(), n);
        }
        if let Some(path) = std::env::var_os("PAIR_EXTRA") {
            assert_eq!(tb.add_directory(path).unwrap(), 155);
        }
    }
    let mut seen = HashSet::new();
    for line in io::stdin().lock().lines() {
        let s = line.unwrap();
        let key = s.split(',').take(2).collect::<Vec<_>>().join(",");
        if seen.contains(&key) {
            continue;
        }
        if let Some(data) = process(&tb, &s) {
            eprintln!("verified candidate {key} bytes={}", data.len());
            println!("{s}");
            print!("{data}");
            seen.insert(key);
        }
    }
}
