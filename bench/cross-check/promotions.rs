mod cache;
// Independent audit of Black's last-rank move. Only the resulting
// pawnless positions use tablebases. No project search or rank code.
use shakmaty::{
    Bitboard, CastlingMode, Color, Position, Role, fen::Fen, uci::UciMove, variant::Antichess,
};
use shakmaty_syzygy::{Tablebase, Wdl};
use std::{
    collections::{BTreeMap, BTreeSet, HashMap},
    env, fs,
};

mod prefix;
use prefix::Evidence;
const ORDER: &str = "NBRQK";
type Tables = Tablebase<Antichess>;

fn binom(n: u64, k: u64) -> u64 {
    (1..=k).fold(1, |a, i| a * (n + 1 - i) / i)
}
// The pawn occupies a square on rank two. A push needs the front
// and both diagonals empty. A capture needs either diagonal occupied.
fn populations(n: u64) -> [u64; 2] {
    let mut totals = [0; 2];
    for (files, d) in [(2, 1), (6, 2)] {
        totals[0] += files * binom(62 - d, n);
        totals[1] += files * (binom(63, n) - binom(63 - d, n));
    }
    totals
}
fn mask(types: &BTreeSet<char>) -> String {
    if types.is_empty() {
        return "-".into();
    }
    ORDER.chars().filter(|c| types.contains(c)).collect()
}
// Can Black force a win? At seven pieces follow a finite number of quiet
// plies, plus compulsory captures at the horizon. White chooses a
// refutation, Black a winning continuation. No score for an open leaf.
// One cache per promotion. No piece identities change before the probe
// boundary, so the two occupancies and side fully specify the board.
type Key = (Bitboard, Bitboard, Color, u8);
struct Search<'a> {
    tb: &'a Tables,
    cache: HashMap<Key, Option<bool>>,
}
impl Search<'_> {
    fn bounded(&mut self, p: &Antichess, left: u8) -> Option<bool> {
        let key = (p.us(), p.them(), p.turn(), left);
        if let Some(&value) = self.cache.get(&key) {
            return value;
        }
        if self.cache.len() >= 250_000 {
            return None;
        }
        let answer = self.solve(p, left);
        self.cache.insert(key, answer);
        answer
    }
    fn solve(&mut self, p: &Antichess, left: u8) -> Option<bool> {
        let moves = p.legal_moves();
        let black = p.turn() == Color::Black;
        let Some(first) = moves.first() else {
            return Some(black);
        };
        if first.is_capture() {
            if black && p.board().occupied().count() == 8 {
                return None;
            }
            if !black {
                return Some(true);
            } // White takes the only Black man.
            return Some(moves.into_iter().any(|m| {
                let mut q = p.clone();
                q.play_unchecked(m);
                matches!(
                    self.tb.probe_wdl_after_zeroing(&q).unwrap(),
                    Wdl::Loss | Wdl::BlessedLoss
                )
            }));
        }
        if left == 0 {
            return None;
        }
        let mut result = Some(!black);
        for m in moves {
            let mut q = p.clone();
            q.play_unchecked(m);
            match self.bounded(&q, left - 1) {
                Some(v) if v == black => return Some(v),
                None => result = None,
                _ => {}
            }
        }
        result
    }
}
fn bounded(tb: &Tables, p: &Antichess, left: u8) -> Option<bool> {
    Search {
        tb,
        cache: HashMap::new(),
    }
    .bounded(p, left)
}
fn independent(tb: &Tables, p: &Antichess) -> Option<bool> {
    [3, 5, 7, 9, 11].into_iter().find_map(|d| bounded(tb, p, d))
}
fn inspect(
    evidence: &mut Evidence,
    tables: &Tables,
    material: &str,
    capture: bool,
    fen: &str,
    expected: &str,
) -> (String, String, usize, usize) {
    assert_eq!(
        mask(&expected.chars().filter(|c| *c != '-').collect()),
        expected
    );
    let pieces = material.strip_suffix("vP").unwrap();
    let role = pieces.chars().next().unwrap();
    assert!(
        (1..=7).contains(&pieces.len())
            && ORDER.contains(role)
            && pieces.chars().all(|c| c == role)
    );
    let p: Antichess = fen
        .parse::<Fen>()
        .unwrap()
        .into_position(CastlingMode::Standard)
        .unwrap();
    assert!(fen.ends_with(" b - - 0 1"));
    assert_eq!(p.turn(), Color::Black);
    assert_eq!(p.us().count(), 1);
    assert_eq!(p.board().by_role(Role::Pawn), p.us());
    assert_eq!(p.them().count(), pieces.len());
    assert_eq!(p.board().by_role(Role::from_char(role).unwrap()), p.them());
    let moves = p.legal_moves();
    assert!(moves.len() == 5 || (capture && moves.len() == 10));
    let mut wins = BTreeSet::new();
    let mut unresolved = BTreeSet::new();
    let mut log = Vec::new();
    let (mut probed, mut direct) = (0, 0);
    for mv in moves {
        assert_eq!(mv.is_capture(), capture);
        let kind = mv.promotion().unwrap().char().to_ascii_uppercase();
        let mut q = p.clone();
        q.play_unchecked(mv);
        assert!(q.board().by_role(Role::Pawn).is_empty());
        let (score, label) = if q.us().is_empty() {
            direct += 1;
            (Some(false), "WhiteEmpty".into())
        } else if q.board().occupied().count() <= 6 {
            probed += 1;
            let w = tables.probe_wdl_after_zeroing(&q).unwrap();
            (
                Some(matches!(w, Wdl::Loss | Wdl::BlessedLoss)),
                format!("{w:?}"),
            )
        } else if q.board().occupied().count() == 8 {
            // A quiet eight-piece promotion cannot be probed from this
            // cache. Verify longer lines through supplied prefix files.
            let replies = q.legal_moves();
            if replies.is_empty() {
                direct += 1;
                (Some(false), "WhiteBlocked".into())
            } else if replies[0].is_capture() {
                // Captures are compulsory and Black has just one piece.
                assert!(replies.iter().all(|m| m.is_capture()));
                direct += 1;
                (Some(true), "BlackEmptyNext".into())
            } else {
                match evidence.try_file(
                    tables,
                    &q,
                    material,
                    expected,
                    &UciMove::from_move(mv, CastlingMode::Standard).to_string(),
                ) {
                    Some(true) => (Some(true), "PrefixBlackWins".into()),
                    Some(false) => (Some(false), "PrefixBlackCannotWin".into()),
                    None => (None, "Unknown".into()),
                }
            }
        } else {
            match independent(tables, &q) {
                Some(true) => (Some(true), "BlackWins".into()),
                Some(false) => (Some(false), "BlackCannotWin".into()),
                None => match evidence.try_file(
                    tables,
                    &q,
                    material,
                    expected,
                    &UciMove::from_move(mv, CastlingMode::Standard).to_string(),
                ) {
                    Some(true) => (Some(true), "PrefixBlackWins".into()),
                    Some(false) => (Some(false), "PrefixBlackCannotWin".into()),
                    None => (None, "Unknown".into()),
                },
            }
        };
        match score {
            Some(true) => {
                wins.insert(kind);
            }
            None => {
                unresolved.insert(kind);
            }
            _ => {}
        }
        log.push(format!(
            "{}={label}",
            UciMove::from_move(mv, CastlingMode::Standard)
        ));
    }
    log.sort();
    unresolved.retain(|c| !wins.contains(c));
    let result = mask(&wins);
    if unresolved.is_empty() {
        assert_eq!(expected, result, "{fen}");
    } else {
        let given: BTreeSet<_> = expected.chars().filter(|c| *c != '-').collect();
        assert_eq!(mask(&given), expected);
        assert!(
            wins.is_subset(&given) && given.difference(&wins).all(|c| unresolved.contains(c)),
            "{fen}"
        );
    }
    (mask(&unresolved), log.join(" "), probed, direct)
}
// Beasley, Diagrammes 119 (1996), diagrams 1-4. Swap colors and
// reflect ranks to put the Black pawn on its penultimate rank.
fn historical_examples(tb: &Tables) {
    for (name, board, unique) in [
        ("RvP", "8/8/8/8/8/2R5/p7/8", "B"),
        ("KvP", "8/8/8/8/8/2K5/p7/8", "R"),
        ("NvP", "8/8/8/8/2N5/8/4p3/8", "N"),
        ("NvP", "3N4/8/8/8/8/8/4p3/8", "K"),
    ] {
        let fen = format!("{board} b - - 0 1");
        let (_, outcomes, probes, _) =
            inspect(&mut Evidence::default(), tb, name, false, &fen, unique);
        assert_eq!(probes, 5);
        assert_eq!(outcomes.matches("=Win").count(), 4);
        assert_eq!(outcomes.matches("=Loss").count(), 1);
    }
}
fn main() {
    let args: Vec<_> = env::args().collect();
    assert!(
        (4..=6).contains(&args.len()),
        "usage: check-promotions TABLE_DIR SIX_DIR promotions.csv [PROOFS [requests.tsv]]"
    );
    let mut evidence = Evidence {
        dir: args.get(4).map(Into::into),
        ..Default::default()
    };

    let mut tb = Tables::with_filesystem(std::sync::Arc::new(cache::Cache));
    assert_eq!(tb.add_directory(&args[1]).unwrap(), 1260);
    assert_eq!(tb.add_directory(&args[2]).unwrap(), 25);
    historical_examples(&tb);
    let input = fs::read_to_string(&args[3]).unwrap();
    let mut lines = input.lines();
    assert_eq!(
        lines.next(),
        Some("material,move,winning_types,positions,fen")
    );
    let mut groups = BTreeSet::new();
    let mut counts = BTreeMap::<&str, [u64; 2]>::new();
    let (mut complete, mut probes, mut direct, mut covered) = (0, 0, 0, 0);
    println!("material,move,winning_types,unresolved_types,probes,direct,children");
    for line in lines {
        let fields: Vec<_> = line.split(',').collect();
        let &[name, action, expected, count, fen] = fields.as_slice() else {
            panic!("{line}")
        };
        let capture = match action {
            "push" => false,
            "capture" => true,
            _ => panic!("{line}"),
        };
        let n = count.parse::<u64>().unwrap();
        assert!(n > 0 && n % 2 == 0 && groups.insert((name, action, expected)));
        counts.entry(name).or_default()[usize::from(capture)] += n;
        let (unknown, log, hits, simple) =
            inspect(&mut evidence, &tb, name, capture, fen, expected);
        complete += usize::from(unknown == "-");
        probes += hits;
        direct += simple;
        covered += usize::from(hits > 0);
        println!("{name},{action},{expected},{unknown},{hits},{simple},{log}");
    }
    if let Some(path) = args.get(5) {
        fs::write(path, &evidence.requests).unwrap();
    }
    eprintln!(
        "prefixes={} states={} active_returns={}",
        evidence.count, evidence.states, evidence.cycles
    );
    assert!(!counts.is_empty());

    for (&name, &tally) in &counts {
        assert_eq!(tally, populations((name.len() - 2) as u64), "{name}");
    }
    eprintln!(
        "{} materials, {complete}/{} masks verified ({covered} via Syzygy), {probes} probed moves, {direct} direct",
        counts.len(),
        groups.len()
    );
}
#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn one_white() {
        assert_eq!(populations(1), [482, 14]);
    }
    #[test]
    fn last_man() {
        assert_eq!(
            inspect(
                &mut Evidence::default(),
                &Tables::new(),
                "NvP",
                true,
                "8/8/8/8/8/8/1p6/N7 b - - 0 1",
                "-"
            )
            .3,
            5
        );
    }
    #[test]
    fn both_captures() {
        // After either capture a White rook on rank one must capture.
        let (unknown, _, probed, direct) = inspect(
            &mut Evidence::default(),
            &Tables::new(),
            "RRRRRRvP",
            true,
            "8/8/8/8/8/8/1p6/R1RRRRR1 b - - 0 1",
            "NBRQK",
        );
        assert_eq!(unknown, "-");
        assert_eq!(probed + direct, 10);
    }
    #[test]
    fn immediate_eight() {
        let (unknown, _, _, direct) = inspect(
            &mut Evidence::default(),
            &Tables::new(),
            "NNNNNNNvP",
            false,
            "NNNNNN2/8/8/8/8/2N5/1p6/8 b - - 0 1",
            "NBRQK",
        );
        assert_eq!(unknown, "-");
        assert_eq!(direct, 5);
    }
    #[test]
    fn large_unresolved() {
        let p: Antichess = "NNNNNN2/8/8/8/8/8/8/1n6 w - - 0 1"
            .parse::<Fen>()
            .unwrap()
            .into_position(CastlingMode::Standard)
            .unwrap();
        assert_eq!(bounded(&Tables::new(), &p, 0), None);
    }
    #[test]
    fn forced_reply() {
        let p: Antichess = "NNNNN3/8/8/8/8/2N5/8/1n6 w - - 0 1"
            .parse::<Fen>()
            .unwrap()
            .into_position(CastlingMode::Standard)
            .unwrap();
        assert_eq!(bounded(&Tables::new(), &p, 0), Some(true));
    }
}
