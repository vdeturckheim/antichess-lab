// Read only complete, balanced runs. Trial zero warms both arenas.
use std::{collections::BTreeMap, env, fs, path::Path};
type Runs = BTreeMap<String, Vec<Vec<f64>>>;
fn read(path: &Path, modes: &[&str], threads: usize, n: usize, trials: usize) -> Runs {
    let mut runs = Runs::new();
    let csv = fs::read_to_string(path).unwrap();
    assert_eq!(
        csv.lines().next(),
        Some("material,trial,slot,mode,threads,us")
    );
    for line in csv.lines().skip(1) {
        let f: Vec<_> = line.split(',').collect();
        assert_eq!(f.len(), 6);
        let trial = f[1].parse::<usize>().unwrap();
        let slot = f[2].parse::<usize>().unwrap();
        assert!(slot < modes.len());
        let index = (trial + slot) % modes.len();
        assert_eq!(f[3], modes[index]);
        assert_eq!(f[4].parse::<usize>().unwrap(), threads);
        let r = runs
            .entry(f[0].into())
            .or_insert_with(|| vec![vec![]; modes.len()]);
        assert_eq!(r[index].len(), trial);
        let us = f[5].parse::<f64>().unwrap();
        assert!(us > 0.);
        r[index].push(us);
    }
    assert_eq!(runs.len(), n);
    for row in runs.values_mut().flatten() {
        assert_eq!(row.len(), trials + 1);
        row.remove(0);
    }
    runs
}
fn median(a: &[f64]) -> f64 {
    let mut b = a.to_vec();
    b.sort_by(f64::total_cmp);
    (b[(b.len() - 1) / 2] + b[b.len() / 2]) / 2.
}
fn main() {
    let arg = env::args().nth(1).expect("results directory");
    let dir = Path::new(&arg);
    let mut tune = Runs::new();
    for threads in [10, 15, 20] {
        tune = read(
            &dir.join(format!("tune{threads}.csv")),
            &["cpu", "simd"],
            threads,
            5,
            4,
        );
        for i in 0..2 {
            let ms = tune.values().map(|v| v[i].iter().sum::<f64>()).sum::<f64>() / 4000.;
            println!(
                "{threads} threads {} tuning mean total {ms:.3} ms",
                ["cpu", "simd"][i]
            );
        }
    }
    let full = read(&dir.join("full10.csv"), &["cpu", "gpu"], 10, 295, 4);
    let extra = read(&dir.join("control20.csv"), &["cpu"], 20, 295, 1);
    assert!(tune.keys().all(|k| full.contains_key(k)));
    let mut by_material = String::from("material,cpu10_us,gpu_us,cpu20_us,speedup\n");
    for (k, r) in &full {
        let (cpu, gpu) = (median(&r[0]), median(&r[1]));
        by_material += &format!("{k},{cpu},{gpu},{},{:.4}\n", extra[k][0][0], cpu / gpu);
    }
    fs::write(dir.join("summary.csv"), by_material).unwrap();
    for group in ["all", "held-out", "3v1", "2v2"] {
        let mut ratios = vec![];
        let (mut cpu, mut gpu, mut control) = (0., 0., 0.);
        let mut totals = [[0.; 4]; 2];
        let mut wins = 0;
        for (k, r) in &full {
            if (group == "held-out" && tune.contains_key(k))
                || (group == "3v1" && k.as_bytes()[2] == b'v')
                || (group == "2v2" && k.as_bytes()[2] != b'v')
            {
                continue;
            }
            let (a, b) = (median(&r[0]), median(&r[1]));
            ratios.push(a / b);
            cpu += a;
            gpu += b;
            control += extra[k][0][0];
            wins += usize::from(b < a);
            for i in 0..2 {
                for j in 0..4 {
                    totals[i][j] += r[i][j] / 1e6;
                }
            }
        }
        ratios.sort_by(f64::total_cmp);
        println!("{group} {} classes, {wins} GPU wins. CPU {:.3} s GPU {:.3} s ({:.3}x) control {:.3} s. Per-class speedup min {:.2} median {:.2} max {:.2}",ratios.len(),cpu/1e6,gpu/1e6,cpu/gpu,control/1e6,ratios[0],median(&ratios),ratios.last().unwrap());
        if group == "all" {
            println!("Trial totals in seconds (CPU, GPU) {totals:.3?}");
        }
    }
}
