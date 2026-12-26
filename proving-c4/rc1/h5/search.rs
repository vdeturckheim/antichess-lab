use shakmaty::{CastlingMode, Color, Position, fen::Fen, variant::Antichess};
use shakmaty_syzygy::{Tablebase, Wdl};
use std::collections::HashMap;
use std::env;
struct Search {
    target: Color,
    t: Tablebase<Antichess>,
    seen: HashMap<Antichess, (usize, bool, String)>,
    probes: u64,
    missing: u64,
}
impl Search {
    fn dfs(&mut self, p: &Antichess, d: usize) -> bool {
        if let Some((depth, ok, _)) = self.seen.get(p) {
            if *ok || *depth >= d {
                return *ok;
            }
        }
        let our_turn = p.turn() == self.target;
        if p.board().occupied().count() <= 6 {
            self.probes += 1;
            let good = match self.t.probe_wdl_after_zeroing(p) {
                Ok(w) => {
                    if our_turn {
                        matches!(w, Wdl::Win | Wdl::Draw)
                    } else {
                        matches!(w, Wdl::Loss | Wdl::Draw)
                    }
                }
                Err(_) => {
                    self.missing += 1;
                    false
                }
            };
            self.seen.insert(p.clone(), (100, good, String::from("TB")));
            return good;
        }
        if d == 0 || self.seen.len() > 2000000 {
            return false;
        }
        let moves = p.legal_moves();
        if moves.is_empty() {
            return our_turn;
        }
        let mut found = !our_turn;
        let mut mv = String::new();
        for m in moves {
            let mut q = p.clone();
            q.play_unchecked(m);
            if self.dfs(&q, d - 1) == our_turn {
                found = our_turn;
                mv = m.to_uci(CastlingMode::Standard).to_string();
                break;
            }
        }
        // A recursive visit can finish the same position first. Keep its
        // witness so that every edge points to an earlier solved state.
        if let Some((_, true, _)) = self.seen.get(p) {
            return true;
        }
        self.seen.insert(p.clone(), (d, found, mv));
        found
    }
    // Only emit choices. The verifier regenerates the opponent's moves.
    fn emit(&self, p: &Antichess) {
        let mut moves = p.legal_moves();
        if moves.is_empty() || p.board().occupied().count() == 6 {
            return;
        }
        if p.turn() == self.target {
            let choice = &self.seen[p].2;
            println!("{choice}");
            moves.retain(|m| &m.to_uci(CastlingMode::Standard).to_string() == choice);
            assert_eq!(moves.len(), 1);
        } else {
            moves.sort_by_key(|m| m.to_uci(CastlingMode::Standard).to_string());
        }
        for m in moves {
            let mut q = p.clone();
            q.play_unchecked(m);
            self.emit(&q)
        }
    }
}
fn main() {
    let mut t = Tablebase::<Antichess>::new();
    t.add_directory(env::args().nth(1).unwrap()).unwrap();
    let fen = env::args().nth(2).unwrap();
    let p: Antichess = fen
        .parse::<Fen>()
        .unwrap()
        .into_position(CastlingMode::Standard)
        .unwrap();
    assert!(p.board().occupied().count() > 6 && p.halfmoves() < 50);
    let mut s = Search {
        target: match env::args().nth(3).as_deref() {
            Some("--black") => Color::Black,
            None => Color::White,
            _ => panic!("expected --black"),
        },
        t,
        seen: HashMap::new(),
        probes: 0,
        missing: 0,
    };
    for d in 1..=24 {
        let ok = s.dfs(&p, d);
        eprintln!(
            "depth={d} found={ok} states={} probes={} missing={}",
            s.seen.len(),
            s.probes,
            s.missing
        );
        if ok {
            s.emit(&p);
            return;
        }
        if s.seen.len() > 2000000 {
            break;
        }
    }
    eprintln!("unknown");
    std::process::exit(2)
}
