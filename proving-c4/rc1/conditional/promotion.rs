use shakmaty::{CastlingMode, Color, Position, fen::Fen, variant::Antichess};
use shakmaty_syzygy::{Tablebase, Wdl};

fn main() {
    let mut tb = Tablebase::<Antichess>::new();
    tb.add_file(std::env::args_os().nth(1).unwrap()).unwrap();
    let starts = std::fs::read_to_string("promotions/starts.tsv").unwrap();
    let mut verified = 0;
    for (i, line) in starts.lines().enumerate() {
        let (key, fen) = line.split_once('\t').unwrap();
        if !key.ends_with("g7g8k") {
            continue;
        }
        let pos: Antichess = fen.parse::<Fen>().unwrap()
            .into_position(CastlingMode::Standard).unwrap();
        assert_eq!(pos.turn(), Color::Black);
        assert_eq!(pos.halfmoves(), 0);
        assert_eq!(tb.probe_wdl_after_zeroing(&pos).unwrap(), Wdl::Win);
        println!("{},black-win,{}", i + 1, fen);
        verified += 1;
    }
    assert_eq!(verified, 6);
}
