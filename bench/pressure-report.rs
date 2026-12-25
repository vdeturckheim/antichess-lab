// rustc --edition 2021 -O bench/pressure-report.rs -o build/pressure-report
use std::{collections::BTreeMap as Map, env, fs};
#[derive(Default)]
struct Samples {
    us: Vec<f64>,
    wins: usize,
}
fn median(mut v: Vec<f64>) -> f64 {
    v.sort_by(f64::total_cmp);
    (v[(v.len() - 1) / 2] + v[v.len() / 2]) / 2.0
}
fn main() {
    let input = fs::read_to_string(env::args().nth(1).unwrap()).unwrap();
    let mut outcomes = Map::new();
    let mut data: Map<(&str, &str, usize), Map<usize, Samples>> = Map::new();
    for l in input.lines().skip(1) {
        let r: Vec<_> = l.split(',').collect();
        assert_eq!(r.len(), 12);
        let n = r[4].parse::<usize>().unwrap();
        let sample = data
            .entry((r[0], r[1], r[2].parse::<usize>().unwrap()))
            .or_default()
            .entry(n)
            .or_default();
        assert_eq!(r[3].parse::<usize>().unwrap(), sample.us.len() + 1);
        let us = r[10].parse::<f64>().unwrap();
        assert!(us > 0. && us.is_finite());
        sample.us.push(us);
        assert_eq!(r[5] == "unknown", r[8] == "0");
        let suite = if r[0] == "ladder" { "ladder" } else { "fresh" };
        if r[5] != "unknown" {
            assert!(matches!(r[5], "win" | "loss"));
            assert_eq!(*outcomes.entry((suite, n)).or_insert(r[5]), r[5]);
            sample.wins += 1;
        }
    }
    println!("dataset,backend,width,stable,common,faster,common_baseline_ms,common_ms,median_paired_speedup,all_ms");
    for (&(dataset, backend, width), runs) in &data {
        let ladder = dataset == "ladder";
        let baseline = &data[&(if ladder { "ladder" } else { "fresh" }, "dfpn", 1)];
        let repeats = if ladder { 5 } else { 3 };
        let size = if ladder { 6 } else { 80 };
        assert_eq!(runs.len(), size);
        let (mut stable, mut faster) = (0, 0);
        let (mut base, mut sum, mut all) = (0., 0., 0.);
        let mut ratios = Vec::new();
        for i in 1..=size {
            let a = &baseline[&i];
            let b = &runs[&i];
            assert_eq!(b.us.len(), repeats);
            let y = median(b.us.clone());
            all += y;
            if b.wins != repeats {
                continue;
            }
            stable += 1;
            if a.wins != repeats {
                continue;
            }
            let x = median(a.us.clone());
            if y < x {
                faster += 1;
            }
            base += x;
            sum += y;
            ratios.push(x / y);
        }
        println!(
            "{dataset},{backend},{width},{stable},{},{faster},{:.3},{:.3},{:.3},{:.3}",
            ratios.len(),
            base / 1000.,
            sum / 1000.,
            median(ratios),
            all / 1000.
        );
    }
}
