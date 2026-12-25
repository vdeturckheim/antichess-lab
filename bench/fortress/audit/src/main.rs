// Independent SAT formulation. No dependency on the C++ move generator or
// its recursive blocker enumeration. The solver also checks its own proofs.
use varisat::{ExtendFormula, Lit, Solver};
fn exclusive(s: &mut Solver, xs: &[Lit]) {
    for (i, &x) in xs.iter().enumerate() {
        for &y in &xs[..i] {
            s.add_clause(&[!x, !y]);
        }
    }
}
fn vars<const N: usize>(s: &mut Solver) -> [Lit; N] {
    std::array::from_fn(|_| s.new_lit())
}
fn run(csv: &str, stacked: bool) {
    let mut s = Solver::new();
    s.enable_self_checking();
    let white = vars::<64>(&mut s);
    let black = vars::<64>(&mut s);
    let files = vars::<8>(&mut s);
    let cells: Vec<_> = (0..64).map(|_| vars::<6>(&mut s)).collect();
    let mut survivor = Vec::new();
    s.add_clause(&black);
    exclusive(&mut s, &black);
    for i in 0..64usize {
        let [pawn, knight, bishop, rook, queen, king] = cells[i];
        let (x, y) = (i % 8, i / 8);
        if (x + y) % 2 == 1 {
            s.add_clause(&[!black[i]]);
            survivor.push(bishop);
        }
        let mut types = cells[i].to_vec();
        exclusive(&mut s, &types);
        for &t in &types {
            s.add_clause(&[!t, white[i]]);
        }
        types.push(!white[i]);
        s.add_clause(&types);
        s.add_clause(&[!white[i], !black[i]]);
        if y == 0 || y == 7 {
            s.add_clause(&[!pawn]);
        } else {
            s.add_clause(&[!pawn, files[x]]);
            s.add_clause(&[!pawn, white[i + 8], black[i + 8]]);
            if x > 0 {
                s.add_clause(&[!pawn, !black[i + 7]]);
            }
            if x < 7 {
                s.add_clause(&[!pawn, !black[i + 9]]);
            }
        }
        for j in 0..64 {
            let (dx, dy) = (x.abs_diff(j % 8), y.abs_diff(j / 8));
            for (pc, attacks) in [
                (knight, dx * dx + dy * dy == 5),
                (bishop, dx == 1 && dy == 1),
                (rook, dx + dy == 1),
                (queen, dx.max(dy) == 1),
                (king, dx.max(dy) == 1),
            ] {
                if attacks {
                    s.add_clause(&[!pc, white[j]]);
                }
            }
        }
    }
    s.add_clause(&survivor);
    if !stacked {
        for x in 0..8 {
            let pawns: Vec<_> = (1..7).map(|y| cells[8 * y + x][0]).collect();
            exclusive(&mut s, &pawns);
        }
    }
    // At least j+1 occupied white squares forces row[j]. Extra true
    // entries are harmless as only upper bounds are requested.
    let mut row = vars::<17>(&mut s);
    for x in white {
        let next = vars::<17>(&mut s);
        s.add_clause(&[!x, next[0]]);
        for j in 0..17 {
            s.add_clause(&[!row[j], next[j]]);
            if j > 0 {
                s.add_clause(&[!row[j - 1], !x, next[j]]);
            }
        }
        row = next;
    }
    let mut count = 0;
    for (mask, line) in csv.lines().skip(1).enumerate() {
        let mut fields = line.split(',');
        let name = fields.next().unwrap();
        let expected = fields.next().unwrap();
        let mut args = Vec::new();
        for (x, &f) in files.iter().enumerate() {
            let allowed = mask & (1 << x) != 0;
            assert_eq!(allowed, name.contains((b'a' + x as u8) as char));
            if !allowed {
                args.push(!f);
            }
        }
        let n = if expected == ">16" {
            17
        } else {
            expected.parse().unwrap()
        };
        args.push(!row[n - 1]);
        s.assume(&args);
        assert!(!s.solve().unwrap(), "smaller witness for {name}");
        if n <= 16 {
            args.pop();
            args.push(!row[n]);
            s.assume(&args);
            assert!(s.solve().unwrap(), "missing witness for {name}");
        }
        count += 1;
    }
    assert_eq!(count, 256);
    println!("stacked={stacked} masks={count} verified");
}
fn main() {
    run(include_str!("../../catalog.csv"), false);
    run(include_str!("../../stacked.csv"), true);
}
