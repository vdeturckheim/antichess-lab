// Reconcile every row with the original Atlas 2 WDL census.
// rustc --edition=2021 -O aggregate.rs -o aggregate
use std::{collections::BTreeMap, env, fs};
#[derive(Default, Clone, Copy)]
struct Values {
    decisive: u64,
    drawn: u64,
    slower: u64,
    switch: u64,
    tie: u64,
    extra: u64,
}
impl Values {
    fn add(&mut self, v: Self) {
        self.decisive += v.decisive;
        self.drawn += v.drawn;
        self.slower += v.slower;
        self.switch += v.switch;
        self.tie += v.tie;
        self.extra = self.extra.max(v.extra);
    }
    fn check(&self, prev: Self) {
        assert!(self.slower <= self.switch);
        assert!(self.drawn + self.switch + self.tie <= self.decisive);
        assert_eq!(self.slower == 0, self.extra == 0);
        // A clock one ply closer to the draw cannot help the winning side.
        assert!(prev.drawn <= self.drawn);
        assert!(prev.drawn + prev.slower <= self.drawn + self.slower);
        assert!(prev.drawn + prev.switch <= self.drawn + self.switch);
        assert!(prev.drawn + prev.switch + prev.tie <= self.drawn + self.switch + self.tie);
    }
}
fn main() {
    let args: Vec<_> = env::args().collect();
    let base = fs::read_to_string(&args[1]).unwrap();
    let clocks = fs::read_to_string(&args[2]).unwrap();
    let mut data = BTreeMap::new();
    let parse = |v: &str| v.parse::<u64>().unwrap();
    for line in clocks.lines().skip(1) {
        let row: Vec<_> = line.split(',').collect();
        assert_eq!(row.len(), 11);
        let h = parse(row[3]) as usize;
        assert!(h < 100);
        let v = Values {
            decisive: parse(row[4]),
            drawn: parse(row[5]),
            slower: parse(row[6]),
            switch: parse(row[7]),
            tie: parse(row[8]),
            extra: parse(row[9]),
        };
        assert_eq!(row[10].is_empty(), v.slower == 0);
        if v.slower > 0 {
            let fen: Vec<_> = row[10].split(' ').collect();
            assert_eq!(fen.len(), 6);
            assert_eq!(fen[1], row[1]);
            assert_eq!(fen[4], row[3]);
        }
        assert!(data.insert((row[0], row[1], row[2], h), v).is_none());
    }
    let mut sums = [[Values::default(); 100]; 2];
    let mut count = 0;
    for line in base.lines().skip(1) {
        let row: Vec<_> = line.split(',').collect();
        for (i, (result, col)) in [("win", 2), ("loss", 4)].iter().enumerate() {
            let mut prev = Values::default();
            for h in 0..100 {
                let v = data.remove(&(row[0], row[1], *result, h)).unwrap();
                v.check(prev);
                assert_eq!(v.decisive, parse(row[*col]));
                sums[i][h].add(v);
                prev = v;
            }
        }
        count += 1;
    }
    assert_eq!(count, 590);
    assert!(data.is_empty());
    println!("halfmove_clock,unclocked_wins_drawn,unclocked_losses_drawn,total_drawn,slower,must_deviate,tie_sensitive,max_extra_plies");
    for h in 0..100 {
        let w = sums[0][h];
        let l = sums[1][h];
        let mut total = w;
        total.add(l);
        assert_eq!(w.decisive, 3301635398);
        assert_eq!(l.decisive, 2041076786);
        println!(
            "{h},{},{},{},{},{},{},{}",
            w.drawn, l.drawn, total.drawn, total.slower, total.switch, total.tie, total.extra
        );
    }
}
