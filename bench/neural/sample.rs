// Deterministic, outcome-blind placement sampler for the antichess pilot.
// Every material class belongs to exactly one split; no position-level splitting.
use shakmaty::{CastlingMode, Position, fen::Fen, variant::Antichess};
use shakmaty_syzygy::{Tablebase, Wdl};
use std::{
    collections::HashSet,
    env, fs,
    io::{self, Write},
};
struct Rng(u64);
impl Rng {
    fn next(&mut self) -> usize {
        self.0 ^= self.0 << 13;
        self.0 ^= self.0 >> 7;
        self.0 ^= self.0 << 17;
        self.0 as usize
    }
}
fn position(r: &mut Rng, mat: &str) -> String {
    let mut board = [0u8; 64];
    let mut other = false;
    for pc in mat.bytes() {
        if pc == b'v' {
            other = true;
            continue;
        }
        loop {
            let i = r.next() % 64;
            if board[i] == 0 && (pc != b'P' || (8..56).contains(&i)) {
                board[i] = if other { pc.to_ascii_lowercase() } else { pc };
                break;
            }
        }
    }
    let mut fen = String::new();
    for (y, row) in board.chunks(8).enumerate() {
        if y > 0 {
            fen.push('/');
        }
        let mut empty = 0;
        for &piece in row {
            if piece == 0 {
                empty += 1;
            } else {
                if empty > 0 {
                    fen.push((b'0' + empty) as char);
                    empty = 0;
                }
                fen.push(piece as char);
            }
        }
        if empty > 0 {
            fen.push((b'0' + empty) as char);
        }
    }
    fen.push_str(if r.next() % 2 == 0 {
        " w - - 0 1"
    } else {
        " b - - 0 1"
    });
    fen
}
fn main() {
    let mut tb = Tablebase::<Antichess>::new();
    tb.add_directory(env::args().nth(1).expect("table directory"))
        .unwrap();
    let mut out = io::BufWriter::new(io::stdout().lock());
    let mut counts = [0; 7];
    let mut stats = [[0usize; 5]; 5];
    let mut r = Rng(20261225);
    let six = env::args().nth(2).as_deref() == Some("--six");
    let manifest = if six { "six.sha256" } else { "SHA256SUMS" };
    for line in fs::read_to_string(manifest).unwrap().lines() {
        let mat = line
            .split_whitespace()
            .nth(1)
            .unwrap()
            .split('.')
            .next()
            .unwrap();
        let n = mat.len() - 1;
        if n < 3 || (six && n != 6) {
            continue;
        }
        let split = if n == 6 {
            4
        } else if n == 5 {
            3
        } else if counts[n] % 7 == 0 {
            n - 2
        } else {
            0
        };
        counts[n] += 1;
        let amount = if n == 3 {
            768
        } else if n == 6 {
            1024
        } else {
            512
        };
        let mut seen = HashSet::new();
        let mut accepted = 0;
        while accepted < amount {
            let fen = position(&mut r, mat);
            if !seen.insert(fen.clone()) {
                continue;
            }
            let p: Antichess = fen
                .parse::<Fen>()
                .unwrap()
                .into_position(CastlingMode::Standard)
                .unwrap();
            if p.is_game_over() {
                continue;
            }
            let value = tb
                .probe_wdl_after_zeroing(&p)
                .unwrap_or_else(|e| panic!("{mat} {fen}: {e:?}"));
            let (label, idx) = match value {
                Wdl::Win => (0, 0),
                Wdl::CursedWin => (1, 1),
                Wdl::Draw => (1, 2),
                Wdl::BlessedLoss => (1, 3),
                Wdl::Loss => (2, 4),
            };
            stats[split][idx] += 1;
            writeln!(out, "{split}\t{label}\t{mat}\t{fen}").unwrap();
            accepted += 1;
        }
    }
    eprintln!("classes by pieces {counts:?}");
    eprintln!("W CW D BL L per split {stats:?}");
}
