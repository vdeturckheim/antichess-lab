# Search below 1.c4 and 1.Nh3

The closest split was **20 independently verified Black wins in 21 White replies** to
`1.c4 b5 2.cxb5 e6 3.Nc3 d5 4.Nxd5 Qxd5`. The outstanding move is **5.Qc2**.
This batch leaves the four [candidate lines](../OPEN-QUESTIONS.md) after
[2.cxb5](https://antichess.onrender.com/#pgn=c4_b5_cxb5) and the
[1.Nh3 e6](https://antichess.onrender.com/#pgn=Nh3_e6) parent unresolved.
All numbers refer to antichess with mandatory captures and non-royal kings.

The two archives contain **1,094 checked strategies**, 348 for Black and 746 for White.
Five duplicate FENs by transposition leave 1,089 distinct FENs.
Of those, 31 matched previously solved roots in the 16 Frontier result sets enumerated
in [compare.sh](compare.sh), including `third`. The remaining **1,058** had no
match even by piece placement and turn. This measures coverage relative to that
specific collection. Some positions lie inside other strategies and may be well known.
No first discovery is claimed.

## What to try next

* After 2...Ba6 3.bxa6 Nxa6, we have eight Black proofs across 21 White choices.
  After 2...Na6 3.bxa6 Bxa6 we have three across 21. After 2...e6 and 2...d6
  the five and eleven immediate Black wins respectively reproduce prior coverage.
* Under 2...e6 3.Nc3 the initial White attack proved wins against 27 of 30 Black moves.
  Test the remaining 3...Qg5 and 3...Ba3 alongside 3...d5.
  In the latter line, 5.Qc2 Qxg2 6.Qxc7 already has a White win
  (results0, q5counter/8.json). Try 5...Qxa2 and 5...Qxb5 more deeply.
  The q5next and q5route waves concentrate on 5...Qxd2.
* After 1.Nh3 e6 2.Ng5 Qxg5, Black wins against 13 of 19 White moves.
  The gaps are 3.Rg1, a3, b4, f3, g3 and g4. After 3.b4 both 3...Qxd2 4.Nxd2
  and 3...Qxg2 4.Bxg2 have White wins. Focus on 3...Bxb4.
  After 3.f3 Qxd2 4.Kxd2 we verified a Black strategy with 502,172 expanded
  proof tree nodes. This leaves other ways of taking the queen to investigate.

## Measured work

| Lane | GB10 system | Trials | Expanded search nodes | Worker seconds | Peak single search RSS KiB | Verified paths |
|---|---|---:|---:|---:|---:|---:|
| 0 | DGX Spark | 1,640 | 24,282,437,368 | 11,990.90 | 7,659,520 | 625 |
| 1 | ASUS GX10 | 1,361 | 21,471,123,442 | 9,535.96 | 5,184,000 | 469 |

Concurrent native CPU workers searched separate positions with the frozen DFPN variant.
Worker seconds sum elapsed times through first certificate replay where successful.
They include process overhead. RSS comes from GNU time for the search process.
Concurrency varied across overlapping waves on disjoint cores. These data do not
compare GPU and CPU speed. Of 3,001 trials, 1,907 returned unknown, including
retries and searches in the opposite direction. They provide no evidence of a draw.

## Replay and reproduce

From repository root on Linux with Bash, GCC supporting C++23, GNU utilities,
taskset and GNU time, independently check both archives with

```sh
bench/openhunt/replay.sh bench/openhunt/results0 bench/openhunt/results1
```

Each certificates.tsv row gives the archive member, winner, expanded proof size
and space-separated UCI path from the initial board. The script rebuilds each
starting FEN and verifies every strategy against an independent array-board checker
(check-dag for Black DAGs and tests/replay for White JSON trees). In trials.csv.gz,
graph denotes a Black strategy, win/loss are relative to the side to move, and
target indicates which player the search attempted to prove. The comparison TSVs
use concatenated UCI keys and include prior match flags.

For a fresh search, use a clean build/hunt directory. Allow roughly 11 GiB per
concurrent worker plus OS headroom. The scripts keep per-trial checkpoints.
Use ARCH_FLAGS=-march=native on x86. Run the following for each lane, setting
i to 0 or 1. The audit regenerates and checks all task lists before packaging.

```sh
i=0
s=bench/openhunt
"$s/build.sh"
CORES='0 1 2 3' "$s/lane$i.sh"
AUDIT=1 "$s/lane$i.sh"
waves=$(awk -F'wave.sh" ' 'NF>1{split($2,x," ");print x[1]}' "$s/lane$i.sh")
"$s/pack.sh" "results$i" $waves
out="build/hunt/results$i"
"$s/compare.sh" "$out" >"$out/comparison.tsv"
"$s/replay.sh" "$out"
```
