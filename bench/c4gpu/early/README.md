# CUDA search below two 1.c4 positions

These are partial strategies. Each archived tree gives a White win from its own position. A missing tree leaves the position unresolved in this sample. The solver uses compulsory captures, non-royal kings and stalemate wins. The trees contain no tablebase leaves.

## Replay without CUDA

From the repository root, with Bash, a C++20 compiler and gzip, run

```bash
p=bench/c4gpu/early
bash "$p/check.sh"
bash "$p/b4/check.sh"
```

The first command reconstructs a frontier from [the position after 15.e5](root.tsv), checks the keys and independently replays twelve strategies from their own FENs. The second starts at the initial position and walks the entire approach to every archived 7.b4 leaf. It includes the approach in the repetition history and tests both move orders wherever the branches converge. Both use the [array-board replay checker](../../../tests/replay.cpp), which rejects repeated board-and-turn states and live positions at 99 quiet plies. These conservative checks can reject some legal strategies. The test does not require a CUDA runtime.

## What would finish the 7.b4 line?

After 1.c4 b5 2.cxb5 e6 3.Nc3 d5 4.Nxd5 Qxd5 5.Qc2 Qxb5 6.Qxh7 Rxh7 7.b4, Black must capture. The [conditional strategy checker](b4/check.cpp) expands all four moves. White wins after 7...Qxe2 and 7...Bxb4 in the archived trees. The remaining two moves are 7...Qxb4 and 7...Rxh2. We tested two White policies.

**Offer the bishop on b2.** White plays 8.Bb2 after 7...Qxb4. Against 7...Rxh2, White must play 8.Rxh2 and can offer 9.Bb2 if Black takes on b4. This policy has 13 leaf paths, nine distinct [replayed wins](b4/proofs.tsv) and [two distinct gaps](b4/gaps.tsv). In one gap Black takes the rook after 7...Qxb4 8.Bb2 Qxb2 9.Rc1 Qxc1. In the other Black finishes on b2 after exchanging rooks on h2. The second position occurs twice. Two verified White wins from these gaps, compatible with their approach histories, would complete this policy.

**Offer the rook on h3.** Three paths converge on the [same Black-to-move position](b4/h3/seed).

- 7...Qxb4 8.h3 Qxd2 9.Kxd2 Rxh3 10.Rxh3
- 7...Qxb4 8.h3 Rxh3 9.Rxh3 Qxd2 10.Kxd2
- 7...Rxh2 8.Rxh2 Qxb4 9.Rh3 Qxd2 10.Kxd2

All four exits before this position have White certificates. Black has 26 legal replies here. The [coverage snapshot](b4/h3/coverage.tsv) includes 14 verified White wins and 12 gaps. Replaying all three approaches gives 82 paths including the four exits. A complete White strategy here that replays under each history would suffice for 7.b4.

## A promotion transposition after 15.e5

In the separate [15.e5 sample](coverage.tsv), White wins after 11 of 13 Black replies following 15...Nc6 16.bxc6 Bd7 17.cxd7. The two gaps are 17...Rb8 and 17...Re8. One more tree covers 15...Nc6 16.bxc6 Bb7 17.cxb7 Rc8. In either bishop line, after 17...Rc8 White captures on c8 and promotes to a rook. Both archived trees have 609 nodes including the White choice. Coverage here concerns this snapshot alone.

## CUDA experiment

The [retry study](retry/) compares how well early search estimates predict later success. The updated h3 archive includes a 5,094-node joined strategy against 10...Ne7 obtained after the initial sweeps.

The two 7.b4 sweeps used separate, overlapping GPU jobs on a GB10. The kernel comes from [batch.cu](../../../tests/batch.cu). The [build script](build.sh) adds host-side output and blocking synchronization. The first sweep expands all legal paths up to five plies after 7.b4. The second expands up to three plies after the h3 transposition. Each sweep deduplicates full FENs and runs material128 then negamax128 at each increasing budget. The unit of budget is allocated search nodes per target. A previous direct proof removes the target from subsequent passes.

| Starting position | Paths including root | FENs | Budgets | Direct certificates | Expanded nodes |
|---|---:|---:|---|---:|---:|
| [7.b4](b4/batches.csv) | 2,144 | 1,929 | 600k, 2.4M, 6.2M | 1,212 | 1,223,383,686 |
| [h3](b4/h3/batches.csv) | 15,174 | 13,308 | 300k, 1M | 9,919 | 707,960,902 |

The counts include both colors and positions unrelated to the two selected policies. [First sweep](b4/sweep.txt) and [second sweep](b4/h3/sweep.txt) report cumulative direct results, successful joins and active positions after each pass. Joined proofs may later be replaced by direct ones. The CSV files give per-batch measurements. Adding the millisecond columns cannot establish elapsed time to a root proof or a speedup against CPU search. The repository includes the small selected strategy trees, not the entire temporary search archive.

## Run a fresh sweep

On a Linux ARM64 CUDA host with GNU tools, zstd, ample tmpfs and at least 21 GB free RAM for the adaptive stage, run the following from the repository root. The default build targets sm_121. Use a separate fresh directory for each sweep.

```bash
p=bench/c4gpu/early
d=build/c4gpuearly-demo
mkdir "$d"
cp "$p"/{build.sh,lift.cpp,journal.hpp,adaptive.sh,schedule.awk,b4/start.sh} "$d/"
cp "$p/b4/root.tsv" "$d/seed"
cd "$d"
bash build.sh
export WORK=$(mktemp -d /dev/shm/anti.XXXXXX)
export UNTIL=$(( $(date +%s) + 3600 ))
bash start.sh b4
```

For the second sweep, copy `"$p/b4/h3/seed"` to `"$d/seed"` instead and run `bash start.sh h3`. To regenerate the earlier 15.e5 input set, copy `root.tsv`, `seed` and `prepare.sh` from this directory to a fresh build directory with the compiled tools, then run `bash prepare.sh`. To search a small input directly, use `PROOFS="$WORK" SCORES=sample.score ./search 2000000 0 material128 < parents.tsv`, with a tab-separated key and FEN on each line.

After the initial sweeps, [adaptive search](adaptive.sh) alternates fresh frontiers with deeper retries. [Ranking](schedule.awk) uses proof and disproof estimates only to schedule work. [Propagation](lift.cpp) replays every direct tree, selects one losing child for a win or requires every child to win for a loss, then replays the joined tree. The checker skips a join if replay fails or the sum of child sizes exceeds 1.5 million nodes. Search estimates never discharge a proof obligation.

Keys start with `x` and concatenate UCI moves relative to the corresponding root. In the h3 sample the keys retain the first approach from 7.b4. The columns in `latest.tsv` give the key, mover result (+1 win, −1 loss, 0 unknown), unresolved child count (−1 for a direct result), legal moves, tree nodes, proof reference and FEN. A reference ending in `#key` selects the matching first column from the [TSV journal](journal.hpp) with JSON in column two. Other proof references name joined JSON files.

An adaptive run periodically saves `snapshot.tar.zst` and marks finished batches with `.score` files. Preserve the build directory and the tmpfs directory. To resume the adaptive stage, reset `UNTIL`, export the original `WORK` path and run `bash adaptive.sh`. For h3 also export `WIDTH=29 SCOUT=1600 CAP=180000000 CHUNK=190 MAX_KB=1600000`. A missing tmpfs archive can be restored from a snapshot, with possible loss of results since that checkpoint. Resource guards stop work between batches. The deadline is approximate.

See the [CPU refresh benchmark](MEMO.md) for the optional local replay cache and correctness tests.

See the [overlapped CUDA search experiment](OVERLAP.md) for additional batches and two replayable parent strategies.

See [deep CUDA batching](FOCUS.md) for the paired search benchmarks and a replayable White win.

See [native candidate ranking](RANK.md) for the scheduler benchmark and parity tests.

See the [graph refresh comparison](GRAPH.md) for parallel expansion, certificate replay and memory use.

See [which retries advance the proof](retries/README.md) for scheduling experiments and 53 distinct replayable parent wins.

See [proof reuse](harvest/README.md) for exact-clock replay of nested strategies and four checked examples.

See the [four-worker proof exchange](exchange/README.md) for the controlled comparison and 18 replayable joins.

See [CUDA proof propagation on forced lines](TICKETS.md) for the controlled kernel comparisons and raw timings.

See [CUDA threads per position](LANES.md) for the width experiments, saved positions and replay commands.

See [retries and idle GPU time](REVISIT.md) for paired retries and adaptive auxiliary batches.

See [memory-mapped replay](MAPPED.md) for the CPU journal reader benchmark and memory tradeoffs.

See [auxiliary CUDA modes](AUXILIARY.md) for per-subtree comparisons during replay.

See [faster proof replay and frontier reconstruction](perflift/README.md) for the four-worker comparison and resident graph experiments.
