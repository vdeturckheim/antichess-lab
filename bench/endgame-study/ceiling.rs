// Bound delay across all clocks for every five-piece class. See FIVE.md.
// rustc --edition=2021 -O bench/endgame-study/ceiling.rs -o build/ceiling
// build/ceiling FOUR_CLOCKS.csv FIVE_CLOCKS.csv EXTRA_CLOCKS.csv
use std::{
    collections::{BTreeMap as Map, BTreeSet as Set},
    env, fs,
};
fn counts(n: usize) -> Vec<String> {
    fn extend(s: String, n: usize, first: usize, out: &mut Vec<String>) {
        if n == 0 {
            out.push(s);
            return;
        }
        for i in first..5 {
            let mut t = s.clone();
            t.push(b"NBRQK"[i] as char);
            extend(t, n - 1, i, out);
        }
    }
    let mut v = Vec::new();
    extend(String::new(), n, 0, &mut v);
    v
}
fn classes(n: usize) -> Set<String> {
    let mut out = Set::new();
    for k in 1..=n / 2 {
        let black = counts(k);
        for (i, w) in counts(n - k).iter().enumerate() {
            for b in black.iter().skip(if n == k * 2 { i } else { 0 }) {
                assert!(out.insert(format!("{w}v{b}")));
            }
        }
    }
    out
}
// For each occupancy there must be at least one friendly square with
// a move no matter which piece stands there. An enemy on a target
// enables capture. Checking just nearest ray squares suffices.
fn no_stalemate() {
    let mut masks = [[0u64; 3]; 64];
    for s in 0i32..64 {
        for t in 0i32..64 {
            let x = (s % 8 - t % 8).abs();
            let y = (s / 8 - t / 8).abs();
            let i = match (x, y) {
                (1, 2) | (2, 1) => 0,
                (1, 1) => 1,
                (1, 0) | (0, 1) => 2,
                _ => continue,
            };
            masks[s as usize][i] |= 1u64 << t;
        }
    }
    // Queen and king both contain all adjacent rook and bishop steps.
    fn visit(mask: u64, next: usize, n: usize, m: &[[u64; 3]; 64]) -> u64 {
        if n > 0 {
            let mut p = mask;
            loop {
                assert!(p != 0, "possible stalemate at {mask:#x}");
                let s = p.trailing_zeros() as usize;
                if m[s].iter().all(|targets| targets & !mask != 0) {
                    break;
                }
                p &= p - 1;
            }
        }
        let mut total = u64::from(n > 0);
        if n < 4 {
            for t in next..64 {
                total += visit(mask | (1 << t), t + 1, n + 1, m);
            }
        }
        total
    }
    assert_eq!(visit(0, 0, 0, &masks), 64 + 2016 + 41664 + 635376);
}
fn num(x: &str) -> u64 {
    x.parse().unwrap()
}
fn main() {
    no_stalemate();
    let four = classes(4);
    let five = classes(5);
    assert_eq!(four.len(), 295);
    assert_eq!(five.len(), 875);
    assert_eq!(
        five,
        include_str!("../five/classes.txt")
            .lines()
            .map(String::from)
            .collect()
    );
    let mut raw = Map::new();
    let mut max = Map::new();
    for l in include_str!("../../data/pawnless-4.csv").lines().skip(1) {
        let r: Vec<_> = l.split(',').collect();
        assert!(four.contains(r[0]));
        assert!(raw.insert((r[0], r[1]), (num(r[2]), num(r[4]))).is_none());
        let d = max.entry(r[0]).or_insert(0);
        *d = (*d).max(num(r[5]));
    }
    let mut args = env::args().skip(1);
    let f = fs::read_to_string(args.next().unwrap()).unwrap();
    let mut seen = Set::new();
    let mut caution = Set::new();
    for l in f.lines().skip(1) {
        let r: Vec<_> = l.split(',').collect();
        if num(r[3]) != 0 {
            continue;
        }
        let (w, b) = raw[&(r[0], r[1])];
        assert!(matches!(r[1], "w" | "b") && matches!(r[2], "win" | "loss"));
        assert_eq!(num(r[4]), if r[2] == "win" { w } else { b });
        assert!(seen.insert((r[0], r[1], r[2])));
        if num(r[5]) + num(r[6]) > 0 || max[r[0]] > 100 {
            caution.insert(r[0]);
        }
    }
    assert_eq!(seen.len(), 4 * four.len());
    assert_eq!(caution, Set::from(["NBKvK", "NKKvK", "RQKvK", "NBQvK"]));
    let mut peaks = Map::new();
    let mut groups: Map<String, Set<(String, String, u64)>> = Map::new();
    let mut partial = false;
    for arg in args {
        if arg == "--partial" {
            partial = true;
            continue;
        }
        let f = fs::read_to_string(arg).unwrap();
        for l in f.lines().skip(1) {
            let r: Vec<_> = l.split(',').collect();
            let h = num(r[3]);
            assert!(
                five.contains(r[0])
                    && matches!(r[1], "w" | "b")
                    && matches!(r[2], "win" | "loss")
                    && h < 100
            );
            assert!(groups
                .entry(r[0].into())
                .or_default()
                .insert((r[1].into(), r[2].into(), h)));
            let d = peaks.entry(r[0].to_owned()).or_insert(0);
            let extra = num(r[11]);
            assert_eq!(extra % 2, 0);
            *d = (*d).max(extra);
        }
    }
    for g in groups.values() {
        assert_eq!(g.len(), 400)
    }
    let mut critical = 0;
    let mut peak = 0;
    let mut omitted = 0;
    let mut holders = Vec::new();
    println!("material,max_four_piece_dtm,bound_only,observed_delay");
    for name in five {
        let mut danger = false;
        let mut limit = 0u64;
        for (i, c) in name.char_indices() {
            if c == 'v' {
                continue;
            }
            let mut child = name.clone();
            child.remove(i);
            let (a, b) = child.split_once('v').unwrap();
            if b.is_empty() {
                continue;
            }
            if !four.contains(&child) {
                child = format!("{b}v{a}");
            }
            assert!(four.contains(&child));
            danger |= caution.contains(child.as_str());
            limit = limit.max(max[child.as_str()]);
        }
        let cap = (limit.saturating_sub(1)) & !1;
        if danger {
            critical += 1;
        }
        if let Some(d) = peaks.get(&name) {
            assert!(danger || *d <= cap);
            if *d > peak {
                holders.clear();
                peak = *d;
            }
            if *d == peak {
                holders.push(name.clone());
            }
            println!("{name},{limit},,{d}");
        } else if danger {
            assert!(partial, "missing {name}");
            omitted += 1;
        } else {
            assert!(cap <= 98);
            println!("{name},{limit},{cap},");
        }
    }
    assert_eq!(critical, 38);
    eprintln!(
        "critical={critical} missing={omitted} measured={} maximum={peak} holders={holders:?}",
        peaks.len()
    );
}
