// Static antichess stalemate using at most eight pawn origins.
use varisat::{ExtendFormula, Lit, Solver};

fn exclusive(s: &mut Solver, xs: &[Lit]) {
    for (i, &x) in xs.iter().enumerate() {
        for &y in &xs[..i] {
            s.add_clause(&[!x, !y]);
        }
    }
}

// row[k] must be true once k+1 inputs have fired. Only upper bounds
// are queried, so one implication suffices (exact counts always work).
fn count(s: &mut Solver, xs: &[Lit], width: usize) -> Vec<Lit> {
    let mut row: Vec<Lit> = Vec::new();
    for &x in xs {
        let next: Vec<_> = (0..width.min(row.len() + 1)).map(|_| s.new_lit()).collect();
        s.add_clause(&[!x, next[0]]);
        for (k, &y) in row.iter().enumerate() {
            s.add_clause(&[!y, next[k]]);
            if k + 1 < next.len() {
                s.add_clause(&[!y, !x, next[k + 1]]);
            }
        }
        row = next;
    }
    row
}

type Cell = [Lit; 7]; // P N B R Q K b, optional (vacant if all false)
fn fen(cells: &[Cell], model: &[Lit]) -> (usize, String) {
    let mut board = String::new();
    let mut white = 0;
    for rank in (0..8).rev() {
        let mut skip = 0;
        for cell in &cells[8 * rank..8 * rank + 8] {
            let pc = cell.iter().position(|x| model.contains(x));
            if let Some(k) = pc {
                if skip != 0 {
                    board.push(char::from(b'0' + skip));
                    skip = 0;
                }
                board.push(char::from(b"PNBRQKb"[k]));
                white += usize::from(k < 6);
            } else {
                skip += 1;
            }
        }
        if skip != 0 {
            board.push(char::from(b'0' + skip));
        }
        if rank != 0 {
            board.push('/');
        }
    }
    board.push_str(" w - - 0 1");
    (white, board)
}

fn main() {
    let stacked = match std::env::args().nth(1).as_deref() {
        None => false,
        Some("stacked") => true,
        _ => panic!("expected [stacked]"),
    };
    let mut s = Solver::new();
    s.enable_self_checking();
    let cells: Vec<Cell> = (0..64)
        .map(|_| std::array::from_fn(|_| s.new_lit()))
        .collect();
    let white: Vec<_> = (0..64).map(|_| s.new_lit()).collect();
    let mut origins: [Vec<Lit>; 7] = std::array::from_fn(|_| Vec::new());
    let mut dark = Vec::new();
    let files: Vec<_> = (0..8).map(|_| s.new_lit()).collect();
    for (i, &pieces) in cells.iter().enumerate() {
        let [p, n, b, r, q, k, enemy] = pieces;
        let (x, y) = (i % 8, i / 8);
        exclusive(&mut s, &pieces);
        let mut present = pieces[..6].to_vec();
        present.push(!white[i]);
        s.add_clause(&present);
        for (t, &piece) in pieces[..6].iter().enumerate() {
            s.add_clause(&[!piece, white[i]]);
            let class = if t == 2 && (x + y) % 2 == 1 { 6 } else { t };
            origins[class].push(piece);
        }
        if (x + y) % 2 == 0 {
            dark.push(enemy);
        } else {
            s.add_clause(&[!enemy]);
        }
        if !(1..=6).contains(&y) {
            s.add_clause(&[!p]);
        } else {
            s.add_clause(&[!p, files[x]]);
            s.add_clause(&[!p, white[i + 8], cells[i + 8][6]]);
            if x > 0 {
                s.add_clause(&[!p, !cells[i + 7][6]]);
            }
            if x < 7 {
                s.add_clause(&[!p, !cells[i + 9][6]]);
            }
        }
        // Required friendly blockers on every jump and first ray step.
        for (j, &blocker) in white.iter().enumerate() {
            let (dx, dy) = (x.abs_diff(j % 8), y.abs_diff(j / 8));
            if dx * dy == 2 {
                s.add_clause(&[!n, blocker]);
            }
            if dx.max(dy) == 1 {
                let slider = if dx + dy == 1 { r } else { b };
                for a in [slider, q, k] {
                    s.add_clause(&[!a, blocker]);
                }
            }
        }
    }
    s.add_clause(&origins[6]); // light bishop
    s.add_clause(&dark);
    exclusive(&mut s, &dark);
    if !stacked {
        for i in 0..8 {
            let col: Vec<_> = (1..7).map(|j| cells[i + 8 * j][0]).collect();
            exclusive(&mut s, &col);
        }
    }
    // Every surplus man needs its own original pawn. For each class charge
    // 1 for every threshold above the original quota, up to the ninth.
    let mut charges = origins[0].clone();
    for (xs, quota) in origins[1..].iter().zip([2, 1, 2, 1, 1, 1]) {
        charges.extend_from_slice(&count(&mut s, xs, quota + 9)[quota..]);
    }
    let ninth = count(&mut s, &charges, 9)[8];
    s.add_clause(&[!ninth]);
    let bounds = count(&mut s, &white, 17);
    println!("allowed_files,min_white,stalemate_fen");
    for mask in 0u16..256 {
        let mut name = String::new();
        let mut args = Vec::new();
        for (j, &v) in files.iter().enumerate() {
            if mask & (1 << j) == 0 {
                args.push(!v);
            } else {
                name.push(char::from(b'a' + j as u8));
            }
        }
        if name.is_empty() {
            name.push('-');
        }
        let mut best = 17;
        let mut diagram = String::from("-");
        loop {
            args.push(!bounds[best - 1]);
            s.assume(&args);
            args.pop();
            if !s.solve().unwrap() {
                break;
            }
            let (n, board) = fen(&cells, &s.model().unwrap());
            assert!(n < best && n >= 2);
            best = n;
            diagram = board;
        }
        if best == 17 {
            println!("{name},>16,-");
        } else {
            println!("{name},{best},{diagram}");
        }
    }
}
