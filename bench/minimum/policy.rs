use shakmaty::{Color, EnPassantMode, Move, Position, fen::Fen, variant::Antichess};
pub fn ranks(p: &Antichess, m: &Move) -> [i32; 8] {
    let mut q = p.clone();
    q.play_unchecked(*m);
    let replies = q.legal_moves();
    let n = replies.len() as i32;
    let force = if n == 0 {
        -1
    } else {
        replies[0].is_capture() as i32
    };
    let few = if n == 0 { -100 } else { -n };
    let mut worst = 100;
    if force == 1 {
        for r in replies {
            let mut t = q.clone();
            t.play_unchecked(r);
            let next = t.legal_moves();
            worst = worst.min(if next.is_empty() {
                3
            } else if next[0].is_capture() {
                0
            } else {
                2
            });
        }
    } else {
        worst = force;
    }
    [
        0,
        few,
        force,
        100 * force + few,
        worst,
        100 * worst + few,
        worst.max(force),
        100 * worst.max(force) + few,
    ]
}
fn prove(p: &Antichess, depth: u8, clean: bool, left: &mut u32) -> Option<String> {
    if *left == 0 {
        return None;
    }
    *left -= 1;
    let white = p.turn() == Color::White;
    let moves = p.legal_moves();
    if p.them().is_empty() {
        return None;
    }
    if moves.is_empty() {
        return white.then(|| r#"{"outcome":"win","children":[]}"#.into());
    }
    if depth == 0 {
        return None;
    }
    let mut children = Vec::new();
    let chosen = if white {
        moves
            .iter()
            .max_by_key(|m| {
                (
                    ranks(p, m)[if clean { 5 } else { 1 }],
                    std::cmp::Reverse((m.from(), m.to())),
                )
            })
            .copied()
    } else {
        None
    };
    for m in moves {
        if white && Some(m) != chosen {
            continue;
        }
        let mut q = p.clone();
        q.play_unchecked(m);
        let sub = prove(&q, depth - 1, clean, left)?;
        children.push(format!(
            r#"{{"move":"{}","proof":{sub}}}"#,
            m.to_uci(shakmaty::CastlingMode::Standard)
        ));
    }
    Some(format!(
        r#"{{"outcome":"{}","children":[{}]}}"#,
        if white { "win" } else { "loss" },
        children.join(",")
    ))
}
pub fn trial(p: &Antichess, w: i32, b: i32, id: i32) {
    for clean in [false, true] {
        let proof = prove(p, 12, clean, &mut 4096);
        println!(
            "{w}v{b}\t{id}\t{}\t{}\t{}",
            if clean { "clean_few" } else { "few" },
            Fen::from_position(p, EnPassantMode::Legal),
            proof.as_deref().unwrap_or("-")
        );
    }
}
