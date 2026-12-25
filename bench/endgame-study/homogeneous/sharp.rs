// Accounting only. For a fresh proof run sharp.sh against the signed ranks.
use std::{collections::BTreeSet, env, fs, path::Path};
fn n(x: &str) -> u64 {
    x.parse().unwrap()
}
fn main() {
    let dir = env::args()
        .nth(1)
        .unwrap_or_else(|| "bench/endgame-study/homogeneous".into());
    let read = |name: &str| fs::read_to_string(Path::new(&dir).join(name)).unwrap();
    let mut needed = BTreeSet::new();
    let mut coverage = BTreeSet::new();
    for text in [
        include_str!("../../seven/results/results.csv"),
        include_str!("../../seven/large/results.csv"),
    ] {
        for line in text.lines().skip(1) {
            let row: Vec<_> = line.split(',').collect();
            assert!(coverage.insert((row[0], row[1])));
            if n(row[5]) > 76 {
                needed.insert(row[0]);
            }
        }
    }
    assert!(needed.remove("KKKKKvK"));
    let kings = include_str!("kings.csv");
    for row in kings.lines().skip(1) {
        let v: Vec<_> = row.split(',').collect();
        assert!(n(v[5]) <= 76);
    }
    let mut roots = 0;
    for row in read("sharp.csv").lines().skip(1) {
        let v: Vec<_> = row.split(',').collect();
        assert!(needed.remove(v[0]));
        roots += n(v[1]);
        assert_eq!(n(v[2]), 0);
        assert!(n(v[1]) <= n(v[3]) && n(v[3]) <= n(v[4]));
    }
    assert!(needed.is_empty());
    let mut previous = [u64::MAX; 2];
    let mut d = 0;
    for line in read("lower.csv").lines().skip(1) {
        d += 1;
        let r: Vec<_> = line.split(',').collect();
        assert_eq!(n(r[0]), d);
        let counts = [n(r[1]), n(r[2])];
        for i in 0..2 {
            assert!(counts[i] <= previous[i]);
            if d > 1 && d % 2 != i as u64 {
                assert_eq!(counts[i], previous[i]);
            }
        }
        if d == 75 {
            assert_eq!(counts, [56, 0]);
            assert_eq!(r[3], "33392");
            assert_eq!(r[4], "8/8/7K/8/7K/K7/8/k7 w - - 0 1");
        }
        previous = counts;
    }
    assert_eq!(d, 76);
    assert_eq!(previous, [0, 0]);
    let mut loss = 0;
    let mut delay = 0;
    let mut totals = [u64::MAX; 2];
    d = 0;
    for line in read("layers.csv").lines().skip(1) {
        d += 1;
        let r: Vec<_> = line.split(',').collect();
        assert_eq!(n(r[0]), d);
        let t = (d % 2) as usize;
        assert_eq!(r[1], ["w", "b"][t]);
        let (a, b, c) = (n(r[2]), n(r[3]), n(r[4]));
        assert!(a + b <= totals[t]);
        totals[t] = a + b;
        assert_eq!(b == 0, c == 0);
        if a > 0 {
            loss = d;
        }
        if b > 0 {
            delay = d;
        }
    }
    assert_eq!(d, 96);
    assert_eq!((loss + 2, delay + 2), (60, 66));
    println!("orientations={} critical_indices={} first_5KvK_wdl=60 first_5KvK_dtm=66 global_wdl=76 global_dtm=76",coverage.len()/2,roots);
}
