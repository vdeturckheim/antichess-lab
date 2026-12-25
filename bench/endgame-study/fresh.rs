// Merge certified unclocked Atlas rows with the two sets of clock experiments.
// rustc --edition=2021 -O bench/endgame-study/fresh.rs -o build/fresh
// build/fresh CENSUS_DIR CLOCK_DIR EXTRA_DIR SUBSETS.csv
use std::{
    collections::{BTreeMap as Map, BTreeSet as Set},
    env, fs,
    path::Path,
};

fn read(d: &Path, name: &str) -> String {
    fs::read_to_string(d.join(name)).unwrap()
}
fn n(s: &str) -> u64 {
    s.parse().unwrap()
}
fn capture_reaches(name: &str, child: &str) -> bool {
    name.char_indices()
        .filter(|(_, c)| *c != 'v')
        .any(|(i, _)| format!("{}{}", &name[..i], &name[i + 1..]) == child)
}
// Require every distinct removal of a material type. A repeated anchor
// may produce an extra projection. Count exactly the checks recorded,
// including duplicate projections but distinguishing their slots.
fn check_subsets(path: &str, measured: &Set<&str>) {
    let mut sizes = Map::new();
    for line in include_str!("../../data/pawnless-4.csv").lines().skip(1) {
        let r: Vec<_> = line.split(',').collect();
        *sizes.entry(r[0]).or_insert(0) += n(r[2]) + n(r[3]) + n(r[4]);
    }
    let mut need = Set::new();
    for &name in measured {
        for (i, c) in name.char_indices().filter(|(_, c)| *c != 'v') {
            let reduced = format!("{}{}", &name[..i], &name[i + c.len_utf8()..]);
            let (a, b) = reduced.split_once('v').unwrap();
            if a.is_empty() || b.is_empty() {
                continue;
            }
            let child = if sizes.contains_key(reduced.as_str()) {
                reduced
            } else {
                format!("{b}v{a}")
            };
            assert!(sizes.contains_key(child.as_str()));
            need.insert((name.to_owned(), child));
        }
    }
    let mut seen = Set::new();
    let mut slots = Set::new();
    let mut comparisons = 0;
    let data = fs::read_to_string(path).unwrap();
    for line in data.lines().skip(1) {
        let r: Vec<_> = line.split(',').collect();
        let key = (r[0].to_owned(), r[2].to_owned());
        assert!(need.contains(&key));
        seen.insert(key);
        assert!(slots.insert((r[0], n(r[1]))) && n(r[1]) < 5);
        assert_eq!(n(r[3]), sizes[r[2]]);
        comparisons += n(r[3]);
    }
    assert_eq!(need, seen);
    eprintln!(
        "Atlas 2 distinct={} projections={} comparisons={comparisons}",
        need.len(),
        slots.len()
    );
}
#[derive(Default, Copy, Clone)]
struct Changes {
    drawn: [u64; 2],
    hidden: u64,
    slower: u64,
    must: u64,
    tie: u64,
    max: u64,
    extra: u64,
}
impl Changes {
    fn add(&mut self, b: Self) {
        for j in 0..2 {
            self.drawn[j] += b.drawn[j];
        }
        self.hidden += b.hidden;
        self.slower += b.slower;
        self.must += b.must;
        self.tie += b.tie;
        self.max = self.max.max(b.max);
        self.extra = self.extra.max(b.extra);
    }
    fn delta(&self) -> u64 {
        self.drawn.iter().sum()
    }
}
fn main() {
    let args: Vec<_> = env::args().collect();
    let census = Path::new(&args[1]);
    let dirs = [Path::new(&args[2]), Path::new(&args[3])];
    let partial = args.get(4).is_some_and(|x| x == "partial");
    let hashes = read(census, "tables.sha256");
    let hashes: Map<_, _> = hashes
        .lines()
        .map(|line| {
            let (hash, file) = line.split_once("  ").unwrap();
            assert_eq!(hash.len(), 64);
            (file.strip_suffix(".i16").unwrap(), hash)
        })
        .collect();
    let results = read(census, "results.csv");
    let mut rows = Map::new();
    for line in results.lines().skip(1) {
        let r: Vec<_> = line.split(',').collect();
        assert!(rows.insert((r[0], r[1]), r).is_none());
    }
    let names: Set<_> = include_str!("../five/classes.txt").lines().collect();
    assert_eq!(names.len(), 875);
    assert_eq!(rows.len(), 2 * hashes.len());
    if !partial {
        assert_eq!(hashes.len(), 875);
    }
    let mut checked = 0;
    let mut counts = [0u64; 3];
    let mut sum = Changes::default();
    let mut critical = 0;
    let mut computed = 0;
    let mut measured = Set::new();
    let mut affected = 0;
    let mut after = 0;
    println!("material,turn,method,wins,draws,losses,clocked_max_dtm,wins_drawn,losses_drawn,hidden_after_reset,slower,must_deviate,tie_sensitive,max_extra_plies");
    for name in names {
        if !hashes.contains_key(name) {
            assert!(partial);
            continue;
        }
        let high = ["w", "b"]
            .iter()
            .any(|turn| n(rows[&(name, *turn)][5]) >= 100);
        let hits: Vec<_> = dirs
            .iter()
            .map(|p| p.join("results"))
            .filter(|d| d.join(format!("{name}.csv")).exists())
            .collect();
        if hits.is_empty() && high && partial {
            continue;
        }
        assert!(hits.len() <= 1);
        assert!(
            !high || !hits.is_empty(),
            "missing critical result for {name}"
        );
        let raw_clock = if let Some(d) = hits.first() {
            let hash = read(d, &format!("{name}.sha256"));
            assert_eq!(hash.trim(), hashes[name], "hash mismatch in {name}");
            let raw = read(d, &format!("{name}.raw"));
            let lines: Vec<_> = raw.lines().collect();
            assert_eq!(lines.len(), 2);
            for (row, turn) in lines.iter().zip(["w", "b"]) {
                assert_eq!(row.split(',').collect::<Vec<_>>(), rows[&(name, turn)]);
            }
            computed += 1;
            measured.insert(name);
            read(d, &format!("{name}.csv"))
        } else {
            String::new()
        };
        let mut fresh = Map::new();
        for line in raw_clock.lines().skip(1) {
            let r: Vec<_> = line.split(',').collect();
            assert_eq!(r[0], name);
            if n(r[3]) == 0 {
                assert!(fresh.insert((r[1], r[2]), r).is_none());
            }
        }
        assert_eq!(fresh.len(), hits.len() * 4);
        let mut class = Changes::default();
        for turn in ["w", "b"] {
            let r = &rows[&(name, turn)];
            let mut c = Changes::default();
            let mut method = "bound";
            if hits.is_empty() {
                c.max = n(r[5]);
            } else {
                method = "dp";
                for (i, result) in ["win", "loss"].iter().enumerate() {
                    let a = &fresh[&(turn, *result)];
                    assert_eq!(n(a[4]), n(r[2 + 2 * i]));
                    let mut u = Changes {
                        hidden: n(a[6]),
                        slower: n(a[7]),
                        must: n(a[8]),
                        tie: n(a[9]),
                        max: n(a[10]),
                        extra: n(a[11]),
                        ..Default::default()
                    };
                    u.drawn[i] = n(a[5]);
                    assert!(
                        u.hidden <= u.delta()
                            && u.slower <= u.must
                            && u.delta() + u.must + u.tie <= n(a[4])
                    );
                    if u.hidden > 0 {
                        assert!(capture_reaches(name, "NBKvK") || capture_reaches(name, "NKKvK"));
                    }
                    if n(r[5]) < 100 {
                        assert_eq!(u.delta() + u.tie + u.must, 0);
                    }
                    c.add(u);
                }
            }
            let w = n(r[2]) - c.drawn[0];
            let d = n(r[3]) + c.delta();
            let l = n(r[4]) - c.drawn[1];
            counts[0] += w;
            counts[1] += d;
            counts[2] += l;
            class.add(c);
            println!(
                "{name},{turn},{method},{w},{d},{l},{},{},{},{},{},{},{},{}",
                c.max, c.drawn[0], c.drawn[1], c.hidden, c.slower, c.must, c.tie, c.extra
            );
        }
        checked += 1;
        if high {
            critical += 1;
        }
        if class.delta() > 0 {
            affected += 1;
        }
        if class.hidden > 0 {
            after += 1;
        }
        sum.add(class);
    }
    if !partial {
        assert_eq!(counts.iter().sum::<u64>(), 714798000000);
        check_subsets(&args[4], &measured);
    }
    eprintln!("classes={checked} computed={computed} critical={critical} affected={affected} after_reset={after} wins={} draws={} losses={} max_dtm={} wins_drawn={} losses_drawn={} hidden={} slower={} must={} tie={} max_extra={}",counts[0],counts[1],counts[2],sum.max,sum.drawn[0],sum.drawn[1],sum.hidden,sum.slower,sum.must,sum.tie,sum.extra);
}
