// Cross-check five-piece totals, monotonicity and all supplied decision rows.
use std::{collections::BTreeMap as Map, env, fs};
#[derive(Default, Clone, Copy)]
struct Counts {
    decisive: u64,
    drawn: u64,
    hidden: u64,
    slower: u64,
    must: u64,
    tie: u64,
    max: u64,
    extra: u64,
}
impl Counts {
    fn add(&mut self, b: Counts) {
        self.decisive += b.decisive;
        self.drawn += b.drawn;
        self.hidden += b.hidden;
        self.slower += b.slower;
        self.must += b.must;
        self.tie += b.tie;
        self.max = self.max.max(b.max);
        self.extra = self.extra.max(b.extra);
    }
    fn check(&self, prev: Counts) {
        assert!(self.hidden <= self.drawn);
        assert!(self.slower <= self.must);
        assert!(self.drawn + self.must + self.tie <= self.decisive);
        assert_eq!(self.extra == 0, self.slower == 0);
        assert!(prev.drawn <= self.drawn);
        assert!(prev.drawn - prev.hidden <= self.drawn - self.hidden);
        assert!(prev.drawn + prev.slower <= self.drawn + self.slower);
        assert!(prev.drawn + prev.must <= self.drawn + self.must);
        assert!(prev.drawn + prev.must + prev.tie <= self.drawn + self.must + self.tie);
    }
}
fn best(moves: impl Iterator<Item = i32>) -> i32 {
    let (mut win, mut loss, mut draw) = (i32::MAX, 0, false);
    for v in moves {
        match v.cmp(&0) {
            std::cmp::Ordering::Greater => win = win.min(v),
            std::cmp::Ordering::Equal => draw = true,
            std::cmp::Ordering::Less => loss = loss.min(v),
        }
    }
    if win < i32::MAX {
        win
    } else if draw {
        0
    } else {
        loss
    }
}
fn main() {
    let args: Vec<_> = env::args().collect();
    let wdl = fs::read_to_string(&args[1]).unwrap();
    let clocks = fs::read_to_string(&args[2]).unwrap();
    let decisions = fs::read_to_string(&args[3]).unwrap();
    let n = |s: &str| s.parse::<u64>().unwrap();
    let mut stats = Map::new();
    for l in clocks.lines().skip(1) {
        let r: Vec<_> = l.split(',').collect();
        assert_eq!(r.len(), 14);
        let h = n(r[3]);
        let c = Counts {
            decisive: n(r[4]),
            drawn: n(r[5]),
            hidden: n(r[6]),
            slower: n(r[7]),
            must: n(r[8]),
            tie: n(r[9]),
            max: n(r[10]),
            extra: n(r[11]),
        };
        assert_eq!(r[12].is_empty(), c.extra == 0);
        assert_eq!(r[13].is_empty(), c.hidden == 0);
        assert!(stats.insert((r[0], r[1], r[2], h), c).is_none());
    }
    let mut groups: Map<(&str, &str, &str, i32, i32), Map<&str, (i32, i32)>> = Map::new();
    for l in decisions.lines().skip(1) {
        let r: Vec<_> = l.split(',').collect();
        assert_eq!(r.len(), 9);
        let signed = |i: usize| r[i].parse::<i32>().unwrap();
        let group = groups
            .entry((r[0], r[1], r[2], signed(3), signed(4)))
            .or_default();
        assert!(group.insert(r[5], (signed(7), signed(8))).is_none());
    }
    for ((name, kind, fen, base, limited), moves) in &groups {
        assert_eq!(best(moves.values().map(|v| v.0)), *base);
        assert_eq!(best(moves.values().map(|v| v.1)), *limited);
        let fields: Vec<_> = fen.split(' ').collect();
        let h = n(fields[4]);
        let c = stats[&(*name, fields[1], if *base > 0 { "win" } else { "loss" }, h)];
        match *kind {
            "hidden" => {
                assert!(c.hidden > 0 && *limited == 0 && h == 0)
            }
            "slower" | "peak" => {
                assert_eq!(
                    limited.unsigned_abs() as u64,
                    base.unsigned_abs() as u64 + c.extra
                )
            }
            _ => panic!("unexpected decision type"),
        }
    }
    let mut classes: Map<&str, [Counts; 100]> = Map::new();
    let mut maxima = Map::new();
    for l in wdl.lines().skip(1) {
        let row: Vec<_> = l.split(',').collect();
        let a = classes.entry(row[0]).or_insert([Counts::default(); 100]);
        let m = maxima.entry(row[0]).or_insert(0);
        *m = n(row[5]).max(*m);
        for (goal, i) in [("win", 2), ("loss", 4)] {
            let mut prev = Counts::default();
            for h in 0..100 {
                let c = stats.remove(&(row[0], row[1], goal, h)).unwrap();
                c.check(prev);
                assert_eq!(c.decisive, n(row[i]));
                a[h as usize].add(c);
                prev = c;
            }
        }
    }
    assert!(stats.is_empty());
    println!("material,decisive,drawn,hidden_after_reset,slower,must_deviate,tie_sensitive,unclocked_max_dtm,fresh_max_dtm,fresh_max_extra,any_clock_max_extra,first_clock_reaching_max_extra");
    for (name, a) in classes {
        let peak = a.iter().map(|c| c.extra).max().unwrap();
        let first = a.iter().position(|c| c.extra == peak).unwrap();
        let c = a[0];
        println!(
            "{name},{},{},{},{},{},{},{},{},{},{peak},{first}",
            c.decisive, c.drawn, c.hidden, c.slower, c.must, c.tie, maxima[name], c.max, c.extra
        );
    }
    eprintln!("checked {} representative decisions", groups.len());
}
