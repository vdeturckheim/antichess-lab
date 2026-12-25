// Rank-one target geometry for all static inventories through 16.
// Count diagrams where a chosen subset of targets escapes an immediate
// White capture after Black promotes on that square.
type Counts = [u128; 17];
fn avoid(file: i32, ban: u8) -> Counts {
    let mut current = vec![[0u128; 17]; 256];
    // The center square lies between the two targets. If empty, a
    // surviving rook or queen on one target attacks the other. A
    // center blocker must itself avoid attacking the protected targets.
    current[255][2] = 3u128.pow(ban.count_ones()) * 5u128.pow(2 - ban.count_ones());
    current[255][3] = 25 * if ban == 0 { 5 } else { 2 };
    let mut squares = vec![];
    for x in (0..file - 1).rev() {
        squares.push((x, 0));
    }
    for x in file + 2..8 {
        squares.push((x, 0));
    }
    for y in 1..8 {
        for x in 0..8 {
            if (x, y) != (file, 1) {
                squares.push((x, y));
            }
        }
    }
    assert_eq!(squares.len(), 60);
    for (x, y) in squares {
        let (mut orth, mut diag) = (0usize, 0usize);
        let (mut king, mut knight) = (false, false);
        for (i, target) in [file - 1, file + 1].into_iter().enumerate() {
            if ban & (1 << i) == 0 {
                continue;
            }
            let dx = x - target;
            king |= dx.abs().max(y) == 1;
            knight |= dx.abs() * y == 2;
            // Four rays per target: outward horizontal, vertical,
            // rising left diagonal and rising right diagonal.
            let bit = 1usize << (4 * i);
            if y == 0 {
                if (i == 0 && dx < 0) || (i == 1 && dx > 0) {
                    orth |= bit;
                }
            } else if dx == 0 {
                orth |= 2 * bit;
            } else if dx.abs() == y {
                diag |= if dx < 0 { 4 * bit } else { 8 * bit };
            }
        }
        let mut next = current.clone(); // vacant
        for (rays, counts) in current.iter().enumerate() {
            let rook = (rays & orth) != 0;
            let bishop = (rays & diag) != 0;
            let choices = 5
                - (rook as u128
                    + bishop as u128
                    + (rook || bishop) as u128
                    + knight as u128
                    + king as u128);
            let dst = &mut next[rays & !(orth | diag)];
            for n in 2..16 {
                dst[n + 1] += counts[n] * choices;
            }
        }
        current = next;
    }
    std::array::from_fn(|n| current.iter().map(|row| row[n]).sum())
}
fn main() {
    let mut total = [[0u128; 17]; 4];
    for file in 1..=3 {
        for ban in 0..4u8 {
            for (n, count) in avoid(file, ban).into_iter().enumerate() {
                total[ban as usize][n] += 2 * count;
            }
        }
    }
    println!("white,positions,neither,exactly_one,both");
    for n in 2..=16 {
        let [all, left, right, neither] = total.map(|row| row[n]);
        let choose = (1..=n - 2).fold(1u128, |a, i| a * (62 - i as u128) / i as u128);
        assert_eq!(all, 6 * choose * 5u128.pow(n as u32));
        let one = left + right - 2 * neither;
        let both = all - one - neither;
        println!("{n},{all},{neither},{one},{both}");
    }
}
