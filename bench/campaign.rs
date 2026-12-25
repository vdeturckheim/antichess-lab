// Standalone. rustc --edition=2021 -O bench/campaign.rs -o build/report
use std::{
    collections::{BTreeMap as Map, BTreeSet as Set},
    env, fs,
    path::Path,
};
#[derive(Clone)]
struct Trial {
    ms: f64,
    proofs: Vec<u8>,
    hits: u64,
}
#[derive(Default)]
struct Row {
    ms: f64,
    cpu_ms: f64,
    solved: usize,
    stable: usize,
    extra: usize,
    missed: usize,
    hits: u64,
    batches: usize,
}
fn median(mut a: [f64; 3]) -> f64 {
    a.sort_by(f64::total_cmp);
    a[1]
}
fn grid(dir: &Path) {
    let mut rows = vec![];
    for file in fs::read_dir(dir).unwrap() {
        let p = file.unwrap().path();
        if !p
            .file_name()
            .unwrap()
            .to_str()
            .unwrap()
            .starts_with("grid-")
            || p.extension().and_then(|x| x.to_str()) != Some("csv")
        {
            continue;
        }
        let data = fs::read_to_string(&p).unwrap();
        let lines: Vec<Vec<_>> = data.lines().map(|l| l.split(',').collect()).collect();
        assert_eq!(lines.len(), 19);
        for i in 0..6 {
            let times = [1 + i, 7 + i, 13 + i].map(|j| {
                let r = &lines[j];
                assert_eq!(r[5].parse::<usize>().unwrap(), j);
                match r[6] {
                    "W" => {
                        assert_ne!(r[11], "0");
                        r[7].parse::<f64>().unwrap()
                    }
                    "?" => f64::INFINITY,
                    _ => panic!("contradiction"),
                }
            });
            let ms = if times.iter().all(|x| x.is_finite()) {
                median(times)
            } else {
                f64::INFINITY
            };
            rows.push(format!("{},{},{:.4}", lines[0][..5].join(","), i + 1, ms));
        }
    }
    rows.sort();
    println!("backend,width,rounds,spread,trim,position,ms");
    for r in rows {
        println!("{r}")
    }
}
fn main() {
    let args: Vec<_> = env::args().collect();
    let dir = Path::new(&args[1]);
    if args.get(2).map(String::as_str) == Some("grid") {
        return grid(dir);
    }
    let mut summary: Map<(String, u32, String), Row> = Map::new();
    let mut known = Map::new();
    let mut all = Set::new();
    let mut sets: Map<(String, u32), Set<String>> = Map::new();
    for f in fs::read_dir(dir).unwrap() {
        let p = f.unwrap().path();
        if p.extension().and_then(|x| x.to_str()) != Some("csv") {
            continue;
        }
        let name = p.file_stem().unwrap().to_str().unwrap();
        if name.starts_with("grid-") {
            continue;
        }
        let fields: Vec<_> = name.split('-').collect();
        let (stage, seed, slots, n) = match fields.as_slice() {
            [size, budget] => (*size, "input", *budget, size.parse::<usize>().unwrap()),
            [phase, sample, budget] => (*phase, *sample, *budget, 400),
            _ => panic!("unexpected {name}"),
        };
        let slots = slots.parse::<u32>().unwrap();
        let input = fs::read_to_string(dir.join(format!("{seed}.tsv"))).unwrap();
        let fen: Vec<_> = input
            .lines()
            .take(n)
            .map(|l| l.split_once('\t').unwrap().1)
            .collect();
        assert_eq!(fen.len(), n);
        all.extend(fen.iter().map(|s| s.to_string()));
        assert!(sets
            .entry((stage.into(), slots))
            .or_default()
            .insert(seed.into()));
        let csv = fs::read_to_string(&p).unwrap();
        let mut rows: Map<&str, Vec<Trial>> = Map::new();
        for line in csv.lines().skip(1) {
            let r: Vec<_> = line.split(',').collect();
            assert_eq!(r.len(), 10);
            assert_eq!(r[0].parse::<u32>().unwrap(), slots);
            assert_eq!(r[1], "20");
            let item = rows.entry(r[3]).or_default();
            assert_eq!(r[2].parse::<usize>().unwrap(), item.len());
            let proofs = r[8].as_bytes();
            assert_eq!(proofs.len(), n);
            assert_eq!(
                proofs.iter().filter(|&&v| v != b'?').count(),
                r[4].parse().unwrap()
            );
            for (i, &v) in proofs.iter().enumerate() {
                if v == b'?' {
                    continue;
                }
                assert!(matches!(v, b'W' | b'L'));
                let answer = known.entry(fen[i].to_string()).or_insert(v);
                assert_eq!(*answer, v, "conflicting proofs for {} in {name}", fen[i]);
            }
            let ms = r[5].parse::<f64>().unwrap();
            assert!(ms > 0. && ms.is_finite());
            item.push(Trial {
                ms,
                proofs: proofs.to_vec(),
                hits: r[7].parse().unwrap(),
            });
        }
        let cpu = &rows["cpu"];
        for (&mode, r) in &rows {
            assert_eq!(r.len(), 4);
            let row = summary
                .entry((stage.into(), slots, mode.into()))
                .or_default();
            row.batches += 1;
            row.ms += median([1, 2, 3].map(|i| r[i].ms));
            row.cpu_ms += median([1, 2, 3].map(|i| cpu[i].ms));
            row.stable += (0..n)
                .filter(|&k| r[1..].iter().all(|t| t.proofs[k] != b'?'))
                .count();
            for j in 1..=3 {
                row.hits += r[j].hits;
                for (&x, &y) in r[j].proofs.iter().zip(&cpu[j].proofs) {
                    row.solved += usize::from(x != b'?');
                    row.extra += usize::from(x != b'?' && y == b'?');
                    row.missed += usize::from(x == b'?' && y != b'?');
                }
            }
        }
    }
    eprintln!(
        "{} distinct FENs, {} with a verified result in any run",
        all.len(),
        known.len()
    );
    println!("stage,slots,mode,batches,ms,speedup,verified,stable,extra,missed,hits");
    for ((stage, slots, mode), row) in summary {
        assert_eq!(row.batches, sets[&(stage.clone(), slots)].len());
        let n = row.batches as f64;
        println!(
            "{stage},{slots},{mode},{},{:.3},{:.4},{:.3},{:.3},{:.3},{:.3},{:.1}",
            row.batches,
            row.ms / n,
            row.cpu_ms / row.ms,
            row.solved as f64 / (3. * n),
            row.stable as f64 / n,
            row.extra as f64 / (3. * n),
            row.missed as f64 / (3. * n),
            row.hits as f64 / (3. * n)
        );
    }
}
