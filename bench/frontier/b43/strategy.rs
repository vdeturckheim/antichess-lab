#[path = "../../cross-check/cache.rs"]
mod cache;
// Synthesize a Black strategy. A shallow prefix search chooses routes
// into locally available tables. Only independent replay certifies a win.
use shakmaty::{
    CastlingMode, Color, Move, Position, Role, fen::Fen, uci::UciMove, variant::Antichess,
};
use shakmaty_syzygy::{Tablebase, Wdl};
use std::{
    collections::{HashMap, HashSet},
    env,
};
type Pos = Antichess;
struct Search {
    tb: Tablebase<Pos>,
    boundary: usize,
    choice: HashMap<Pos, Move>,
    known: HashMap<Pos, bool>,
    failed: HashMap<Pos, usize>,
}
impl Search {
    fn force(&mut self, p: Pos, left: usize) -> bool {
        if p.is_game_over() {
            return p.outcome().winner() == Some(Color::Black);
        }
        if self.choice.contains_key(&p) {
            return true;
        }
        if let Some(&value) = self.known.get(&p) {
            return value;
        }
        if self.failed.get(&p).is_some_and(|d| *d >= left) {
            return false;
        }
        if p.board().occupied().count() <= self.boundary {
            if let Ok(wdl) = self.tb.probe_wdl_after_zeroing(&p) {
                let good = wdl
                    == if p.turn() == Color::Black {
                        Wdl::Win
                    } else {
                        Wdl::Loss
                    };
                self.known.insert(p, good);
                return good;
            }
        }
        if left == 0 {
            return false;
        }
        let mut moves = p.legal_moves();
        // Prefer offers that reduce the material before White gets a choice.
        if p.turn() == Color::Black {
            moves.sort_by_key(|m| {
                let mut next = p.clone();
                next.play_unchecked(*m);
                let replies = next.legal_moves();
                (
                    !replies.iter().any(|r| r.is_capture()),
                    replies.len(),
                    m.role() == Role::Pawn,
                )
            });
            for m in moves {
                let mut next = p.clone();
                next.play_unchecked(m);
                if self.force(next, left - 1) {
                    self.choice.insert(p, m);
                    return true;
                }
            }
        } else if moves.iter().all(|m| {
            let mut next = p.clone();
            next.play_unchecked(*m);
            self.force(next, left - 1)
        }) {
            self.known.insert(p, true);
            return true;
        }
        self.failed.insert(p, left);
        false
    }
    fn visit(
        &mut self,
        seen: &mut HashSet<(Pos, Option<shakmaty::Square>)>,
        p: Pos,
        depth: usize,
    ) -> Result<(), Box<dyn std::error::Error>> {
        if p.is_game_over() || !seen.insert((p.clone(), p.maybe_ep_square())) {
            return Ok(());
        }
        assert!(depth < 500);
        if p.turn() == Color::Black {
            let m = match self.choice.get(&p) {
                Some(&m) => m,
                None => self.tb.best_move(&p)?.unwrap().0,
            };
            println!("{}", UciMove::from_standard(m));
            self.visit(seen, p.play(m)?, depth + 1)?;
        } else {
            let mut moves = p.legal_moves();
            moves.sort_by_key(|m| UciMove::from_standard(*m).to_string());
            for m in moves {
                self.visit(seen, p.clone().play(m)?, depth + 1)?;
            }
        }
        Ok(())
    }
}
fn main() {
    let mut args = env::args().skip(1);
    let p = args
        .next()
        .unwrap()
        .parse::<Fen>()
        .unwrap()
        .into_position::<Pos>(CastlingMode::Standard)
        .unwrap();
    let mut s = Search {
        tb: Tablebase::with_filesystem(std::sync::Arc::new(cache::Cache)),
        boundary: env::var("BOUNDARY").map_or(5, |x| x.parse().unwrap()),
        choice: HashMap::new(),
        known: HashMap::new(),
        failed: HashMap::new(),
    };
    for d in args {
        s.tb.add_directory(d).unwrap();
    }
    let n = env::var("PREFIX").map_or(0, |x| x.parse::<usize>().unwrap());
    if n > 0 && !(1..=n).any(|i| s.force(p.clone(), i)) {
        eprintln!("unknown after {} positions", s.failed.len());
        std::process::exit(2)
    }
    if let Err(e) = s.visit(&mut HashSet::new(), p, 0) {
        eprintln!("{e}");
        std::process::exit(1);
    }
}
