// rustc --edition=2021 bench/openings.rs -o build/openings
use std::{
    collections::{BTreeMap, BTreeSet},
    env, fs,
};
#[derive(Clone)]
struct Run {
    us: f64,
    expanded: f64,
    solved: bool,
    batches: f64,
    levels: f64,
    tasks: f64,
}
fn median(mut v: Vec<f64>) -> f64 {
    v.sort_by(f64::total_cmp);
    if v.is_empty() {
        return f64::NAN;
    }
    (v[v.len() / 2] + v[(v.len() - 1) / 2]) / 2.
}
fn main() {
    let input = fs::read_to_string(env::args().nth(1).expect("path to opening-sweep CSV")).unwrap();
    let mut suites = BTreeMap::<&str, BTreeMap<String, BTreeMap<&str, Vec<Run>>>>::new();
    let mut outcomes = BTreeMap::new();
    for line in input.lines().skip(1) {
        let f: Vec<_> = line.split(',').collect();
        assert_eq!(f.len(), 17);
        let solved = f[7] != "unknown";
        assert_eq!(solved, f[10] != "0");
        if solved {
            if let Some(prev) = outcomes.insert(f[6], f[7]) {
                assert_eq!(prev, f[7]);
            }
        }
        let trials = suites
            .entry(f[0])
            .or_default()
            .entry(format!("{}/{}", f[1], f[2]))
            .or_default()
            .entry(f[6])
            .or_default();
        assert_eq!(trials.len() + 1, f[5].parse().unwrap());
        let number = |i: usize| f[i].parse::<f64>().unwrap();
        trials.push(Run {
            us: number(12),
            expanded: number(8),
            solved,
            batches: number(14),
            levels: number(15),
            tasks: number(16),
        });
    }
    let selected: BTreeSet<_> = suites["census"]
        .values()
        .flat_map(|groups| groups.iter().filter(|(_, v)| v[0].solved).map(|(&p, _)| p))
        .collect();
    for (suite, groups) in &suites {
        let cpu = &groups["dfpn/1"];
        let base = if groups.contains_key("wave/4096") {
            "wave/4096"
        } else {
            "tickets/4096"
        };
        let reference = &groups[base];
        let reps = if *suite == "census" { 1 } else { 3 };
        assert_eq!(
            cpu.len(),
            match *suite {
                "census" => 400,
                "ladder" => 6,
                "followup" => selected.len(),
                _ => panic!(),
            }
        );
        println!("{suite} ({} positions x {reps})", cpu.len());
        for (name, by_pos) in groups {
            let mut solved = 0;
            let (mut added, mut lost) = (0, 0);
            let mut work_vs_base = vec![];
            let mut throughput = vec![];
            let (mut vs_cpu, mut vs_base, mut work) = (vec![], vec![], vec![]);
            let (mut tasks, mut batches, mut levels) = (0., 0., 0.);
            let time = |v: &[Run]| median(v.iter().map(|r| r.us).collect());
            let success = |v: &[Run]| v.iter().all(|r| r.solved);
            assert!(cpu.keys().eq(by_pos.keys()));
            for (&pos, trials) in by_pos {
                assert_eq!(trials.len(), reps);
                if *suite == "followup" {
                    assert!(selected.contains(pos));
                }
                for r in trials {
                    tasks += r.tasks;
                    batches += r.batches;
                    levels += r.levels;
                }
                added += usize::from(success(trials) && !success(&reference[pos]));
                lost += usize::from(!success(trials) && success(&reference[pos]));
                if !success(trials) {
                    continue;
                }
                solved += 1;
                if *suite == "ladder" {
                    println!("  {pos} {:.2} ms", time(trials) / 1000.);
                }
                if success(&cpu[pos]) {
                    vs_cpu.push(time(trials) / time(&cpu[pos]));
                    let expanded = |v: &[Run]| median(v.iter().map(|r| r.expanded).collect());
                    work.push(expanded(trials) / expanded(&cpu[pos]));
                    throughput.push(
                        expanded(trials) * time(&cpu[pos]) / (expanded(&cpu[pos]) * time(trials)),
                    );
                }
                if success(&reference[pos]) {
                    vs_base.push(time(&reference[pos]) / time(trials));
                    let expanded = |v: &[Run]| median(v.iter().map(|r| r.expanded).collect());
                    work_vs_base.push(expanded(trials) / expanded(&reference[pos]));
                }
            }
            let width = name.split('/').nth(1).unwrap().parse::<f64>().unwrap();
            let slots = if levels > 0. { levels } else { batches };
            let wins = vs_cpu.iter().filter(|&&x| x < 1.).count();
            println!("{name} solved {solved}, shared {} faster {wins}, median time / CPU {:.2}, expansions / CPU {:.2}, throughput / CPU {:.2}",vs_cpu.len(),median(vs_cpu),median(work),median(throughput));
            println!(
                "  vs {base}: +{added} -{lost}, {} common, speedup {:.2}, relative work {:.2}",
                vs_base.len(),
                median(vs_base),
                median(work_vs_base)
            );
            if name.starts_with("adaptive/") || name.starts_with("branches/") {
                println!(
                    "  mean assigned {:.2}, leaf assignments {:.2} per batch",
                    levels / batches,
                    tasks / batches
                );
            } else if slots > 0. {
                println!(
                    "  tasks per step {:.2}, slot use {:.2}%",
                    tasks / slots,
                    100. * tasks / (width * slots)
                );
            }
        }
    }
}
