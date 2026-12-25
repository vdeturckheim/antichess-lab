// rustc --edition 2021 -O bench/frontier/collect.rs -o build/frontier/collect
use std::{
    collections::BTreeMap,
    env, fs,
    io::{BufRead, BufReader},
    path::Path,
    process::Command,
};
fn lines(p: &Path) -> impl Iterator<Item = String> {
    BufReader::new(fs::File::open(p).unwrap())
        .lines()
        .map(Result::unwrap)
}
fn verify(fen: &str, p: &Path) -> (String, u64) {
    let r = Command::new("build/replay")
        .arg(fen)
        .arg(p)
        .output()
        .unwrap();
    assert!(
        r.status.success(),
        "{:?}: {}",
        p,
        String::from_utf8_lossy(&r.stderr)
    );
    let v = String::from_utf8(r.stdout).unwrap();
    let (o, n) = v.trim().split_once(',').unwrap();
    (o.into(), n.parse().unwrap())
}
fn main() {
    let a: Vec<_> = env::args().collect();
    assert!(a.len() >= 3);
    let base = Path::new("build/frontier");
    let out = base.join(&a[1]);
    fs::create_dir_all(&out).unwrap();
    let mut lines_out =
        String::from("key,method,result,nodes,expanded,stored,search_us,total_us\n");
    let mut roots = BTreeMap::new();
    for run in &a[2..] {
        let d = base.join(run);
        let mut rows = BTreeMap::new();
        let config = fs::read_to_string(d.join("settings")).unwrap();
        let fields: Vec<_> = config.split_whitespace().collect();
        let compact = fields[0].parse::<usize>().is_ok();
        if !compact {
            for i in 0..fields[3].parse::<usize>().unwrap() {
                let mut log = lines(&d.join(format!("{i}.log")));
                let mut cert = lines(&d.join(format!("{i}.jsonl")));
                for s in lines(&d.join(format!("{i}.tsv"))) {
                    let stats = log.next().unwrap();
                    let data: Vec<_> = stats
                        .split_whitespace()
                        .map(|v| v.split_once('=').unwrap().1)
                        .collect();
                    let json = cert.next().unwrap();
                    let n = data[2].parse::<u64>().unwrap();
                    assert_eq!(n == 0, json == r#"{"outcome":"unknown"}"#);
                    assert!(rows
                        .insert(
                            s,
                            (
                                json,
                                n,
                                format!("{},{},{},{}", data[0], data[1], data[3], data[4])
                            )
                        )
                        .is_none());
                }
                assert!(log.next().is_none() && cert.next().is_none());
            }
        }
        for (idx, s) in lines(&d.join("input.tsv")).enumerate() {
            let (key, fen) = s.split_once('\t').unwrap();
            assert!(key.chars().all(|v| v.is_ascii_alphanumeric()));
            let (json, n, metrics) = if compact {
                let file = d.join(format!("{}.csv", idx + 1));
                let v = fs::read_to_string(file).unwrap();
                let r: Vec<_> = v.trim().split(',').collect();
                let n = r[1].parse::<u64>().unwrap();
                let json = if n > 0 {
                    fs::read_to_string(d.join(format!("{}.json", idx + 1))).unwrap()
                } else {
                    String::new()
                };
                (
                    json,
                    n,
                    format!(
                        "{},{},{:.1},{:.1}",
                        r[2],
                        r[3],
                        r[6].parse::<f64>().unwrap() * 1e6,
                        r[7].parse::<f64>().unwrap() * 1e6
                    ),
                )
            } else {
                rows.remove(&s).unwrap()
            };
            let entry = roots.entry(key.to_owned()).or_insert((
                fen.to_owned(),
                String::from("unknown"),
                u64::MAX,
                vec![],
            ));
            assert_eq!(entry.0, fen);
            let mut label = "unknown".to_string();
            if n > 0 {
                let p = out.join(format!("{key}-{run}.json"));
                fs::write(&p, format!("{}\n", json.trim())).unwrap();
                let (result, count) = verify(fen, &p);
                assert_eq!(count, n);
                label = result;
                if entry.2 != u64::MAX {
                    assert_eq!(label, entry.1);
                }
                entry.1 = label.clone();
                entry.2 = entry.2.min(n);
                entry.3.push((n, p));
            }
            lines_out.push_str(&format!("{key},{run},{label},{n},{metrics}\n"));
        }
        assert!(rows.is_empty());
    }
    fs::write(out.join("trials.csv"), lines_out).unwrap();
    let mut table = String::from("key,result,best_input,pooled,positions\n");
    for (key, (fen, result, best, mut paths)) in roots {
        if paths.is_empty() {
            table.push_str(&format!("{key},unknown,0,0,0\n"));
            continue;
        }
        paths.sort();
        let r = Command::new(base.join("merge"))
            .arg(&fen)
            .args(paths.iter().map(|x| &x.1))
            .output()
            .unwrap();
        assert!(
            r.status.success(),
            "{} {}",
            key,
            String::from_utf8_lossy(&r.stderr)
        );
        let sizes = String::from_utf8(r.stderr).unwrap();
        let (distinct, new) = sizes.trim().split_once(',').unwrap();
        let size = new.parse::<u64>().unwrap();
        assert!(size <= best);
        let p = out.join(format!("{key}.json"));
        fs::write(&p, r.stdout).unwrap();
        let (label, n) = verify(&fen, &p);
        assert_eq!(label, result);
        assert_eq!(size, n);
        table.push_str(&format!("{key},{result},{best},{n},{distinct}\n"));
    }
    fs::write(out.join("results.csv"), table).unwrap();
}
