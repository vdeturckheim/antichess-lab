// Replay seven- and eight-piece prefixes. A Black capture from eight
// continues in seven. Public Syzygy supplies six-man capture results.
use super::*;
use std::path::PathBuf;

struct Proof<'a> {
    tb: &'a Tables,
    black_wins: bool,
    lines: std::str::Lines<'a>,
    done: HashMap<(Bitboard, Bitboard, Color), bool>,
    cycles: usize,
}

impl Proof<'_> {
    fn visit(&mut self, p: &Antichess, depth: usize) {
        // White men are all identical and Black has just one piece.
        // A capture reduces the population without changing either type.
        let key = (p.us(), p.them(), p.turn());
        if let Some(&complete) = self.done.get(&key) {
            if !complete {
                // Safety may reuse an active state: the fixed White move
                // already covers its choice and every Black reply is checked.
                // A decisive win may never rely on circular evidence.
                assert!(!self.black_wins, "circular win");
                self.cycles += 1;
            }
            return;
        }
        assert!(depth < 512);
        self.done.insert(key, false);
        if let Some(result) = bounded(self.tb, p, 0) {
            assert_eq!(result, self.black_wins, "invalid capture or terminal leaf");
        } else if (p.turn() == Color::Black) == self.black_wins {
            let m = self
                .lines
                .next()
                .expect("missing choice")
                .parse::<UciMove>()
                .unwrap()
                .to_move(p)
                .unwrap();
            let mut q = p.clone();
            q.play_unchecked(m);
            self.visit(&q, depth + 1);
        } else {
            let mut moves = p.legal_moves();
            moves.sort_by_key(|m| (m.from().unwrap(), m.to()));
            for m in moves {
                let mut q = p.clone();
                q.play_unchecked(m);
                self.visit(&q, depth + 1);
            }
        }
        self.done.insert(key, true);
    }
}

pub fn replay(tb: &Tables, p: &Antichess, data: &str) -> (bool, usize, usize) {
    assert!(matches!(p.board().occupied().count(), 7 | 8));
    let mut lines = data.lines();
    let black_wins = match lines.next() {
        Some("black") => true,
        Some("safe") => false,
        _ => panic!("bad strategy"),
    };
    let mut proof = Proof {
        tb,
        black_wins,
        lines,
        done: HashMap::new(),
        cycles: 0,
    };
    proof.visit(p, 0);
    assert!(proof.lines.next().is_none(), "extra moves");
    (black_wins, proof.done.len(), proof.cycles)
}

#[derive(Default)]
pub struct Evidence {
    pub dir: Option<PathBuf>,
    pub requests: String,
    pub count: usize,
    pub states: usize,
    pub cycles: usize,
}

impl Evidence {
    pub fn try_file(
        &mut self,
        tb: &Tables,
        p: &Antichess,
        material: &str,
        expected: &str,
        name: &str,
    ) -> Option<bool> {
        let pair = format!(
            "{}{}",
            material.chars().next().unwrap(),
            name.chars().last().unwrap().to_ascii_uppercase()
        );
        let file = format!("{material}-{expected}-{name}.uci");
        let fen = Fen::from_position(p, shakmaty::EnPassantMode::Legal);
        self.requests.push_str(&format!("{pair}\t{file}\t{fen}\n"));
        let path = self.dir.as_ref()?.join(file);
        if !path.exists() {
            return None;
        }
        let (black, n, cycles) = replay(tb, p, &fs::read_to_string(&path).unwrap());
        self.count += 1;
        self.states += n;
        self.cycles += cycles;
        Some(black)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    fn forced() -> Antichess {
        "NNNNN3/8/8/8/8/2N5/8/1n6 w - - 0 1"
            .parse::<Fen>()
            .unwrap()
            .into_position(CastlingMode::Standard)
            .unwrap()
    }
    #[test]
    fn forced_white_capture() {
        assert_eq!(replay(&Tables::new(), &forced(), "black\n"), (true, 1, 0));
    }
    #[test]
    #[should_panic(expected = "invalid capture")]
    fn false_safety() {
        replay(&Tables::new(), &forced(), "safe\n");
    }
    #[test]
    #[should_panic(expected = "extra moves")]
    fn unused_move() {
        replay(&Tables::new(), &forced(), "black\na1a2\n");
    }
    #[test]
    #[should_panic(expected = "circular win")]
    fn active_win_rejected() {
        let p = forced();
        let mut proof = Proof {
            tb: &Tables::new(),
            black_wins: true,
            lines: "".lines(),
            done: HashMap::new(),
            cycles: 0,
        };
        proof.done.insert((p.us(), p.them(), p.turn()), false);
        proof.visit(&p, 4);
    }
}
