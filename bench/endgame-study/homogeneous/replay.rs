// Independent king-only legal move replay for the illustrative lines.
use std::collections::{BTreeMap as Map, BTreeSet as Set};
#[derive(Clone, Eq, PartialEq, Ord, PartialOrd)]
struct Board {
    cells: [i8; 64],
    side: i8,
}
fn n(s: &str) -> usize {
    s.parse().unwrap()
}
fn square(f: &str) -> usize {
    let [x, y]: [u8; 2] = f.as_bytes().try_into().unwrap();
    assert!((b'a'..=b'h').contains(&x) && (b'1'..=b'8').contains(&y));
    (x - b'a' + 8 * (y - b'1')) as usize
}
impl Board {
    fn parse(f: &str) -> Self {
        let mut it = f.split_whitespace();
        let mut cells = [0; 64];
        let ranks: Vec<_> = it.next().unwrap().split('/').collect();
        assert_eq!(ranks.len(), 8);
        for (i, row) in ranks.into_iter().rev().enumerate() {
            let mut file = 0;
            for c in row.chars() {
                match c {
                    '1'..='8' => file += c.to_digit(10).unwrap() as usize,
                    'K' | 'k' => {
                        cells[i * 8 + file] = if c == 'K' { 1 } else { -1 };
                        file += 1;
                    }
                    _ => panic!(),
                }
            }
            assert_eq!(file, 8);
        }
        let side = match it.next().unwrap() {
            "w" => 1,
            "b" => -1,
            _ => panic!(),
        };
        Self { cells, side }
    }
    fn legal(&self) -> Set<(usize, usize)> {
        let mut by_capture = [Set::new(), Set::new()];
        for (i, &p) in self.cells.iter().enumerate() {
            if p != self.side {
                continue;
            }
            for (j, &q) in self.cells.iter().enumerate() {
                if q != p && (i / 8).abs_diff(j / 8) <= 1 && (i % 8).abs_diff(j % 8) <= 1 {
                    by_capture[usize::from(q != 0)].insert((i, j));
                }
            }
        }
        let [quiet, take] = by_capture;
        if take.is_empty() {
            quiet
        } else {
            take
        }
    }
    fn next(&mut self, m: &str, count: usize) -> bool {
        let (i, j) = (square(&m[..2]), square(&m[2..]));
        let legal = self.legal();
        assert_eq!(legal.len(), count);
        assert!(legal.contains(&(i, j)));
        let cap = self.cells[j] != 0;
        self.cells[j] = self.cells[i];
        self.cells[i] = 0;
        self.side *= -1;
        cap
    }
}
pub fn check(lines: &str, fork: &str) {
    let mut groups = Map::new();
    for row in lines.lines().skip(1) {
        let r: Vec<_> = row.split(',').collect();
        groups.entry((r[0], r[1])).or_insert_with(Vec::new).push(r);
    }
    assert_eq!(groups.len(), 4);
    let mut count = 0;
    for ((material, mode), rows) in groups {
        let expected = match (material, mode) {
            ("KKKKKvK", "some") => 88,
            ("KKKKKvK", "all") => 96,
            ("KKKKKKvK", "all") => 94,
            ("KKKKKKKvK", "all") => 88,
            _ => panic!(),
        };
        assert_eq!(rows.len(), expected);
        let mut board = Board::parse(rows[0][2]);
        assert_eq!(
            board.cells.iter().filter(|&&x| x == 1).count(),
            material.len() - 2
        );
        assert_eq!(board.cells.iter().filter(|&&x| x == -1).count(), 1);
        let mut seen = Set::new();
        let mut prev = None;
        for (i, r) in rows.into_iter().enumerate() {
            assert!(board == Board::parse(r[2]) && seen.insert(board.clone()));
            assert_eq!(n(r[3]), expected - i);
            if let Some(old) = prev {
                if board.side == -1 {
                    assert_eq!(old, n(r[4]) + 1);
                } else {
                    assert!(old > n(r[4]));
                }
            }
            prev = Some(n(r[4]));
            assert!((1..=n(r[5])).contains(&n(r[6])));
            if material == "KKKKKvK" && mode == "all" && i == 56 {
                for row in fork.lines().skip(1) {
                    let a: Vec<_> = row.split(',').collect();
                    assert!(Board::parse(a[0]) == board);
                    assert_eq!(n(a[1]), 39);
                    assert_eq!(n(a[3]), 48);
                    assert!(!board.clone().next(a[2], n(r[5])));
                    match a[2] {
                        "c8b7" | "c8c7" => assert_eq!((n(a[4]), n(a[5])), (1, 48)),
                        "f2e3" | "f2f3" | "f2g3" => assert_eq!((n(a[4]), n(a[5])), (0, 54)),
                        _ => panic!(),
                    }
                    count += 1;
                }
            }
            let cap = board.next(r[7], n(r[5]));
            assert_eq!(usize::from(cap), n(r[8]));
            assert_eq!(cap, i + 1 == expected);
        }
    }
    assert_eq!(count, 5);
}
