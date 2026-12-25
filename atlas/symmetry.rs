// Choose the minimum square among all possible images of the first
// piece (including interchangeable copies). It lies in a1-d1-d4.
use super::{Pos, Table, NONE};
pub const TRI: [u8; 11] = [0, 1, 2, 3, 9, 10, 11, 18, 19, 27, 64];
const fn transform(s: u8, m: usize) -> u8 {
    if s == NONE {
        return s;
    }
    let (mut x, mut y) = (s % 8, s / 8);
    if m & 1 != 0 {
        x = 7 - x;
    }
    if m & 2 != 0 {
        y = 7 - y;
    }
    if m & 4 != 0 {
        x * 8 + y
    } else {
        y * 8 + x
    }
}
const MAP: [[u8; 65]; 8] = {
    let mut map = [[0; 65]; 8];
    let mut m = 0;
    while m < 8 {
        let mut s = 0;
        while s < 65 {
            map[m][s] = transform(s as u8, m);
            s += 1;
        }
        m += 1;
    }
    map
};
const BEST: [(u8, usize); 65] = {
    let mut a = [(64, 0); 65];
    let mut i = 0;
    while i < 65 {
        let mut m = 0;
        while m < 8 {
            if MAP[m][i] < a[i].0 {
                a[i] = (MAP[m][i], m);
            }
            m += 1;
        }
        i += 1;
    }
    a
};
impl Table {
    pub fn compact_key(&self, p: Pos) -> usize {
        let mut best = BEST[p[0] as usize];
        for i in [2, 3] {
            if self.same(0, i) {
                best = best.min(BEST[p[i] as usize]);
            }
        }
        let map = &MAP[best.1];
        let mut q = p.map(|s| map[s as usize]);
        self.order(&mut q);
        let x = q[0] % 8;
        let y = q[0] / 8;
        let digit = if q[0] == NONE {
            10
        } else {
            x + y * (7 - y) / 2
        };
        digit as usize + 11 * (q[1] as usize + 65 * (q[2] as usize + 65 * q[3] as usize))
    }
    pub fn unpack(&self) -> Vec<u8> {
        let mut out = vec![0u8; 4 * 65usize.pow(4)];
        for d in 0..=64 {
            for c in 0..=64 {
                for b in 0..=64 {
                    for a in 0..=64 {
                        let p = [a, b, c, d];
                        let mut valid = true;
                        for i in 0..4 {
                            for j in i + 1..4 {
                                if (p[i] == p[j] && p[i] != NONE)
                                    || (self.same(i, j) && p[i] > p[j])
                                {
                                    valid = false;
                                }
                            }
                        }
                        if !valid {
                            continue;
                        }
                        let off = 4
                            * (a as usize
                                + 65 * (b as usize + 65 * (c as usize + 65 * d as usize)));
                        let k = 4 * self.compact_key(p);
                        out[off..off + 4].copy_from_slice(&self.data[k..k + 4]);
                    }
                }
            }
        }
        out
    }
}
#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn triangles() {
        for item in BEST {
            assert!(TRI.contains(&item.0));
        }
        for name in ["NNNvK", "BBvKK", "NBKvK", "NKKvQ"] {
            let table = Table::empty(name);
            for a in 0..=64 {
                for b in 0..=64 {
                    let p = [a, 18, b, 11];
                    let key = table.compact_key(p);
                    let mut q = p.map(|x| MAP[0][x as usize]);
                    let mut expected = NONE;
                    for m in MAP {
                        let mut candidate = p.map(|x| m[x as usize]);
                        table.order(&mut candidate);
                        if candidate[0] < expected {
                            expected = candidate[0];
                            q = candidate;
                        }
                    }
                    assert_eq!(TRI[key % 11], expected);
                    assert_eq!(q[0], expected);
                }
            }
        }
    }
}
