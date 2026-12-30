# Which CUDA misses should the CPU retry?

The ranked hybrid recovered **121 of 339** outcomes. This was the entire union of the standalone CPU and GPU results. It spent CPU search on 60 of the 231 GPU misses. The other 218 histories remain unknown at these budgets. **No opening was proved.**

The next [search assignments](advance/) follow two routes through 1.c4 Nc6. In 2.Qc2 we test 4...Nd4, which forces the queen to take on d7. In 2.d4 we have a proposed Black strategy through 3...g5 with thirteen missing histories on seven boards.

## Times to independently checked results

Each cell gives the number of histories with a verified outcome followed by elapsed seconds on that worker.

| Worker and sample | Histories | CPU | CUDA | CUDA plus ranked quarter | CUDA plus all misses |
|---|---:|---:|---:|---:|---:|
| [A, 2.Qc2](data/0/) | 65 | 20 in 48.91 | 17 in 8.67 | 20 in 13.03 | 20 in 48.72 |
| [B, 2.c5](data/1/) | 129 | 34 in 109.20 | 28 in 14.22 | 34 in 36.99 | 34 in 114.80 |
| [C, 2.d4](data/2/) | 106 | 38 in 50.39 | 41 in 9.59 | 43 in 28.84 | 43 in 69.88 |
| [D, 2.b4](data/3/) | 39 | 24 in 17.49 | 22 in 5.27 | 24 in 7.31 | 24 in 19.55 |
| **Total outcomes and slowest worker** | **339** | **116 in 109.20** | **108 in 14.22** | **121 in 36.99** | **121 in 114.80** |

The ranked checkpoint reached the same coverage **3.10× faster** on the slowest worker than the full hybrid run. CPU and CUDA alone reached different coverage. A time comparison between those columns does not imply a speedup to a common proof. The slowest time in each column is a maximum across four independent measurements. Workers tried the methods in different orders, so these maxima exclude synchronization between machines.

**Why the order mattered.** On each worker we sort the GPU misses by increasing proof number for the side to move, breaking ties by exact history. The CPU tries the first quarter, rounded up on each worker. The second checkpoint finishes every other miss. The [offline comparison](replay.sh) uses the complete outcomes to ask how many additional hits the same number of attempts would have found in the original legal move order.

| Rank | GPU misses | CPU attempts in first quarter | Extra outcomes in original order | Extra outcomes in ranked order |
|---|---:|---:|---:|---:|
| A | 48 | 12 | 1 | 3 |
| B | 101 | 26 | 2 | 6 |
| C | 65 | 17 | 1 | 2 |
| D | 17 | 5 | 0 | 2 |

The original-order comparison reuses outcomes and has no independent time measurement. A was an exploratory batch. This is a single pass on occupied machines. The 339 histories were selected from ongoing investigations and include known results. Equal slot limits do not imply equal memory use. The benchmark did not isolate peak memory, energy or the effect of other clients. It establishes neither an optimal cutoff nor a time bound on solving 1.c4.

## What ran

[Generation](keys.sh) starts at the initial antichess board. A expands through White's sixth move after 4...Nd4. B includes the four remaining knight moves and one history for each open pawn capture in the [2.c5 analysis](../cfive/). C expands two plies after the five unresolved replies in [2.d4](../../alternatives/d4/). D expands the three decisions after 4.Rxa2, 6.Rxh2 and 6.Rxa7 in the [2.b4 study](../../alternatives/b4/).

All runs sought a win for the side to move and also retained any checked losses. Each job had 12.4 million slots. CPU used three concurrent single-threaded DFPN processes with profile 14, scale 6 and cut height 1. The resident CUDA service used counter128. The hybrid runs the GPU first and then assigns independent CPU trials. Elapsed times start with prepared histories and include service wait, search, export and both full replay checks. They exclude compilation, server startup, key generation and archival compression. The hybrid time is cumulative through each checkpoint, including verification of earlier checkpoints. No table labels were accepted as proof.

The [live helper](ranked.sh) uses the same idea on fresh outstanding positions. It ranks by proof number for a requested win or disproof number for a requested loss, checks the local library, and runs a bounded number of CPU trials. It verifies the returned trees, regenerates legal sibling lists and checks any newly composed parent with both rule implementations before storing it. The seven-target pilot made 35 attempts, finding four checked outcomes and two parent proofs. In the first ten subsequent batches per worker there were **316 attempts, 71 outcomes and 43 additional parent proofs**. The rollout includes 114 distinct full histories and 2,684,509 replay nodes. These events occurred in different local libraries. The histories can share subtrees. Neither count measures the remaining opening work.

## Reproduction

From a Linux checkout with the [week dependencies](../../), Bash and zstd, replay all checked histories and reconstruct the rankings without a GPU.

```bash
week=bench/deterministic/week
p=$week/recovery/nd4
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$p/replay.sh" "$t/bin" "$t/out"
```

To repeat the measurement with a [resident service](../../gpu/) for a given rank, run the following once per worker. The live helper accepts a Unix stop time and one or more existing campaign directories. A STOP file in its working directory ends it between trials.

```bash
nice -n15 bash "$p/bench.sh" "$t/bin" "$owner" "$t/trial" "$rank"
bash "$p/collect.sh" "$t/trial" "$t/archive"
WIDTH=8 nice -n15 bash "$p/ranked.sh" "$t/bin" "$t/live" "$end" "$campaign"
```

Each rank includes the exact keys, compressed JSON proof rows, CPU search records, CUDA round and score rows, ordered fallback selection and the two intermediate sign lists. The timing columns are rank, checkpoint, seconds, wins, losses and proof nodes. A CPU CSV row gives key, expansions, slots used, extracted trees, unresolved leaves and search seconds. The live pilot and rollout directories contain the selected requests, CPU rows and compressed results per batch. Progress records completion second, track number, wave, trials, hits, additional parent proofs and elapsed seconds.
