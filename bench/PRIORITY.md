# Trading search breadth for better opening coverage

We used the [same GX10 and two-ply population](OPENINGS.md) as the previous
experiment. The question was whether GPU workers could avoid exploring so
many speculative replies and reach more verified proofs within a fixed
amount of storage.

## What worked

At one million stored slots the best CUDA policy solved **69 of 400**
positions. The best previous GPU coverage was 55. CPU DFPN solved 79.
The GPU could not solve any position that the CPU missed. The 321 unknowns
do not establish draws.

| Backend | Width | Solved / 400 | Solved in all three repeats / 79 |
|---|---:|---:|---:|
| CPU DFPN | 1 thread | 79 | 79 |
| CUDA counter | 4,096 | 69 | 69 |
| CUDA adaptive | 4,096 | 66 | 66 |
| CUDA negamax | 256 | 65 | 65 |
| CUDA branches | 128 | 58 | 58 |
| CUDA tickets | 256 | 55 | 55 |
| CUDA offers | 4,096 | 52 | — |
| CUDA negamax | 4,096 | 43 | 43 |
| CUDA tickets | 4,096 | 34 | 34 |

The gain came with a latency cost. On the 34 repeat successes shared with
tickets at width 4,096, counter expanded 36% fewer nodes at the median but
took about 2.3 times as long. Across the repeat population it assigned an
average of only 102 leaves to its 4,096 lanes per batch. On its 69 shared
successes with CPU, counter took 12.45 times as long at the median.
CPU won every paired median comparison against the tested GPU modes.

The larger ladder budget changed which policy worked best. On **1.b4 h5**
tickets at width 4,096 exhausted 20 million slots. Negamax at the same
width finished in 105.63 ms, adaptive in 117.42 ms and CPU in 38.54 ms
(medians of three verified trials). The asynchronous branches policy
took 1,346.61 ms. Reducing speculative work alone did not guarantee lower
latency. An independent block cannot lend its lanes to another root move
when its own branch is waiting.

## Search policies

Each search starts from a single position. For a node representing the
player to move, proof cost is the minimum child disproof and disproof cost
is the sum of child proofs. A cost of zero establishes a result. None of
the new policies changes this recurrence or the certificate checker.

* **tickets** splits lanes among moves with equal minimum cost. It uses
  child disproof at even depths and child proof at odd depths.
* **negamax** selects minimum child disproof at every depth, including the
  opponent's turn. That lets the opponent search for a refutation first.
  This is a selection rule for parallel tickets. It does not implement
  the CPU solver's recursive DFPN thresholds.
* **adaptive** uses the negamax rule and scales the number of lanes assigned
  per batch. For a cap of W lanes, U used slots and R slots left, the quota
  is `min(W, 64 + min(floor(U/128), floor(R/1024)))`. It starts narrow,
  grows with the tree and narrows again near exhaustion. These constants
  are experimental. The cooperative grid stays resident.
* **offers** uses the original alternating rule and breaks ties by preferring
  moves onto squares already attacked by the opponent. **counter** uses the
  same hint with negamax selection. This is a cheap signal for a potential
  compulsory capture. It can miss a newly opened line or leave several legal
  captures. We always generate the actual mandatory replies.
* **branches** gives each root move one independent CUDA block. Blocks
  publish their own estimated costs atomically. The cheapest branches get
  full width. Others within 25% get a quarter of their lanes, rounded up.
  More expensive blocks wait and poll again. The last completed child at
  a fork propagates its result locally, with no grid barrier between
  batches. A final kernel updates the root. Requires 64 concurrently
  resident blocks, supports up to 64 root moves, and accepts widths 1–256.
  Asynchronous interleaving can change the amount of work and the proof.

## Measurement

[Raw CSV](results/priority.csv) includes the initial screen, follow-up and
six tuning positions. The first screen gives every configuration one
million slots per position. The union of successes gets three further
runs, except for the standalone offers ablation. The ladder uses 20
million slots. Each configuration runs in its own process with a warm-up.
Trials ran in a fixed order grouped by backend. The counter and branches
follow-ups were appended after the ladder in the recorded run. We used these same positions
during development, so the results describe this population.

Time includes search, transfer, independent C++ verification and JSON
construction. No books, saved proofs or tables are used. The budget limits
stored nodes. Elapsed time varies. Unknowns count against coverage. Paired
latencies compare per-position medians for problems solved on all three
attempts by both backends. The `levels` field for branches and adaptive
records the sum of lane quotas across batches. The `tasks` field counts
distinct selected leaves. These counters do not measure GPU occupancy.

Use the CUDA build from the main README. The script assumes GX10 fast
cores 5–9 and 15–19.

```sh
tests/opening-sweep.sh build/antichess priority > build/priority.csv
rustc --edition 2021 bench/openings.rs -o build/openings
build/openings build/priority.csv
```
