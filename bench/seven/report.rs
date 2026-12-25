// Consolidate complete, checked families. Validate smaller tables against
// independently generated Atlas counts and the five-piece census.
use std::{collections::BTreeMap, env, fs, path::Path};
fn choose(n: u64, k: u64) -> u64 {
    (1..=k).fold(1, |v, i| v * (n - i + 1) / i)
}
fn main() {
    let partial = env::args().any(|s| s == "partial");
    let mut known = BTreeMap::new();
    for file in [
        "data/pawnless-3.csv",
        "data/pawnless-4.csv",
        "bench/five/results/results.csv",
    ] {
        if !Path::new(file).exists() && partial {
            continue;
        }
        for l in fs::read_to_string(file).unwrap().lines().skip(1) {
            let f: Vec<_> = l.split(',').collect();
            known.insert(format!("{},{}", f[0], f[1]), f[2..6].join(","));
        }
    }
    let mut rows = "material,turn,wins,draws,losses,max_plies,example_result,fen\n".to_string();
    let mut lines = "material\tturn\tfen\ttrace\n".to_string();
    let mut jobs = "material,lane,threads,rounds,gpu_s,verify_s,entries\n".to_string();
    let mut hashes = String::new();
    let mut count = 0;
    for w in "NBRQK".chars() {
        for b in "NBRQK".chars() {
            let name = format!("{w}{b}");
            let lanes: Vec<_> = (0..4)
                .filter(|i| Path::new(&format!("build/seven/lane{i}/{name}.csv")).is_file())
                .collect();
            if lanes.is_empty() && partial {
                continue;
            }
            assert_eq!(lanes.len(), 1);
            let lane = lanes[0];
            let read = |ext: &str| {
                fs::read_to_string(format!("build/seven/lane{lane}/{name}.{ext}")).unwrap()
            };
            let csv = read("csv");
            let tsv = read("tsv");
            let hash = read("sha256");
            let log = read("log");
            let mut data = csv.lines();
            let mut traces = tsv.lines();
            let mut timings = log.lines();
            let threads = timings.next().unwrap().parse::<u32>().unwrap();
            assert!(threads > 0);
            for n in 1..=6 {
                let mat = format!("{}v{b}", w.to_string().repeat(n));
                let digest = hash
                    .lines()
                    .find_map(|l| l.strip_suffix(&format!("  {mat}.i16")))
                    .unwrap();
                assert!(digest.len() == 64 && digest.chars().all(|c| c.is_ascii_hexdigit()));
                hashes.push_str(&format!("{digest}  {mat}.i16\n"));
                let mut metrics = timings.next().unwrap().split_whitespace();
                assert_eq!(metrics.next(), Some(mat.as_str()));
                let mut val = |prefix: &str| metrics.next().unwrap().strip_prefix(prefix).unwrap();
                let rounds = val("rounds=");
                let gpu = val("gpu_s=");
                let cpu = val("verify_s=");
                let entries = val("entries=");
                assert_eq!(entries.parse::<u64>().unwrap(), 32 * choose(64, n as u64));
                assert!(gpu.parse::<f64>().unwrap() > 0. && cpu.parse::<f64>().unwrap() > 0.);
                jobs.push_str(&format!(
                    "{mat},lane{lane},{threads},{rounds},{gpu},{cpu},{entries}\n"
                ));
                let mut longest = 0;
                for side in ["w", "b"] {
                    let row = data.next().unwrap();
                    let v: Vec<_> = row.split(',').collect();
                    assert_eq!(v.len(), 8);
                    assert_eq!(v[0], mat);
                    assert_eq!(v[1], side);
                    assert_eq!(
                        v[2..5]
                            .iter()
                            .map(|x| x.parse::<u64>().unwrap())
                            .sum::<u64>(),
                        64 * choose(63, n as u64)
                    );
                    let depth = v[5].parse::<u32>().unwrap();
                    longest = longest.max(depth);
                    assert_eq!(v[6], if depth % 2 == 0 { "win" } else { "loss" });
                    let pv = traces.next().unwrap();
                    assert!(pv.starts_with(&format!(
                        "{mat}\t{side}\t{}\t{mat} unclocked={} plies={depth} ",
                        v[7], v[6]
                    )));
                    assert_eq!(
                        pv.split('\t').nth(3).unwrap().split_whitespace().count(),
                        4 + depth as usize
                    );
                    if (2..=4).contains(&n) && (!partial || n < 4) {
                        assert_eq!(
                            known.get(&format!("{mat},{side}")).unwrap(),
                            &v[2..6].join(",")
                        );
                    }
                }
                assert_eq!(rounds.parse::<u32>().unwrap(), longest + 2);
            }
            assert!(data.next().is_none() && traces.next().is_none() && timings.next().is_none());
            rows.push_str(&csv);
            lines.push_str(&tsv);
            count += 1;
        }
    }
    if !partial {
        assert_eq!(count, 25);
    }
    let dir = Path::new("bench/seven/results");
    fs::create_dir_all(dir).unwrap();
    for (name, s) in [
        ("results.csv", rows),
        ("jobs.csv", jobs),
        ("lines.tsv", lines),
        ("tables.sha256", hashes),
    ] {
        fs::write(dir.join(name), s).unwrap();
    }
    println!("verified families {count}");
}
