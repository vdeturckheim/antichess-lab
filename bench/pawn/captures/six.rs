#[allow(dead_code)]
mod forward {
    include!("capture.rs");
    pub fn ordered(args: &[String]) {
        let mut tb = Tb::with_filesystem(Arc::new(cache::Cache));
        for (path, n) in args[1..4].iter().zip([1260, 25, 130]) {
            assert_eq!(tb.add_directory(path).unwrap(), n);
        }
        let mut count = 0;
        for line in std::fs::read_to_string(&args[4]).unwrap().lines().skip(1) {
            let fields: Vec<_> = line.split(',').collect();
            let p: Antichess = fields[4]
                .parse::<Fen>()
                .unwrap()
                .into_position(CastlingMode::Standard)
                .unwrap();
            assert_eq!(p.turn(), Color::Black);
            assert_eq!(p.us().count(), 1);
            assert_eq!(p.board().by_role(Role::Pawn), p.us());
            assert_eq!(p.them().count(), fields[3].parse::<usize>().unwrap());
            assert_eq!(p.legal_moves().len(), 10);
            let [l, r] = masks(&tb, &p);
            assert_eq!(name(l), fields[1]);
            assert_eq!(name(r), fields[2]);
            assert_eq!(l + 32 * r, count);
            assert_eq!(count, fields[0].parse::<usize>().unwrap());
            count += 1;
        }
        assert_eq!(count, 1024);
        eprintln!("verified all 1024 ordered pairs and 10240 promotion choices");
    }

    pub fn run() {
        let args: Vec<_> = env::args().collect();
        assert_eq!(args.len(), 3, "usage: six-alike TABLE_DIR SIX_DIR");
        let mut tb = Tb::with_filesystem(Arc::new(cache::Cache));
        assert_eq!(tb.add_directory(&args[1]).unwrap(), 1260);
        assert_eq!(tb.add_directory(&args[2]).unwrap(), 25);
        println!("white,mask_a,mask_b,positions,left_wins,right_wins,fen");
        for role in PIECES {
            let mut bins = vec![Bin::default(); 1024];
            for f in 1..=3 {
                let mut p = Setup::empty();
                p.turn = Color::Black;
                p.board
                    .set_piece_at(Square::new(f + 8), Role::Pawn.of(Color::Black));
                for target in [f - 1, f + 1] {
                    p.board
                        .set_piece_at(Square::new(target), role.of(Color::White));
                }
                place(&tb, &mut p, role, 4, 0, &mut bins);
            }
            let mut sum = 0;
            for (key, cell) in bins.into_iter().enumerate() {
                if cell.count == 0 {
                    continue;
                }
                sum += cell.count;
                println!(
                    "{},{},{},{},{},{},{}",
                    role.char().to_ascii_uppercase().to_string().repeat(6),
                    name(key / 32),
                    name(key % 32),
                    cell.count,
                    name(cell.sides[0]),
                    name(cell.sides[1]),
                    cell.fen
                );
            }
            assert_eq!(sum, 6 * 61 * 60 * 59 * 58 / 24);
            eprintln!("completed {role:?}");
        }
    }
    fn place(tb: &Tb, p: &mut Setup, role: Role, left: u32, start: u32, bins: &mut [Bin]) {
        if left > 0 {
            for i in start..=64 - left {
                let sq = Square::new(i);
                if p.board.occupied().contains(sq) {
                    continue;
                }
                p.board.set_piece_at(sq, role.of(Color::White));
                place(tb, p, role, left - 1, i + 1, bins);
                p.board.discard_piece_at(sq);
            }
            return;
        }
        let q = Antichess::from_setup(p.clone(), CastlingMode::Standard).unwrap();
        let [a, b] = masks(tb, &q);
        let bin = &mut bins[a.min(b) * 32 + a.max(b)];
        if bin.count == 0 {
            bin.fen = Fen::from_position(&q, EnPassantMode::Legal).to_string();
            bin.sides = [a, b];
        }
        bin.count += 2;
    }
}
fn main() {
    let args: Vec<_> = std::env::args().collect();
    if args.len() == 5 {
        return forward::ordered(&args);
    }
    forward::run()
}
