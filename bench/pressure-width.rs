// rustc --edition 2021 -O bench/pressure-width.rs -o build/width-report
use std::{collections::BTreeMap as Map, env, fs};

fn main() {
    let text = fs::read_to_string(env::args().nth(1).unwrap()).unwrap();
    let mut data: Map<(&str, usize), Map<usize, Vec<[f64; 4]>>> = Map::new();
    for line in text.lines().skip(1) {
        let r: Vec<_> = line.split(',').collect();
        assert_eq!(r.len(), 13);
        let parse = |i: usize| r[i].parse::<usize>().unwrap();
        let v = data
            .entry((r[0], parse(1)))
            .or_default()
            .entry(parse(3))
            .or_default();
        assert_eq!(parse(2), v.len() + 1);
        let ms = if parse(6) > 0 {
            r[8].parse::<f64>().unwrap() / 1000.
        } else {
            f64::INFINITY
        };
        v.push([ms, parse(4) as f64, parse(10) as f64, parse(12) as f64]);
    }
    println!("mode,width,position,ms,expanded,rounds,leaves,leaves_per_round");
    for ((mode, width), suite) in data {
        assert_eq!(suite.len(), 6);
        let mut total = [0.; 4];
        for i in 1..=7 {
            let a = if i == 7 {
                total
            } else {
                let mut trials = suite[&i].clone();
                assert_eq!(trials.len(), 3);
                trials.sort_by(|a, b| a[0].total_cmp(&b[0]));
                let mut median = trials[1];
                if !trials[2][0].is_finite() {
                    median[0] = f64::INFINITY;
                }
                for j in 0..4 {
                    total[j] += median[j];
                }
                median
            };
            let label = if i == 7 { "sum".into() } else { i.to_string() };
            println!(
                "{mode},{width},{label},{:.3},{},{},{},{:.2}",
                a[0],
                a[1],
                a[2],
                a[3],
                a[3] / a[2]
            );
        }
    }
}
