mod replay;
// rustc --edition=2021 -O audit.rs. No ranks needed.
use std::{
    collections::{BTreeMap as Map, BTreeSet as Set},
    env, fs,
    path::Path,
};
fn n(s: &str) -> u64 {
    s.parse().unwrap()
}
fn main() {
    let dir = env::args()
        .nth(1)
        .unwrap_or_else(|| "bench/endgame-study/homogeneous".into());
    let read = |name: &str| fs::read_to_string(Path::new(&dir).join(name)).unwrap();
    let mut census = Map::new();
    let mut largest = 0;
    let mut total = 0;
    let mut shapes = Map::new();
    for text in [
        include_str!("../../seven/results/results.csv"),
        include_str!("../../seven/large/results.csv"),
    ] {
        for row in text.lines().skip(1) {
            let r: Vec<_> = row.split(',').collect();
            let (a, b) = r[0].split_once('v').unwrap();
            assert!(a.len() >= 1 && a.len() <= 7 && b.len() == 1);
            assert!(a.chars().all(|x| x == a.chars().next().unwrap()));
            assert!(format!("{a}{b}").chars().all(|x| "NBRQK".contains(x)));
            let mut placements = 64;
            for i in 1..=a.len() as u64 {
                placements = placements * (64 - i) / i;
            }
            assert_eq!(n(r[2]) + n(r[3]) + n(r[4]), placements);
            assert!(census
                .insert((r[0], r[1]), (n(r[2]), n(r[4]), n(r[5])))
                .is_none());
            assert!(matches!(r[1], "w" | "b"));
            if r[1] == "w" {
                *shapes.entry(a.len()).or_insert(0) += 1;
            }
            if !(a.starts_with('K') && b == "K") && r[0] != "NNNNNNNvK" {
                largest = largest.max(n(r[5]));
                assert!(n(r[5]) <= 87, "needs dedicated verification: {}", r[0]);
            }
            total += placements;
        }
    }
    for &(m, t) in census.keys() {
        assert!(census.contains_key(&(m, if t == "w" { "b" } else { "w" })));
    }
    for i in 1..=6 {
        assert_eq!(shapes[&i], 25);
    }
    let mut k = Map::new();
    let mut count = 0;
    let kings = read("kings.csv");
    for row in kings.lines().skip(1) {
        let r: Vec<_> = row.split(',').collect();
        assert!(r[0].split_once('v').unwrap().0.chars().all(|c| c == 'K') && r[0].ends_with("vK"));
        assert_eq!(
            census[&(r[0], r[1])],
            (n(r[2]), n(r[3]), n(r[4]).max(n(r[5])))
        );
        assert!(n(r[5]) <= 87);
        assert!(k.insert((r[0], r[1]), n(r[6])).is_none());
        count += n(r[6]);
    }
    assert_eq!(k.len(), 14);
    let nk = read("knights.csv");
    let mut nk_totals = Map::new();
    let mut seen = Set::new();
    let mut black = 0;
    for row in nk.lines().skip(1) {
        let r: Vec<_> = row.split(',').collect();
        assert_eq!(r[0], "NNNNNNNvK");
        assert!(seen.insert((r[1], n(r[2]))));
        let z = nk_totals.entry(r[1]).or_insert((0, 0, 0));
        z.0 += n(r[3]);
        z.1 += n(r[4]);
        z.2 = z.2.max(n(r[2]));
        if n(if r[1] == "b" { r[3] } else { r[4] }) > 0 {
            black = black.max(n(r[2]));
        }
    }
    for t in ["w", "b"] {
        assert_eq!(census[&("NNNNNNNvK", t)], nk_totals[t]);
        assert!(nk_totals[t].2 <= 87 + 12);
    }
    assert!(black <= 87);
    eprintln!("material_orientations={} eight={} positions={} other_max={} knight_black_max={} candidates={}",census.len()/2,shapes[&7],total,largest,black,count);
    let rules = read("policies.csv");
    let mut tests = Map::new();
    for row in rules.lines().skip(1) {
        let r: Vec<_> = row.split(',').collect();
        assert!(k.contains_key(&(r[0], r[1])));
        assert!(tests
            .insert((r[0], r[1], n(r[2])), (n(r[3]), n(r[4])))
            .is_none());
    }
    assert_eq!(tests.len(), 14 * 14);
    let mut all = 0;
    let mut some = 0;
    println!("deadline,local_policy_impossible,tie_sensitive");
    for d in 87..=100 {
        let (mut no, mut tie) = (0, 0);
        for (&(m, t), &candidates) in &k {
            let (a, b) = tests[&(m, t, d)];
            assert!(a + b <= candidates);
            if d > 87 {
                let prev = tests[&(m, t, d - 1)];
                assert!(a <= prev.0 && a + b <= prev.0 + prev.1);
            }
            no += a;
            tie += b;
        }
        if no > 0 {
            some = d + 1;
        }
        if no + tie > 0 {
            all = d + 1;
        }
        println!("{d},{no},{tie}");
    }
    eprintln!("local_policy={some} arbitrary_ties={all}");
    assert_eq!((some, all), (88, 96));
    replay::check(&read("lines.csv"), &read("fork.csv"));
}
