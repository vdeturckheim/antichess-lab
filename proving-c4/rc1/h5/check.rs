use shakmaty::{CastlingMode, Color, Position, fen::Fen, variant::Antichess};
use shakmaty_syzygy::{Tablebase, Wdl};
use std::{collections::HashSet, env, fs};

struct Replay<'a> {
    target: Color,
    tb: &'a Tablebase<Antichess>,
    choices: std::str::SplitWhitespace<'a>,
    path: HashSet<Antichess>,
    leaves: HashSet<Antichess>,
    draws: usize,
    wins: usize,
}

impl Replay<'_> {
    fn visit(&mut self, p: Antichess) {
        assert!(self.path.len() < 80 && p.halfmoves() < 100 && self.path.insert(p.clone()));
        let mut moves = p.legal_moves();
        if moves.is_empty() {
            assert_eq!(p.turn(), self.target);
            self.wins += 1;
        } else if p.board().occupied().count() == 6 {
            assert_eq!(p.halfmoves(), 0);
            let w = self.tb.probe_wdl_after_zeroing(&p).unwrap();
            let outcome = if p.turn() == self.target { w } else { -w };
            match outcome {
                Wdl::Win => self.wins += 1,
                Wdl::Draw => self.draws += 1,
                _ => panic!("unsupported outcome {outcome:?}"),
            }
            self.leaves.insert(p.clone());
        } else {
            assert!(p.board().occupied().count() > 6);
            if p.turn() == self.target {
                let u = self.choices.next().expect("missing strategy move");
                moves.retain(|m| m.to_uci(CastlingMode::Standard).to_string() == u);
                assert_eq!(moves.len(), 1);
            } else {
                moves.sort_by_key(|m| m.to_uci(CastlingMode::Standard).to_string());
            }
            for m in moves {
                self.visit(p.clone().play(m).unwrap());
            }
        }
        assert!(self.path.remove(&p));
    }
}

fn main() {
    let mut tb = Tablebase::<Antichess>::new();
    let flag = env::args().nth(1);
    let full = matches!(flag.as_deref(), Some("--from-nxc1" | "--black-from-nxc1"));
    let target = if flag.as_deref() == Some("--black-from-nxc1") {
        Color::Black
    } else {
        Color::White
    };
    let prefix = if full {
        ""
    } else {
        "c8d7 c1e2 a8c8 e2g1 d7a4 h2h4 c8f8 h4h5"
    };
    for dir in env::args().skip(if full { 2 } else { 1 }) {
        tb.add_directory(dir).unwrap();
    }
    let start: Antichess = "r1b5/8/np2p3/8/4P3/8/6PP/2N5 b - - 0 20"
        .parse::<Fen>()
        .unwrap()
        .into_position(CastlingMode::Standard)
        .unwrap();
    let mut all = HashSet::new();
    for row in fs::read_to_string("table.list").unwrap().lines() {
        let (file, line) = row.split_once(' ').unwrap();
        let mut p = start.clone();
        for u in prefix.split_whitespace().chain(line.split_whitespace()) {
            let m = p
                .legal_moves()
                .into_iter()
                .find(|m| m.to_uci(CastlingMode::Standard).to_string() == u)
                .unwrap();
            p = p.play(m).unwrap();
        }
        let stream = fs::read_to_string(file).unwrap();
        let mut r = Replay {
            target,
            tb: &tb,
            choices: stream.split_whitespace(),
            path: HashSet::new(),
            leaves: HashSet::new(),
            draws: 0,
            wins: 0,
        };
        r.visit(p);
        assert!(r.choices.next().is_none());
        println!("{line},{},{},{}", r.wins, r.draws, r.leaves.len());
        all.extend(r.leaves);
    }
    eprintln!("distinct table positions {}", all.len());
}
