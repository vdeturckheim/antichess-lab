// Recount from the parent pawn position with independent legal moves and
// Syzygy WDL. Only the comparison stage reads the Atlas output.
#[path = "../../cross-check/cache.rs"]
mod cache;
use shakmaty::{CastlingMode, Color, FromSetup, Position, Role, Setup, Square, variant::Antichess};
use shakmaty_syzygy::{Tablebase, Wdl};
use std::{collections::BTreeMap, env, fs, sync::Arc};
type Tb = Tablebase<Antichess>;
const ORDER: &[u8] = b"NBRQK";
fn role(i: usize) -> Role {
    [
        Role::Knight,
        Role::Bishop,
        Role::Rook,
        Role::Queen,
        Role::King,
    ][i]
}
fn mask(tb: &Tb, p: Antichess) -> usize {
    let mut w = 0;
    let moves = p.legal_moves();
    if moves.len() != 5 || moves[0].is_capture() {
        return 1024;
    }
    if cfg!(feature = "four") {
        let m = moves[0];
        let mut q = p.clone();
        q.play_unchecked(m);
        // White can capture the only Black unit regardless of promoted type.
        if !q
            .board()
            .attacks_to(m.to(), Color::White, q.board().occupied())
            .is_empty()
        {
            return 31;
        }
    }
    for m in moves {
        let pc = m.promotion().unwrap();
        let mut q = p.clone();
        q.play_unchecked(m);
        match tb.probe_wdl_after_zeroing(&q).unwrap() {
            Wdl::Draw => w |= 32 << (0..5).find(|&i| role(i) == pc).unwrap(),
            Wdl::Loss | Wdl::BlessedLoss => w |= 1 << (0..5).find(|&i| role(i) == pc).unwrap(),
            _ => {}
        }
    }
    w
}
fn walk(
    part: usize,
    tb: &Tb,
    setup: &Setup,
    first: u32,
    types: &mut Vec<usize>,
    bins: &mut [[u64; 1024]],
) {
    for s in first..64 {
        let sq = Square::new(s);
        if setup.board.piece_at(sq).is_some() {
            continue;
        }
        for i in 0..5 {
            if first == 0 && part != 5 && part != i {
                continue;
            }
            let mut next = setup.clone();
            next.board.set_piece_at(sq, role(i).of(Color::White));
            types.push(i);
            let p = Antichess::from_setup(next.clone(), CastlingMode::Standard).unwrap();
            let m = mask(tb, p);
            if m < 1024 {
                let mut sorted = types.clone();
                sorted.sort_unstable();
                let idx = sorted.iter().fold(0, |a, &b| a * 6 + b + 1);
                bins[idx][m] += 1;
                if types.len() < if cfg!(feature = "four") { 4 } else { 3 } {
                    walk(part, tb, &next, s + 1, types, bins);
                }
            }
            types.pop();
        }
    }
}
fn main() {
    let mut tb = Tb::with_filesystem(Arc::new(cache::Cache));
    tb.add_directory(env::args().nth(1).unwrap()).unwrap();
    let tb = Arc::new(tb);
    let mut threads = vec![];
    let four = cfg!(feature = "four");
    let workers = if four { 40 } else { 8 };
    let range = env::var("SHARDS").ok().map(|s| {
        assert!(four);
        let (a, b) = s.split_once("-").unwrap();
        let range = a.parse::<usize>().unwrap()..b.parse::<usize>().unwrap();
        assert!(range.start < range.end && range.end <= workers);
        range
    });
    for shard in range.clone().unwrap_or(0..workers) {
        let file = (shard % 8) as u32;
        let part = if four { (shard / 8 + shard % 8) % 5 } else { 5 };
        let tb = tb.clone();
        threads.push(std::thread::spawn(move || {
            let path = format!("build/mask-check/shard{shard}.csv");
            let four = cfg!(feature = "four");
            let mut bins = vec![[0; 1024]; if four { 1296 } else { 216 }];
            if four && std::path::Path::new(&path).is_file() {
                for line in fs::read_to_string(&path).unwrap().lines() {
                    let r: Vec<_> = line.split(',').collect();
                    bins[r[0].parse::<usize>().unwrap()][r[1].parse::<usize>().unwrap()] =
                        r[2].parse().unwrap();
                }
                return bins;
            }
            let mut setup = Setup::empty();
            setup.turn = Color::Black;
            setup
                .board
                .set_piece_at(Square::new(8 + file), Role::Pawn.of(Color::Black));

            walk(part, &tb, &setup, 0, &mut vec![], &mut bins);
            if four {
                let mut rows = String::new();
                for (i, b) in bins.iter().enumerate() {
                    for (m, &x) in b.iter().enumerate() {
                        if x > 0 {
                            rows.push_str(&format!("{i},{m},{x}\n"));
                        }
                    }
                }
                let tmp = format!("{path}.tmp");
                fs::write(&tmp, rows).unwrap();
                fs::rename(tmp, path).unwrap();
                eprintln!("shard {shard} complete");
            }
            bins
        }));
    }
    let mut counts = BTreeMap::new();
    for t in threads {
        for (id, bins) in t.join().unwrap().into_iter().enumerate() {
            for (m, v) in bins.into_iter().enumerate() {
                if v != 0 {
                    *counts.entry((id, m)).or_insert(0u64) += v;
                }
            }
        }
    }
    if range.is_some() {
        return;
    }
    let mut total = 0;
    let mut files = vec!["push.csv"];
    if cfg!(feature = "four") {
        files.push("four.csv");
    }
    for file in files {
        for row in fs::read_to_string(format!("bench/pawn/masks/{file}"))
            .unwrap()
            .lines()
            .skip(1)
        {
            let f: Vec<_> = row.split(',').collect();
            let at = |x| ORDER.iter().position(|&b| b == x).unwrap();
            let i = f[0].bytes().fold(0, |a, b| a * 6 + at(b) + 1);
            let w = f[1]
                .bytes()
                .filter(|&c| c != b'-')
                .fold(0, |a, b| a | (1 << at(b)));
            let w = f[2].bytes().enumerate().fold(w, |a, (j, c)| {
                assert_eq!(c == b'W', w & (1 << j) != 0);
                if c == b'D' { a | (32 << j) } else { a }
            });
            let n = f[3].parse::<u64>().unwrap();
            assert_eq!(counts.remove(&(i, w)), Some(n), "{row}");
            let p = f[4]
                .parse::<shakmaty::fen::Fen>()
                .unwrap()
                .into_position(CastlingMode::Standard)
                .unwrap();
            assert_eq!(mask(&tb, p), w);
            total += n;
        }
    }
    assert!(counts.is_empty());
    println!(
        "{total} diagrams and {} promotion results agreed",
        total * 5
    );
}
