use shakmaty::{
    Bitboard, CastlingMode, Color, FromSetup, Position, Role, Setup, Square, variant::Antichess,
};
fn role(c: char) -> Role {
    Role::from_char(c).unwrap()
}
fn main() {
    if std::env::args().nth(1).as_deref() == Some("center") {
        return center();
    }
    let mut cases = 0;
    let mut checks = 0;
    let mut seen = std::collections::HashSet::new();
    for line in std::fs::read_to_string("bench/lastman/limits.csv")
        .unwrap()
        .lines()
        .skip(1)
    {
        let v: Vec<_> = line.split(',').collect();
        let w = role(v[0].chars().next().unwrap());
        let start = Square::new(v[1].parse().unwrap());
        let roles: Vec<_> = v[2].chars().map(role).collect();
        assert!(seen.insert((w, start, v[2].to_owned())));
        let mut setup = Setup::empty();
        setup.board.set_piece_at(start, w.of(Color::White));
        let dest = setup.board.attacks_from(start);
        let mut occ = !(dest | Bitboard::from_square(start));
        // Delete one site at a time. Every surviving assignment must fit
        // inside the remaining set even with all remaining blockers present.
        loop {
            let mut removed = false;
            for sq in occ {
                let mut possible = false;
                for &r in &roles {
                    if r == Role::Pawn && (u32::from(sq) < 8 || u32::from(sq) >= 56) {
                        continue;
                    }
                    if (shakmaty::attacks::attacks(sq, r.of(Color::Black), occ) & dest).is_empty() {
                        possible = true;
                        break;
                    }
                }
                if !possible {
                    occ.discard(sq);
                    removed = true;
                }
            }
            if !removed {
                break;
            }
        }
        assert_eq!(occ.count(), v[3].parse::<usize>().unwrap());
        assert_eq!(v[5].len(), 64);
        for (s, c) in v[5].chars().enumerate() {
            let sq = Square::new(s as u32);
            assert_eq!(occ.contains(sq), c != '.');
            if c != '.' {
                assert!(roles.contains(&role(c)));
                setup.board.set_piece_at(sq, role(c).of(Color::Black));
            }
        }
        if occ.any() {
            let p = Antichess::from_setup(setup, CastlingMode::Standard)
                .or_else(|e| e.ignore_too_much_material())
                .unwrap();
            let moves = p.legal_moves();
            assert_eq!(moves.len(), dest.count());
            for m in moves {
                assert!(!m.is_capture());
                let mut q = p.clone();
                q.play_unchecked(m);
                assert!(!q.legal_moves().iter().any(|r| r.is_capture()));
                checks += 1;
            }
        }
        cases += 1;
    }
    assert_eq!(cases, 5 * 64 * 63);
    println!("{cases} cases, {checks} legal offers checked");
}

fn visit(sites: &[(Square, String)], board: &mut [u8; 64], start: Square, out: &mut Vec<String>) {
    if let Some(((sq, roles), tail)) = sites.split_first() {
        let i = u32::from(*sq) as usize;
        for c in std::iter::once(b'.').chain(roles.bytes()) {
            board[i] = c;
            visit(tail, board, start, out);
        }
        board[i] = b'.';
        return;
    }
    let mut setup = Setup::empty();
    setup
        .board
        .set_piece_at(start, Role::Queen.of(Color::White));
    for (i, &c) in board.iter().enumerate() {
        if c != b'.' {
            setup
                .board
                .set_piece_at(Square::new(i as u32), role(c as char).of(Color::Black));
        }
    }
    if setup.board.black().is_empty() {
        return;
    }
    let p = Antichess::from_setup(setup, CastlingMode::Standard)
        .or_else(|e| e.ignore_too_much_material())
        .unwrap();
    for m in p.legal_moves() {
        assert!(!m.is_capture());
        let mut q = p.clone();
        q.play_unchecked(m);
        if q.legal_moves().iter().any(|r| r.is_capture()) {
            return;
        }
    }
    out.push(String::from_utf8(board.to_vec()).unwrap());
}
fn center() {
    let mut audit = String::new();
    for i in [27, 28, 35, 36] {
        let start = Square::new(i);
        let mut setup = Setup::empty();
        setup
            .board
            .set_piece_at(start, Role::Queen.of(Color::White));
        let dest = setup.board.attacks_from(start);
        let mut occ = !(dest | Bitboard::from_square(start));
        let mut sites;
        loop {
            sites = Vec::new();
            for sq in occ {
                let roles = "PNBRQK"
                    .chars()
                    .filter(|&c| {
                        (c != 'P' || (8..56).contains(&u32::from(sq)))
                            && (shakmaty::attacks::attacks(sq, role(c).of(Color::Black), occ)
                                & dest)
                                .is_empty()
                    })
                    .collect::<String>();
                if !roles.is_empty() {
                    sites.push((sq, roles))
                }
            }
            if sites.len() == occ.count() {
                break;
            }
            occ = sites.iter().map(|x| x.0).collect();
        }
        for (sq, types) in &sites {
            audit.push_str(&format!("{i},{},{types}\n", u32::from(*sq)));
        }
        let mut out = Vec::new();
        visit(&sites, &mut [b'.'; 64], start, &mut out);
        out.sort();
        for row in out {
            println!("{i},{row}");
        }
    }
    assert_eq!(
        audit,
        std::fs::read_to_string("bench/lastman/sites.csv").unwrap()
    );
}
