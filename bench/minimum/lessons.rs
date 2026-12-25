// Read the one-leaf subset of the archived trees after replay.sh validates them.
use shakmaty::{Color, Position, san::San, uci::UciMove, variant::Antichess};
fn play(p: &mut Antichess, s: &str, line: &mut String) {
    let m = s.parse::<UciMove>().unwrap().to_move(p).unwrap();
    if p.turn() == Color::White {
        line.push_str(&format!("{}.", p.fullmoves()));
    }
    line.push_str(&format!("{} ", San::from_move(p, m)));
    p.play_unchecked(m);
}
fn main() {
    let dir = std::env::args().nth(1).unwrap();
    let mut first = true;
    println!(
        "key,winner,decisions,unique_forcing_choice,forced_replies,terminal,survivors,opening,continuation"
    );
    for row in std::fs::read_to_string("bench/minimum/input.tsv")
        .unwrap()
        .lines()
    {
        let mut fields = row.split('\t').skip(1);
        let key = fields.next().unwrap();
        let data = std::fs::read_to_string(format!("{dir}/{key}.json")).unwrap();
        if data.matches("\"children\":[]").count() != 1 {
            continue;
        }
        let mut p = Antichess::default();
        let mut opening = String::new();
        for m in key.as_bytes().chunks(4) {
            play(&mut p, std::str::from_utf8(m).unwrap(), &mut opening);
        }
        let fen = shakmaty::fen::Fen::from_position(&p, shakmaty::EnPassantMode::Legal).to_string();
        assert!(
            fields
                .next()
                .unwrap()
                .starts_with(fen.split_whitespace().next().unwrap())
        );
        let winner = p.turn();
        let start = p.clone();
        let mut line = String::new();
        let (mut choices, mut unique, mut replies) = (0, 0, 0);
        for x in data.split("\"move\":\"").skip(1) {
            let moves = p.legal_moves();
            if p.turn() != winner {
                assert_eq!(moves.len(), 1);
                assert!(moves[0].is_capture());
                replies += 1;
            } else if moves.len() > 1 {
                choices += 1;
                let forcing = moves
                    .iter()
                    .filter(|&&m| {
                        let mut q = p.clone();
                        q.play_unchecked(m);
                        let a = q.legal_moves();
                        a.len() == 1 && a[0].is_capture()
                    })
                    .count();
                assert!(forcing >= 1);
                if forcing == 1 {
                    unique += 1;
                }
            }
            play(&mut p, x.split('"').next().unwrap(), &mut line);
        }
        assert_eq!(p.turn(), winner);
        assert!(p.legal_moves().is_empty());
        let n = p.us().count();
        let end = if n == 0 { "empty" } else { "blocked" };
        let mut q = start;
        for word in line.split_whitespace() {
            let m = word
                .split(".")
                .last()
                .unwrap()
                .parse::<San>()
                .unwrap()
                .to_move(&q)
                .unwrap();
            q.play_unchecked(m);
        }
        assert_eq!(p, q);
        let result = if winner == Color::White { "1-0" } else { "0-1" };
        let dots = if winner == Color::Black {
            format!("{}... ", fen.split_whitespace().last().unwrap())
        } else {
            String::new()
        };
        if !first {
            eprintln!();
        }
        first = false;
        eprintln!(
            r#"[Event "Forced captures after {}"]
[Site "?"]
[Date "????.??.??"]
[Round "-"]
[White "White"]
[Black "Black"]
[Result "{result}"]
[Variant "Antichess"]
[SetUp "1"]
[FEN "{fen}"]

{dots}{line}{result}"#,
            opening.trim()
        );
        println!(
            "{key},{winner},{choices},{unique},{replies},{end},{n},{},{}",
            opening.trim(),
            line.trim()
        );
    }
}
