# Reusing choices across two different positions

Can a completed White win speed up another proof? After [15...a6 16.dxc8=N](../), we used the [same promotion in a different rook line](../../rh6/knight/) as a source of moves. The two positions are different. [Counting overlap](../../rh6/knight/overlap.tsv) finds 2,551,715 shared states, of which all but three have at most four men. Of 1,611,841 White choices shared by the two original proofs, only three disagree.

The target's 2,373-line plan always wins a conflict. The completion tool imported 2,357,537 extra White choices by walking the donor stream, discarded traversal marks, then generated the full target proof from the requested opening history. Both rule engines accepted both versions. The original has 4,211,243 states and the new one has 4,211,374. Both reach 199 plies. A faster construction can produce a slightly larger proof.

## Two paired runs on one busy GB10 CPU

Each pair runs together with the same executable, tables, plan and 52.5 million step limit. Submission order reverses for the second pair. Times include reading the move stream, indexing its moves and checking the final proof with two sequential verifiers. The base arm skips the donor. We did not evict filesystem caches or isolate CPU cores.

| Pair | Base completion | With moves | Base including checks | With moves including checks |
|---|---:|---:|---:|---:|
| 1 | 60.23 s | 38.44 s | 66.97 s | 45.64 s |
| 2 | 76.37 s | 24.75 s | 84.31 s | 34.37 s |

The ratio of mean times including checks is **1.89×** on this selected target. The repeatable change is 14,661,450 to 7,519,934 guide steps. Repeats within each arm gave byte-identical streams. The large wall-time spread makes forecasts from these two pairs unreliable.

The [pilot search](search.time) took 23.80 s once. The already available donor took [1.92 s](decode.time) to decode and [5.78 s](check.time) plus [2.23 s](checkbits.time) to check again. Charging these costs once per target gives an illustrative 99.44 s versus 73.74 s. These sums exclude queueing, shell setup, stripping the opening move and discovering the original donor. This is a CPU completion experiment on a known win. It gives no opening-level speed estimate.

[Measurements](results.tsv) list the arm, guide steps, plan table entries, distinct states, decisions, internal microseconds, then three groups of elapsed seconds, user seconds, peak KiB and exit status for completion, array verification and bitboard verification. The [1,545-byte patch](warm.patch.zst) reconstructs the second stream using the original strategy. The [hashes](streams.sha256) guard against applying it to the wrong file.

## Reproduce

From the repository root on Linux, follow the [parent build instructions](../#replay-without-any-tables) to set `w`, `t` and build the White checkers. The first command after setting `d` needs no tables.

```bash
d=$w/armsprint/bh3/king/reuse
bash "$d/replay.sh" "$t/white" "$t/reuse-replay"
bash "$d/../../rh6/knight/overlap.sh" "$t/overlap"
```

To repeat the timing experiment, set `WDL` to local antichess table directories. Timing and success depend on which tables are installed. The original plan used four-piece exits, 53,000,000 slots, profile 13 and scale 4. The script fixes this plan and verifies the donor before starting either pair.

```bash
p=$w/recovery/strike/ten-g3/pilot
PILOT_CACHE=1 bash "$p/build.sh" "$t/pilot"
g++ -O3 -std=c++23 -I. "$p/ranks.cpp" -o "$t/ranks"
bash "$d/trial.sh" "$t/pilot/finish-small" "$t/white" "$t/ranks" "$d/plan.zst" "$t/trial"
```
