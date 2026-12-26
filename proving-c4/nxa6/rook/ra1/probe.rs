use shakmaty::{CastlingMode, Color, Position, fen::Fen, variant::Antichess};
use shakmaty_syzygy::{Tablebase, Wdl};

fn main() {
    let mut tables = Tablebase::<Antichess>::new();
    tables
        .add_directory(std::env::args_os().nth(1).expect("table directory"))
        .unwrap();
    let data = std::fs::read_to_string("frontier.txt").unwrap();
    assert_eq!(data.lines().count(), 2);
    for fen in data.lines() {
        let pos: Antichess = fen
            .parse::<Fen>()
            .unwrap()
            .into_position(CastlingMode::Standard)
            .unwrap();
        assert_eq!(pos.turn(), Color::Black);
        assert_eq!(pos.halfmoves(), 0);
        let wdl = tables.probe_wdl_after_zeroing(&pos).unwrap();
        assert_eq!(wdl, Wdl::Win);
        println!("{wdl:?}  {fen}");
    }
}
