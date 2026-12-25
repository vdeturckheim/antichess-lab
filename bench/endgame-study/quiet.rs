// Worst forced number of quiet moves before the first capture, preserving
// an unclocked win. A reset ends this game. The later clock is ignored.
use std::{
    collections::{BTreeMap as Map, BTreeSet as Set},
    env, fs,
};
fn num(s: &str) -> u64 {
    s.parse().unwrap()
}
fn main() {
    let args: Vec<_> = env::args().collect();
    let partial = args.get(5).is_some_and(|x| x == "partial");
    let census = fs::read_to_string(&args[1]).unwrap();
    let mut maximum = Map::new();
    for line in census.lines().skip(1) {
        let r: Vec<_> = line.split(',').collect();
        let v = maximum.entry(r[0]).or_insert(0);
        *v = (*v).max(num(r[5]));
    }
    if !partial {
        assert_eq!(maximum.len(), 875);
    }
    let mut failures: Map<String, [u64; 100]> = Map::new();
    let mut expected = Map::new();
    let mut bbkk = [[0u64; 100]; 2];
    let mut groups = Set::new();
    for f in &args[2..4] {
        for line in fs::read_to_string(f).unwrap().lines().skip(1) {
            let r: Vec<_> = line.split(',').collect();
            let h = r[3].parse::<usize>().unwrap();
            let direct = num(r[5]).checked_sub(num(r[6])).unwrap();
            let key = (r[0].to_string(), r[1].to_string(), r[2].to_string(), h);
            assert!(groups.insert(key));
            failures.entry(r[0].to_string()).or_insert([0; 100])[h] += direct;
            if (r[1] == "w") == (r[2] == "win") {
                expected.insert(
                    (r[0].to_owned(), r[1].to_owned(), 99 - h),
                    (
                        num(r[4]) - num(r[5]),
                        num(r[4]) - direct,
                        num(r[10]),
                        num(r[4]),
                    ),
                );
                if r[0] == "BBKKvK" {
                    bbkk[usize::from(r[1] == "w")][99 - h] = num(r[4]) - direct;
                }
            } else if h == 0 {
                assert_eq!(direct, 0, "Black needs an extended search in {}", r[0]);
            }
        }
    }
    assert_eq!(groups.len(), 400 * failures.len());
    if failures.contains_key("BBKKvK") {
        let mut histogram = [[0u64; 100]; 2];
        for line in fs::read_to_string(&args[4]).unwrap().lines().skip(1) {
            let r: Vec<_> = line.split(',').collect();
            let q = num(r[0]) as usize;
            let side = usize::from(r[1] == "w");
            assert_eq!(side, q % 2);
            for t in q..100 {
                histogram[side][t] += num(r[2]);
            }
            assert_eq!(histogram[side][q], num(r[3]));
        }
        assert_eq!(bbkk, histogram);
    }
    let mut extended = Map::new();
    let directory = std::path::Path::new(&args[4]).parent().unwrap();
    let file = directory.join("horizon.csv");
    if !partial || file.exists() {
        let text = fs::read_to_string(file).unwrap();
        for row in text.lines().skip(1) {
            let z: Vec<_> = row.split(',').collect();
            let v = extended.entry(z[0].to_string()).or_insert_with(Vec::new);
            assert_eq!(num(z[1]), 100 + v.len() as u64);
            let next = [num(z[2]), num(z[3])];
            for side in 0..2 {
                if v.is_empty() {
                    let a = expected[&(z[0].to_string(), ["w", "b"][side].to_string(), 99)];
                    assert_eq!(a.3 - a.1, next[side]);
                } else {
                    let prev: [u64; 2] = *v.last().unwrap();
                    assert!(prev[side] >= next[side] && prev != [0, 0]);
                }
            }
            assert_eq!(next == [0, 0], z[4].is_empty());
            v.push(next);
        }
    }
    println!("material,max_dtm,upper_bound_only,max_quiet_before_capture,positions_at_max");
    let mut longest = 0;
    let mut holders = Vec::new();
    let mut count = 0;
    let mut missing = 0;
    for (name, d) in maximum {
        let bound = d.saturating_sub(1);
        if let Some(v) = failures.get(name) {
            assert!(v.windows(2).all(|w| w[0] <= w[1]));
            let first = v.iter().position(|x| *x > 0).unwrap();
            let (q, n) = if first != 0 {
                (100 - first as u64, v[first])
            } else if let Some(rows) = extended.remove(name) {
                assert_eq!(rows.last(), Some(&[0, 0]));
                assert!(rows.len() > 1);
                (98 + rows.len() as u64, rows[rows.len() - 2].iter().sum())
            } else {
                let path = std::path::Path::new(&args[4])
                    .parent()
                    .unwrap()
                    .join(format!("{name}-summary.csv"));
                if partial && !path.exists() {
                    missing += 1;
                    continue;
                }
                let extra = fs::read_to_string(path).unwrap();
                let mut prev = [0u64; 2];
                let mut limit = [0u64; 2];
                let (mut last, mut arrivals, mut rows) = (0usize, 0, 0usize);
                for row in extra.lines().skip(1) {
                    let z: Vec<_> = row.split(',').collect();
                    let t = rows / 2;
                    let s = rows % 2;
                    assert_eq!(num(z[0]), t as u64);
                    assert_eq!(z[1], ["w", "b"][s]);
                    let direct = num(z[7]);
                    assert!(direct >= num(z[2]));
                    let change = direct.checked_sub(prev[s]).unwrap();
                    assert_eq!(change, num(z[3]));
                    if change > 0 {
                        if last != t {
                            last = t;
                            arrivals = 0;
                        }
                        arrivals += change;
                    }
                    if t <= 99 {
                        let a = expected[&(name.to_owned(), z[1].to_owned(), t)];
                        assert_eq!(
                            (num(z[2]), direct, num(z[4])),
                            (a.0, a.1, a.2),
                            "{name}: {row}"
                        );
                        limit[s] = a.3;
                    }
                    prev[s] = direct;
                    rows += 1;
                }
                assert_eq!(prev, limit);
                assert_eq!(rows % 2, 0);
                assert!(last >= 100 && last + 1 < rows / 2);
                (last as u64, arrivals)
            };
            assert!(q <= bound);
            if q > longest {
                longest = q;
                holders.clear();
                count = 0;
            }
            if q == longest {
                holders.push(name);
                count += n;
            }
            println!("{name},{d},,{q},{n}");
        } else if bound >= 95 {
            assert!(partial, "missing {name}");
            missing += 1;
        } else {
            println!("{name},{d},{bound},,");
        }
    }
    if !partial {
        assert!(extended.is_empty());
        assert!(longest >= 95);
    }
    eprintln!("max_quiet={longest} holders={holders:?} positions={count} missing={missing}");
}
