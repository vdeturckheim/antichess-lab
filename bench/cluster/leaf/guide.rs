use shakmaty::{CastlingMode, Color, FromSetup, Role, Setup, Square, variant::Antichess};
use shakmaty_syzygy::{Tablebase, Wdl};
use std::sync::OnceLock;

// Report each missing giveaway table once on request, even if a probe
// recurses into a different material class. Never infer a result from a miss.
fn trace_missing(error: &shakmaty_syzygy::SyzygyError) {
    use shakmaty_syzygy::{Metric, SyzygyError};
    use std::collections::HashSet;
    use std::io::Write;
    use std::sync::Mutex;

    static ENABLED: OnceLock<bool> = OnceLock::new();
    if !*ENABLED.get_or_init(|| std::env::var_os("ANTICHESS_TRACE_MISSING").is_some()) {
        return;
    }
    let SyzygyError::MissingTable { metric, material } = error else {
        return;
    };
    let material = material.to_string();
    let family = if material.contains('P') { "g" } else { "s" };
    let suffix = match metric {
        Metric::Wdl => "tbw",
        Metric::Dtz => "tbz",
    };
    static SEEN: OnceLock<Mutex<HashSet<String>>> = OnceLock::new();
    let name = format!("{material}.{family}{suffix}");
    if let Ok(mut seen) = SEEN.get_or_init(Default::default).lock()
        && seen.insert(name.clone())
    {
        let _ = writeln!(std::io::stderr().lock(), "MISSING\t{name}");
    }
}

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
unsafe fn decode(board: *const u8, turn: i32, ep: i32) -> Option<Antichess> {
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
        let role = Role::from_char(*b" pnbrqk".get((c & 7) as usize)? as char)?;
        s.board.set_piece_at(
            Square::new(i as u32),
            role.of(if c & 8 == 0 {
                Color::White
            } else {
                Color::Black
            }),
        );
    }
    Antichess::from_setup(s, CastlingMode::Standard).ok()
}

// Safety: caller passes the same 64-square representation as probe.
// Zero means there is no usable distance estimate.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn measure(board: *const u8, turn: i32, ep: i32) -> i32 {
    let Some(pos) = (unsafe { decode(board, turn, ep) }) else {
        return 0;
    };
    TB.get()
        .unwrap()
        .probe_dtz(&pos)
        .inspect_err(trace_missing)
        .map_or(0, |v| v.ignore_rounding().0)
}

// Safety: caller passes 64 square bytes valid for the duration of this call.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn probe(board: *const u8, turn: i32, ep: i32) -> i32 {
    let Some(pos) = (unsafe { decode(board, turn, ep) }) else {
        return 0;
    };
    match TB
        .get()
        .unwrap()
        .probe_wdl_after_zeroing(&pos)
        .inspect_err(trace_missing)
    {
        Ok(Wdl::Win) => 1,
        Ok(Wdl::Loss) => -1,
        Ok(_) => 2,
        Err(_) => 0,
    }
}
