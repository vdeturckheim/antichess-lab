# Five verified branches under 1.b4 c5 2.bxc5 a5 3.c6 Nxc6 4.Ba3

The [eleven inputs](roots.tsv) are rows 14 through 24 of a search
checkpoint. The first field is the complete UCI path from the initial
array, the second the resulting FEN. IDs are checkpoint labels. They
carry no claim about first discovery. A strategy for one position does
not settle 4.Ba3.

| ID | Black strategy | Expanded tree nodes | Distinct states | Longest quiet run |
|---|---|---:|---:|---:|
| 14 | [DAG](proofs/14.dag.gz) | 6,401,654,272 | 39,496 | 35 |
| 15 | [DAG](proofs/15.dag.gz) | 49,715,840,534,439,003 | 817,955 | 59 |
| 17 | [Tree](proofs/17.json.gz) | 280 | | |
| 18 | [Tree](proofs/18.json.gz) | 339 | | |
| 23 | [DAG](proofs/23.dag.gz) | 1,003,013,880,528,753,232 | 873,150 | 67 |

These are sizes of the particular strategies found. The [C++ checker](../../hard-search/check-dag.cpp)
reconstructs all White choices, rejects cycles, checks terminals and
propagates maximum quiet stretches and tree size by dynamic programming.
No tablebase, device, Rust library or network is needed for replay.

~~~sh
bash bench/frontier/b43/replay.sh
~~~

## How the methods differed

We enumerated [678 two-ply paths](paths.tsv) and searched
[677 distinct full FENs](input.tsv) with layered DFPN on a local ARM
CPU. It found 229 replayable Black wins, sufficient to close 17 and 18.
[Raw trials](trials.csv) give a one-based index into input.tsv for b43p
and [retries.tsv](retries.tsv) for b43try. Increasing the budget alone
gave zero certificates on those 19 retries. Regenerate those searches
after building build/replay from tests/replay.cpp.

~~~sh
d=build/frontier
f=bench/frontier
mkdir -p "$d"
c++ -O3 -std=c++23 "$f/dag.cpp" -o "$d/dag"
c++ -O3 -std=c++23 -DWIDE_DFPN "$f/dag.cpp" -o "$d/wide"
export TARGET_COLOR=black RESET_LAYER=1
COMPACT=$d/dag BLACK_DEPTH=20 bash "$f/deep.sh" b43p 11500000 5 6 2 "$f/b43/input.tsv"
COMPACT=$d/wide BLACK_DEPTH=25 bash "$f/deep.sh" b43try 116000000 5 7 1 "$f/b43/retries.tsv"
~~~

We then changed the objective to finding a short strategy that forces
entry into covered endings. [Rust](strategy.rs) tries captures offered
to White first and orders the rest by White's mobility. It increases
prefix depth and memoizes successful choices. The search may miss a
proof when a subtable is missing. At the boundary, Shakmaty selects
moves using local outcome and zeroing-distance probes. All moves are
exported through the end of the game. The result must still pass
independent replay. In particular the first attempt at 14 failed quiet
clock verification. Forcing entry into four-piece tables first fixed
it. The attempted strategy for 24 exceeded the checker's unsigned
64-bit tree counter and earns no credit.

Exploratory [Lichess probes](https://tablebase.lichess.ovh/) informed
route selection, including the [rook capture at 15](https://tablebase.lichess.ovh/antichess?fen=4k3/5r1p/8/5P2/8/8/P1P5/2b5_b_-_-_0_20).
To repeat the three successful searches, run
`bash bench/frontier/b43/redo.sh`. It uses the
[public static tables](https://tablebase.lichess.ovh/tables/antichess/),
a pinned [list of additional hashes](boundary.sha256) and the
[five-piece cache](../../cross-check/). Use a fresh build/b43/tables
directory because available material affects prefix selection.
The command compares the regenerated choice streams byte for byte.
The repository contains only our strategies and measurements, with
no copies of the source tables.
