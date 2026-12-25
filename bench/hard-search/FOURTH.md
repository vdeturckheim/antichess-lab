# What if Black leaves the recorded line?

Starting from **1.b4 c5**, **1.h3 Nh6** and **1.c3 e5**, we enumerated
every legal White second move and every legal Black response. This gives
41 parents and **837 distinct positions** with White to move. Captures
are compulsory, which leaves only 2.bxc5 after 1.b4 c5. Two CPU passes
verified 353 outcomes. The other 484 positions remain undecided here.
This is a sample of off-strategy coverage. The three opening evaluations
were known, and no first-discovery claim is made for any child.

| Start | Positions | White wins | Black wins | Unknown |
|---|---:|---:|---:|---:|
| 1.b4 c5 | 21 | 7 | 0 | 14 |
| 1.h3 Nh6 | 361 | 117 | 33 | 211 |
| 1.c3 e5 | 455 | 173 | 23 | 259 |
| All | 837 | 297 | 56 | 484 |

In **16** of those 41 parents at least two Black replies provably win.
The [public line after 1.c3 e5 2.Nf3](https://antichess.onrender.com/#pgn=c3_e5_Nf3)
shows 2...b5. We verified **seven** Black choices. Tree sizes start after
the Black move and count every occurrence of every node. A shorter tree
can have a longer worst-case line.

| Black move | Nodes | Certificate key |
|---|---:|---|
| 2...d5 | 101 | c2c3e7e5g1f3d7d5 |
| 2...b5 | 165 | c2c3e7e5g1f3b7b5 |
| 2...b6 | 187 | c2c3e7e5g1f3b7b6 |
| 2...a6 | 495 | c2c3e7e5g1f3a7a6 |
| 2...Qh4 | 1,832 | c2c3e7e5g1f3d8h4 |
| 2...a5 | 49,550 | c2c3e7e5g1f3a7a5 |
| 2...Nh6 | 57,926 | c2c3e7e5g1f3g8h6 |

## Interpreting the public display

For [1.h3 Nh6 2.f3](https://antichess.onrender.com/#pgn=h3_Nh6_f3)
the explorer offers 2...e6 with a score of #40. On 25 December 2026
its [2...g5 page](https://antichess.onrender.com/#pgn=h3_Nh6_f3_g5)
provided no continuations. The site's public `/content` response
showed “See Analysis” and “Black wins in #40” together. The same
number is shown at the parent. The display alone is ambiguous outside
the recorded solution. Our [White strategy](proofs/h3-g5.json.gz) starts
with 3.f4 and replays even against the exact FEN returned by the page.
That FEN omits the uncapturable en passant target g6. This observation
makes no assertion about the underlying proof database.

```sh
gzip -dc bench/hard-search/proofs/h3-g5.json.gz >build/verify-g5.json
build/replay 'rnbqkb1r/pppppp1p/7n/6p1/8/5P1P/PPPPP1P1/RNBQKBNR w - - 0 3' build/verify-g5.json
```

## Cost and reproduction

Each strategy passed the standalone replay checker on Linux and again on
macOS. The CSV keys concatenate UCI moves from the starting position.
The outcome field is from White's perspective. The archives contain all
successful strategies in JSON. The totals below sum per-process elapsed
intervals on a DGX Spark under concurrent load. Each interval includes
process startup, output and standalone replay for a solved position.
It excludes enumerating inputs, aggregating results and subsequent
archive checks. Concurrent intervals overlap, so the totals cannot be
read as wall time or as CPU utilization.

| Pass | Inputs | Expansions | Verified nodes | Seconds | Proofs |
|---|---:|---:|---:|---:|---:|
| [White target](refute.csv) | 837 | 3,945,042,994 | 1,075,193 | 955.558 | [346](refute.tar.gz) |
| [Black target](counter.csv) | 491 | 14,399,633,000 | 312,511 | 4,410.094 | [7](counter.tar.gz) |

The first pass used four workers, 8M slots each and depth parameter 96.
The second used 14 workers, 30M slots and depth parameter 100 on the
unresolved inputs. It also enabled the finite-tree shortcut pass. A
target is a search preference for handling cutoffs. A fully proved
opposite outcome is still accepted. These differing populations and
budgets prevent a direct speed comparison. Each input uses the halfmove
clock of its FEN, with no repetition history from before that FEN.

```sh
s=bench/hard-search
bash "$s/build.sh"
bash "$s/refute-replay.sh"
bash "$s/refute-replay.sh" counter

# Fresh search on Linux. Adapt core numbers to the machine.
CORES="8 9 15 16" bash "$s/refute.sh"
MODE=counter CORES="0 1 2 3 7 8 9 10 11 15 16 17 18 19" bash "$s/refute.sh"
bash "$s/refute-pack.sh"
bash "$s/refute-pack.sh" counter
```

[Exact minima across all 878 positions](MINIMA.md) include both the
837 positions here and the 41 Black-to-move parents.
