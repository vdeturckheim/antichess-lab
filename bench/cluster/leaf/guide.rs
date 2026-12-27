use shakmaty::{CastlingMode, Color, FromSetup, Role, Setup, Square, variant::Antichess};
use shakmaty_syzygy::{Tablebase, Wdl};
use std::sync::OnceLock;
static TB: OnceLock<Tablebase<Antichess>> = OnceLock::new();

#[unsafe(no_mangle)]
pub extern "C" fn load_tables() -> usize {
    let mut count = 0;
    let mut tables = Tablebase::<Antichess>::new();
    for d in std::env::split_paths(&std::env::var_os("WDL").unwrap()) {
        count += tables.add_directory(d).unwrap();
    }
    assert!(TB.set(tables).is_ok());
    count
}

// Safety: caller passes 64 square bytes valid for the duration of this call.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn probe(board: *const u8, turn: i32, ep: i32) -> i32 {
    let mut s = Setup::empty();
    s.turn = if turn == 0 {
        Color::White
    } else {
        Color::Black
    };
    if ep >= 0 {
        s.ep_square = Some(Square::new(ep as u32));
    }
    for (i, &c) in unsafe { std::slice::from_raw_parts(board, 64) }
        .iter()
        .enumerate()
    {
        if c == 0 {
            continue;
        }
        let Some(role) = Role::from_char(" pnbrqk".as_bytes()[(c & 7) as usize] as char) else {
            return 0;
        };
        s.board.set_piece_at(
            Square::new(i as u32),
            role.of(if c & 8 == 0 {
                Color::White
            } else {
                Color::Black
            }),
        );
    }
    let Ok(pos) = Antichess::from_setup(s, CastlingMode::Standard) else {
        return 0;
    };
    match TB.get().unwrap().probe_wdl_after_zeroing(&pos) {
        Ok(Wdl::Win) => 1,
        Ok(Wdl::Loss) => -1,
        Ok(_) => 2,
        Err(_) => 0,
    }
}
