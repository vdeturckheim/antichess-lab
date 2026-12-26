# Testing 3...Qg5 and 3...Ba3 in antichess

Both roots after **1.c4 b5 2.cxb5 e6 3.Nc3** remain unresolved. We
extended the [opening hunt](../openhunt/) with a two-sided search.
We counted strategies by exact UCI path, so transpositions can count
twice. No historical priority is claimed.

* **3...Qg5** has verified Black wins against **21 of 25** White moves
  (wave sw3). Try **4.g3, 4.g4, 4.Nd5 and 4.b6** next. Against 4.b6 Qxg2
  5.bxc7 the four captures 5...Qxh2, Qxf2, Qxf1 and Qxg1 each allow five
  promotion captures on b8. All 20 of those promotions lose for White
  (sw11). The other move, recapturing the queen, is unresolved in each case.
* **3...Ba3 4.bxa3** has **13 of 26** Black replies proved White wins
  (sw1), including 4...Qe7. After **4...d5 5.Nxd5 Qxd5** Black wins against
  **18 of 19** replies (sw4). Only **6.Qc2** remains.
* After **6...Qxg2 7.Qxc7**, four of five Black moves admit a verified
  White win. The exception is **7...Qxf1**. After 8.Qxc8 Qxf2 9.Qxe8 Qxg1
  10.Qxf7, prioritize **10...Qxe1**. There is no check in this variant.

| Black on move seven | White strategy | Expanded nodes |
|---|---|---:|
| Qxh2 | sw12/170.json | 8,771 |
| Qxh1 | sw12/174.json | 2,037 |
| Qxg1 | sw16/9.json | 54,946 |
| Qxf2 | sw22/1.dag | 57,681,719 |
| Qxf2 | [qf2.dag](qf2.dag), pooled | 1,708,941 |

## Making the large proof checkable

After 7...Qxf2, the first tree extraction exceeded its 16-million-node
limit. Retaining shared nodes and writing a White strategy stream gave
a verified 23,504-state proof (sw22/1.dag). We also combined winning
descendant strategies in [join.cpp](join.cpp) using the existing
[finite strategy minimizer](../frontier/merge.cpp). Within that pool,
a winner needs one child, the opponent needs every legal child, and
chosen edges strictly decrease expanded cost. Unknown edges cannot
close an opponent node. The pooled proof starts **8.Qxc8**, uses
19,564 states and reduces the expanded node count by a factor of **33.75**.
This ratio concerns proof size only. No optimality outside the pool is implied.

The independent array-board replay reconstructs legal moves, including
compulsory captures, king promotions, non-royal kings, stalemate as a win
and en passant. The White stream reader specializes the same checker used
for Black, reversing the winner and leaving board coordinates unchanged.
It checks all replies, terminal outcomes, cycles, repetition risk and quiet
runs against the root clock. The pooled proof reaches at most 78 plies
and 43 consecutive quiet plies. The exact DTM remains unknown.
Every root starts from the specified FEN with no prior repetition history.

## Evidence and cost

One GB10 system ran native CPU DFPN with independent parallel workers.
Across 1,910 trials we measured 25,784,201,055 expansions, 7,858.51
aggregate worker seconds including initial successful replays, and a
peak single search RSS of 11,125,760 KiB. Wave overlap and worker counts
varied. These measurements describe CPU search only. Four extractions were rejected
and 944 searches returned unknown. Neither implies a draw.

The [trial log](trials.csv.gz) records all attempts with the
[opening hunt](../openhunt/) schema. White DAG successes use whitegraph.
Of 962 successful trials, 961 distinct paths remain after selecting the
smallest verified strategy per path. The [manifest](certificates.tsv)
lists 766 White and 195 Black wins. Twelve paths also occur verbatim
in the two opening hunt manifests. The pooled strategy above is an
additional proof of an already counted path.

## Reproduction

From the repository root on Linux with Bash, GCC supporting C++23 and
GNU utilities, run the independent replays without running the solver.

```sh
bench/swiss-white/replay.sh
```

To repeat the searches, use a fresh build directory with taskset, GNU
time, and approximately 13 GiB per worker plus OS headroom. Adapt the
CPU list to the system and use ARCH_FLAGS=-march=native on x86. The
script serializes the 38 waves and reuses completed task checkpoints.
Run in a disposable checkout since packing updates the evidence files.

```sh
s=bench/swiss-white
CORES='0 1 2 3' "$s/run.sh"
c++ -std=c++23 -O3 -Ibuild/hunt "$s/join.cpp" -o build/swiss-join
source "$s/common"
stem="$bishop d7d5 c3d5 d8d5 d1c2 d5g2 c2c7 g2f2"
"$s/combine.sh" "$stem" build/combined.dag
cmp build/combined.dag "$s/qf2.dag"
```
