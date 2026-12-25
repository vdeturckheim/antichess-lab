use std::{collections::BTreeSet, env, fs, path::Path};
fn main() {
    let args: Vec<_> = env::args().collect();
    let root = Path::new("build/census");
    let dst = Path::new(&args[1]);
    fs::create_dir_all(dst).unwrap();
    let names: BTreeSet<_> = include_str!("classes.txt").lines().collect();
    assert_eq!(names.len(), 875);
    let mut counts = [0u64; 3];
    let mut n = 0;
    let mut results = "material,turn,wins,draws,losses,max_plies,example_result,fen\n".to_string();
    let mut hashes = String::new();
    let mut jobs =
        "material,lane,method,threads,rounds,checked,gpu_s,cpu_verify_s,edges\n".to_string();
    let mut longest = (0, "");
    for name in names {
        let (w, b) = name.split_once('v').unwrap();
        assert_eq!(w.len() + b.len(), 5);
        assert!(w.len() > b.len() && !b.is_empty());
        let mut size = 64u64 * 63 * 62 * 61 * 60;
        for side in [w, b] {
            let mut last = 0;
            for (i, c) in side.char_indices() {
                let pos = "NBRQK".find(c).unwrap();
                assert!(last <= pos);
                last = pos;
                size /= 1 + side[..i].matches(c).count() as u64;
            }
        }
        let done = root.join("done").join(name);
        if !done.exists() && args.get(2).is_some_and(|v| v == "partial") {
            continue;
        }
        let label = fs::read_to_string(done).unwrap();
        let folder = root.join(label.trim());
        let read =
            |suffix: &str| fs::read_to_string(folder.join(format!("{name}.{suffix}"))).unwrap();
        let csv = read("csv");
        let hash = read("sha256");
        let log = read("log");
        assert_eq!(csv.lines().count(), 2);
        for (turn, row) in ["w", "b"].into_iter().zip(csv.lines()) {
            let v: Vec<_> = row.split(',').collect();
            assert_eq!(v.len(), 8);
            assert_eq!(v[0], name);
            assert_eq!(v[1], turn);
            let ns = [2, 3, 4].map(|j| v[j].parse::<u64>().unwrap());
            assert_eq!(ns.iter().sum::<u64>(), size);
            for i in 0..3 {
                counts[i] += ns[i];
            }
            let depth = v[5].parse::<u32>().unwrap();
            assert_eq!(v[6], if depth % 2 == 0 { "win" } else { "loss" });
            assert_eq!(v[7].split_whitespace().nth(1), Some(turn));
            if depth > longest.0 {
                longest = (depth, name);
            }
        }
        let (digest, file) = hash.trim().split_once("  ").unwrap();
        assert_eq!(file, format!("{name}.i16"));
        assert!(digest.len() == 64 && digest.chars().all(|c| c.is_ascii_hexdigit()));
        let mut it = log.split_whitespace();
        let method = it.next().unwrap();
        let threads = it.next().unwrap().parse::<usize>().unwrap();
        assert_eq!(it.next(), Some(name));
        let field = |key: &str| log.split_whitespace().find_map(|s| s.strip_prefix(key));
        let rounds = field("rounds=").unwrap();
        let checked = field("checked=").unwrap();
        let gpu = field("gpu_s=").unwrap();
        let cpu = field("cpu_verify_s=").unwrap();
        let edges = field("edges=").unwrap_or("");
        assert!(checked.parse::<u64>().unwrap() > 0);
        for t in [cpu, gpu] {
            assert!(t.parse::<f64>().unwrap() > 0.);
        }
        jobs.push_str(&format!(
            "{name},{},{method},{threads},{rounds},{checked},{gpu},{cpu},{edges}\n",
            label.trim()
        ));
        results.push_str(&csv);
        hashes.push_str(&hash);
        n += 1;
    }
    if n == 875 {
        assert_eq!(counts.iter().sum::<u64>(), 2 * 7624512 * 15 * 3125);
    }
    println!(
        "classes={n} wins={} draws={} losses={} max={} {}",
        counts[0], counts[1], counts[2], longest.0, longest.1
    );
    for (name, s) in [
        ("results.csv", results),
        ("tables.sha256", hashes),
        ("jobs.csv", jobs),
    ] {
        fs::write(dst.join(name), s).unwrap();
    }
}
