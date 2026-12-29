# Escaping a 32-million-node extraction limit

After **20.a5 Rb8 21.a6 Rb7 22.axb7 Kd7 23.cxd7 Ne3 24.b8=K**, Black wins with **24...e5**. The promoted king is an ordinary, capturable piece. The exact history begins with 1.c4 and is recorded in [prefix.txt](prefix.txt). This is one subproof inside that opening. It covers every White continuation from the stated position.

The search initially returned a rejected candidate. A fully expanded certificate would have 1,917,676,342 node occurrences, well beyond the extractor’s 32-million-node limit. Traversing the solved graph directly yielded **8,047 positions and 4,119 Black choices**. The resulting [20,737-byte strategy](top.dag) passed independent replay. The tree count is the number of occurrences after unfolding shared continuations. The solver expanded 24,151,255 positions during the search, including revisits.

## Results

Two additional targets follow the same path through 22.axb7, then use 22...f6. In each case the first Black choice is ...f5. The three fixtures establish wins for the listed histories. Other replies to the preceding moves need their own evidence.

| Case | White’s last move | Full history | Strategy | Distinct positions | Expanded tree | Longest line in plies |
|---|---|---|---|---:|---:|---:|
| top | 24.b8=K | [47 plies](prefix.txt) | [top.dag](top.dag) | 8,047 | 1,917,676,342 | 102 |
| f6 | 23.b8=K | [45 plies](f6.txt) | [f6.dag](f6.dag) | 2,906 | 326,155,609 | 90 |
| f6q | 23.b8=Q | [45 plies](f6q.txt) | [f6q.dag](f6q.dag) | 2,004 | 128,665,240 | 84 |

The depth limit applies to active search paths. Reusing a solved continuation can produce a longer line. The independent verifier checks the final graph against the actual history, repetition and quiet-move limits.

### Matched CPU experiment

One sequential pass on a shared AArch64 worker used GCC 13.3.0, C++23 and `-O3`. Both arms used the same relative-cost DFPN profile, depth bound 90, 21 cache bits, zero scale and slack, and the stranded-bishop filter. The K3 arm also consulted a small table for lone-king endgames. The 35-million-slot trials used profile 14. The 95-million-slot trial used profile 16. These are targeted tests chosen during development.

| Case | Maximum slots | Baseline | K3 with verified proof | K3 exclusions |
|---|---:|---:|---:|---:|
| top | 35,000,000 | Unknown at 4.288 s | 2.525 s | 975,295 |
| f6 | 35,000,000 | Unknown at 3.851 s | 2.620 s | 1,911,238 |
| f6q | 95,000,000 | Verified in 2.796 s | 1.681 s | 1,024,249 |

Times sum search, stream export, and independent replay of the fresh output. They include reading the table for each K3 search. Compilation, process startup and initial table generation are excluded. The one-time build took **2.214 s**. Including that build for just the queen-promotion case puts K3 at 3.895 s, longer than its baseline. Reuse matters. The two baseline budget limits give no exact speed ratios. An unknown outcome never establishes a draw.

Raw data appear in [table.csv](table.csv), [search.csv](search.csv) and [replay.csv](replay.csv). The fixture rows replay the stored copies. The remaining rows replay generated streams. The baseline queen-promotion strategy differs from the K3 strategy and independently passes verification.

## How it works

1. [build-table.cpp](build-table.cpp) enumerates 8,310,720 placements and turns with one White king versus one or two Black pieces. Black pieces may include pawns and multiple kings. White has no pawn, so en passant cannot affect play. The table contains 74,637,394 transitions with surviving material on both sides.
2. Black stalemates and captures of the final Black piece seed a retrograde search. A Black choice requires one winning successor. A White position requires at least one legal move and all its continuations winning for Black. This least fixed point reaches 1,959,762 positions. Cycles cannot justify themselves. The 18,972,800-byte direct index includes unused codes.
3. The table ignores history and move clocks. A positive entry only permits further search. A missing win filters a strategy with the same exclusion flag used for depth and repetition limits. No table entry is accepted as a certificate leaf. The bishop heuristic is also a strategy restriction because a stalemate win might still exist.
4. [solve.cpp](solve.cpp) measures heights on solved search slots with memoization. For each exact position it keeps the lowest-height witness encountered. Every chosen edge must strictly decrease height. Each new Black position contributes one UCI move. White moves are visited in lexicographic UCI order. Repeated positions contribute no additional text.
5. [check.cpp](check.cpp) uses the independent 64-square move generator to replay the full opening, regenerate all White moves and validate every Black choice. It checks cycles, en passant expiry, prefix intersections and quiet clocks. It has no access to search slots or the K3 table.

## Reproduce

From the repository root with a C++23 compiler, Bash and awk, use a fresh output directory. Allow about 3 GiB of free RAM. The script modifies a private copy of the compact solver in the output directory, runs the ablation, checks the certificates, and requires byte-for-byte reproduction of all three stored streams. Negative tests inject an illegal move and truncate a valid stream.

```sh
d=bench/deterministic/experiments/planner/k3
bash "$d/run.sh" build-k3
```

For independent replay alone, without building the search or the table, run the following commands from the repository root.

```sh
d=bench/deterministic/experiments/planner/k3
mkdir -p build-k3-check
c++ -std=c++23 -O3 -I. "$d/check.cpp" -o build-k3-check/check
build-k3-check/check "$d/prefix.txt" "$d/top.dag"
build-k3-check/check "$d/f6.txt" "$d/f6.dag"
build-k3-check/check "$d/f6q.txt" "$d/f6q.dag"
```

The output fields give winner, prefix plies, unfolded nodes, distinct positions, Black choices, longest continuation, conservative quiet bound and elapsed seconds.
