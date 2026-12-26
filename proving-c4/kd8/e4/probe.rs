use shakmaty::{CastlingMode, Color, Position, fen::Fen, variant::Antichess};
use shakmaty_syzygy::{Tablebase, Wdl};
fn main() {
    let mut tables = Tablebase::<Antichess>::new();
    tables
        .add_directory(std::env::args_os().nth(1).expect("table directory"))
        .unwrap();
    let data = std::fs::read_to_string("frontier.tsv").unwrap();
    assert!(!data.is_empty());
    for row in data.lines() {
        let (side, fen) = row.split_once('\t').unwrap();
        let color = match side {
            "black" | "blackWin" => Color::Black,
            "white" | "whiteWin" => Color::White,
            _ => panic!("bad color"),
        };
        let pos: Antichess = fen
            .parse::<Fen>()
            .unwrap()
            .into_position(CastlingMode::Standard)
            .unwrap();
        assert_eq!(pos.halfmoves(), 0);
        assert!(!pos.is_game_over());
        let mut value = tables.probe_wdl_after_zeroing(&pos).unwrap();
        if pos.turn() != color {
            value = -value;
        }
        assert!(matches!(value, Wdl::Win | Wdl::Draw), "losing leaf {row}");
        if side.ends_with("Win") {assert_eq!(value,Wdl::Win,"expected a win {row}");}
        println!("{value:?}\t{row}");
    }
}
