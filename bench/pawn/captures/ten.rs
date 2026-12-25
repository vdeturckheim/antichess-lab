// No tablebase calls. Prove bounded Black wins against every White reply.
use shakmaty::{
    CastlingMode, Color, EnPassantMode, Position, fen::Fen, uci::UciMove, variant::Antichess,
};

fn prove(p: &Antichess, depth: usize, path: &mut Vec<Antichess>) -> Option<String> {
    let black = p.turn() == Color::Black;
    let moves = p.legal_moves();
    if moves.is_empty() {
        return black.then(|| r#"{"outcome":"win","children":[]}"#.to_owned());
    }
    if depth == 0 || path.contains(p) {
        return None;
    }
    let mut edges = Vec::new();
    path.push(p.clone());
    for m in moves {
        let mut q = p.clone();
        q.play_unchecked(m);
        if let Some(tree) = prove(&q, depth - 1, path) {
            let uci = UciMove::from_move(m, CastlingMode::Standard);
            edges.push(format!(r#"{{"move":"{uci}","proof":{tree}}}"#));
            if black {
                break;
            }
        } else if !black {
            edges.clear();
            break;
        }
    }
    path.pop();
    let result = if black { "win" } else { "loss" };
    (!edges.is_empty()).then(|| {
        format!(
            r#"{{"outcome":"{result}","children":[{}]}}"#,
            edges.join(",")
        )
    })
}
fn main() {
    let p: Antichess = "8/8/8/8/8/N7/1p6/QNQN4 b - - 0 1"
        .parse::<Fen>()
        .unwrap()
        .into_position(CastlingMode::Standard)
        .unwrap();
    let moves = p.legal_moves();
    assert_eq!(moves.len(), 10);
    let mut rows = Vec::new();
    for m in moves {
        assert!(m.is_capture() && m.promotion().is_some());
        let mut q = p.clone();
        q.play_unchecked(m);
        assert!(q.legal_moves().iter().all(|m| !m.is_capture()));
        let (plies, tree) = (0..=5)
            .find_map(|d| prove(&q, d, &mut vec![]).map(|t| (d, t)))
            .unwrap();
        let uci = UciMove::from_move(m, CastlingMode::Standard);
        let fen = Fen::from_position(&q, EnPassantMode::Legal);
        rows.push(format!("{uci}\t{plies}\t{fen}\t{tree}"));
    }
    rows.sort();
    for row in rows {
        println!("{row}");
    }
}
