# Run a checked antichess search on a Linux cluster

The [command](../../../../proof) splits legal continuations across one or more workers. Every move is a coordinate move from the initial antichess board. Include promotion letters, including k for a king. The controller transports jobs and proofs over SSH. All position processing, CUDA work, CPU search and verification happen on the Linux workers.

```sh
./proof --help
./proof --run knight32 --threads 3 --slots 32000000 black c2c4 b8c6
./proof --status knight32
```

This asks for a Black strategy after 1.c4 Nc6. White chooses the next move. All 22 must lose for Black to win by this route. A verified win for White after any one of the 22 excludes this Black defense. A result covering every reply would establish the outcome at 1...Nc6. To establish 1.c4 itself, take the additional step of composing and verifying the parent, as in the [opening collector](../alternatives/tally.sh).

For Black strategy assembly the coordinator enables JOIN_COUNTER with JOIN_SELECT. An independently replayed White win can exclude a proposal during selection. If every proposed move fails, the selector reopens the decision. Even a gap-free assembly requires two complete replays before acceptance. The [two rook counterexamples](../recovery/king6/) reproduce the effect.

## Setup

Build once on each Linux worker in a fresh output directory. See the [weekly build](../README.md) for dependencies. The CPU path requires Bash, GNU coreutils, util-linux, a C++23 compiler, SQLite and zstd development files, gzip, zstd and SSH. The cuda, both and parallel modes require the [resident service](../../experiments/device/README.md) with its request binary in the owner directory and a 1.8-billion-slot arena. The command connects to existing services and does not start or stop them.

```sh
p=bench/deterministic/week
CERT_NODES=2000000 bash "$p/build.sh" "$PWD/build/cluster-bin"
bash "$p/bridge/check-cluster.sh" "$PWD/build/cluster-bin"
```

Create a private file named `build/private-fleet/nodes` in the controller checkout or choose one with `--hosts FILE`. Give each worker one line with its SSH alias, binary directory, private state directory and CUDA service directory. Paths can be absolute or relative to the SSH login directory. Use paths without spaces. For CPU only use a dash in the last column and select `--engine cpu`. This example uses two workers. Use distinct state directories on a shared filesystem.

```text
worker-a project/build/cluster-bin project/build/runs project/build/server
worker-b project/build/cluster-bin project/build/runs project/build/server
```

Worker zero keeps a SQLite library and assembles the result. All runs keep their inputs, signed proofs and timing records. Protect this private state. A single SSH alias per server and noninteractive SSH authentication are sufficient. No worker needs to SSH into another worker. The controller can be a Mac.

## Continue incomplete CUDA searches

The [recovery experiment](../recovery/) adds a standalone CUDA executable. Build it on every worker with `bash bench/deterministic/week/recovery/build.sh "$PWD/build/cluster-bin"`. It can run without the resident service. Use a new run name for each new set of targets. In recover mode, give disjoint histories with no ancestor and descendant in the same set. The limit is 64 million slots per job and 8,192 jobs per worker. For example, with four workers and a running service for the second command, run

```sh
p=bench/deterministic/week/recovery
q=xc2c4b8c6d1c2f7f5c2f5b7b5f5b5
gzip -dc "$p/data/scoop9/keys.gz" >targets
./proof --run first --engine recover --slots 5600000 --targets targets black "$q"
./proof --run second --from first --threads 5 --slots 1260000 black "$q"
```

The first command saves complete root certificates and independently checked descendant strategies. Worker zero builds a frontier of full histories. It includes solved exits to support later composition, with search skipped on replayable cache hits. Rejected or oversized exports return the original job, which takes priority over any descendants. `--from` verifies the previous run’s checksums before using the frontier. The two commands can also use different budgets or a CPU-only continuation.

## What the tool does

1. Generate legal children, or accept a file of exact histories under one root using `--targets FILE`. Each line starts with x followed by concatenated UCI moves. Only the first tab-separated field is used. The coordinator reconstructs each position. It replays prior wins with both checkers and freezes disjoint batches of outstanding targets.
2. Run CPU search with the requested number of processes per machine, or use CUDA. The command defaults to `--engine parallel` with eight CPU processes per machine. Use `--engine both` to run the CPU phase before CUDA, or set `--threads` to change the CPU count. Both combined modes intentionally try the same new targets twice. CPU and CUDA have different work per slot. Budgets are per position. The color is a search priority, and wins for either color are valid results.
3. Regenerate the legal moves in both checkers. Collect results, reject conflicting outcomes and keep the smaller valid JSON for each identical history. Assemble a root where possible. White strategies can compose multiple levels of trees. Black strategies can additionally use the compact [DAG assembler](README.md). An open count of zero for a supplied subset does not prove its parent. Look for a separate verified root result.
4. To resume a failed transfer or worker, repeat the exact command including the same name. The plan, job hashes and completed workers are preserved. An interrupted worker restarts its batch. For a larger budget or different input use a new name. The new run can reuse completed strategies. If the client disconnects, rerun it to finish collection.

The rank table lists input count, each engine's certificate count and milliseconds, and total worker milliseconds on newer runs. Per-worker timers exclude the SSH transfers, global validation and root assembly. In a signed row the second field is +1 for a win by the side to move and −1 for its loss. Unknown positions appear in the open list. No timeout or incomplete search is treated as a draw.

## Measured results

We used four occupied GB10 systems. The controller split [178 targets](match/) under 1.c4 Nc6 2.g4 across the four ranks. These were selected for being difficult after prior search. CPU used three DFPN processes per worker, profile 16, scale 4. CUDA used counter128. Both received 32 million slots per position. We started with an empty coordinator library for this comparison.

| Rank | Jobs | CPU checked | CPU seconds | CUDA checked | CUDA seconds |
|---|---:|---:|---:|---:|---:|
| A | 45 | 3 | 48.008 | 0 | 7.310 |
| B | 45 | 1 | 45.320 | 1 | 8.368 |
| C | 44 | 2 | 43.431 | 2 | 8.443 |
| D | 44 | 1 | 40.797 | 0 | 7.558 |

The engines agreed on the two cases both solved. Across 5,345,310,380 CPU and 752,632,520 GPU expansions, the union gave six Black wins and two White wins. The eight selected proofs total 171,697 nodes. CUDA contributed one unique counterexample that rules out an attempted continuation. Both sides were still missing evidence at the requested root. The initial comparison includes a redundant second CUDA replay in its timer. The overlap test stops the CUDA timer when the service client returns after both checked replays.

A [separate opening run](knight/) at 4.1 million slots per position reproduced 12 of 22 Black wins using CPU and nine using CUDA. Nine of those checked trees were [smaller](knight/diffs) than our earlier versions. Replacing them reduces the sum from 683,351 to 681,208 nodes. No claim of global minimality is intended. After loading our existing 15 verified wins, we ran the seven remaining jobs at 32 million slots per engine. Neither engine established another second move. The verified count remains **15/22**.

## Repeat the measurement

For an independent search use an empty state directory for each worker. The offline checker needs neither the private state nor GPU services.

```sh
p=bench/deterministic/week/bridge
cat "$p"/match/*/keys.tsv | cut -f1 | LC_ALL=C sort >targets
./proof --targets targets --threads 3 --slots 32000000 --run match32 black "$(cat "$p/data/anchor")"
bash "$p/check-cluster.sh" "$PWD/build/cluster-bin"
```

The service has an existing local leaf index. An independent build can have different hit rates. The included proofs are sufficient to verify the outcomes offline. A failed reproduction, rejected proof or unavailable index does not establish any outcome. These tests establish neither the fastest configuration nor an estimate of time to solve 1.c4.

## Overlap and worker count

We replayed the same 178 jobs on the same ranks with identical slot budgets and checked every resulting certificate byte against the stored files. This comparison times each worker from local job preparation through proof checking. The slowest worker time estimates the time spent waiting for compute. It excludes controller startup, transfers, final collection and assembly. It does not measure time to solve the opening.

| Schedule | CPU processes per worker | Slowest worker, seconds | Relative to sequential |
|---|---:|---:|---:|
| CPU then GPU | 3 | 56.651 | 1.00× |
| Concurrent | 3 | 47.121 | 1.20× |
| Concurrent | 6 | 28.970 | 1.96× |
| Concurrent | 8 | 24.445 | 2.32× |
| Concurrent | 10 | 25.367 | 2.23× |

Reversing the order on each worker gave [26.686 seconds with eight and 26.711 seconds with ten](repeat/summary.csv). The 25-millisecond gap is negligible. The default uses eight CPU processes to preserve headroom. The eight-process runs were 2.12–2.32× faster than the initial sequential configuration. That comparison changes both scheduling and process count. Overlap by itself gave 1.20× with three processes. All seven runs per machine reproduced the same proofs byte for byte. Neither setting resolved a new opening reply.

These are short measurements on occupied hardware. Ranks A and C tried concurrent before sequential, B and D the reverse. The six-process trial ran last in that group. We then tested eight and ten with alternating order. The [measurement table](overlap/summary.csv) includes CPU utilization from the change in /proc/stat and GPU utilization sampled with nvidia-smi every 500 ms. The counters include other processes. The CUDA clock includes queueing. Sampling on B yielded fewer records than a strict two samples per second would predict. Available memory was sampled only at the start and end. Neither the counters nor memory snapshots give a kernel efficiency measure.

To repeat, use the same resident services and the local worker binary path in w. Set owner to its service directory and id to the corresponding A, B, C or D. Run on all four ranks with the same inputs as above.

```sh
bash "$p/overlap.sh" "$w" "$owner" "$PWD/first" "$id"
bash "$p/overlap.sh" "$w" "$owner" "$PWD/more" "$id" more
bash "$p/overlap.sh" "$w" "$owner" "$PWD/reverse" "$id" reverse
bash "$p/utilization.sh" | cmp - "$p/overlap/summary.csv"
bash "$p/utilization.sh" "$p/repeat" repeat | cmp - "$p/repeat/summary.csv"
```

## What would improve this experiment

Search quality still limits the opening result. [Recovering strategies from incomplete CUDA trees](../recovery/) supplied 26 extra verified ancestors on one workload and left every opening target open. The standalone kernel runs one block per position. Broader scheduling and the cost of rechecking recovered results both need measurement.

The controller moves task lists and compressed proof streams over SSH. It does not maintain a transposition table across GPUs or issue RDMA reads during search. Each machine has its own memory. The peak AI figure on [NVIDIA’s DGX Spark specification](https://www.nvidia.com/en-us/products/workstations/dgx-spark/) describes FP4 calculations. It does not predict the rate of irregular tree traversal, move generation, or independent replay.

A relevant comparison is the [SPOTS benchmark on Sprouts](https://arxiv.org/pdf/2511.10339#page=18). At 1,024 CPU cores the authors measured 99.2% utilization and about 333× speedup. Their parallel search performed more iterations. That study motivates measuring both resource use and completed proofs. The game, hardware and workload differ from ours.
