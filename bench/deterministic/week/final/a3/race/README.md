# Does one CUDA batch speed up a complete 3.a3 proof?

**A small change to the CPU search order removed most of the apparent CUDA advantage.** In 16 balanced repeat runs the CPU averaged **52.77 s** and the hybrid **53.76 s** to produce and independently verify a full Black win after **1.c4 b5 2.cxb5 d6 3.a3**. Both approaches always succeeded. The difference was small compared with variation between runs. The fastest CPU repeat took 44.51 s on worker 2. The fastest hybrid repeat took 45.79 s on worker 1.

This is a retrospective comparison on [one solved branch](../). The other [nine positions](../siblings/) resisted the initial CPU search. We have no basis for predicting overall 1.c4 proof time from 3.a3.

## The repeat test

Each worker ran two trials of each method. Workers 0 and 2 ran hybrid, CPU, CPU, hybrid. Workers 1 and 3 ran the opposite order. The hybrid used the same counter128 policy everywhere.

| Worker | CPU times, s | Hybrid times, s | CPU mean / hybrid mean |
|---|---|---|---:|
| [0](rank0/repeat-results.tsv) | 49.71, 57.73 | 62.65, 54.38 | 0.918 |
| [1](rank1/repeat-results.tsv) | 53.23, 54.41 | 45.79, 47.00 | 1.160 |
| [2](rank2/repeat-results.tsv) | 54.62, 44.51 | 54.86, 55.62 | 0.897 |
| [3](rank3/repeat-results.tsv) | 54.93, 53.00 | 57.79, 52.00 | 0.983 |
| **All eight per method** | **52.77 mean** | **53.76 mean** | **0.982** |

Each method produced the same strategy digest on all eight of its runs. The CPU strategies had 312,308 expanded nodes. The hybrid strategies had 283,399. Two independent rule implementations regenerated and checked every proof from the starting history. The [original certificate](../moves.zst) is smaller still, with 237,076 nodes.

## How we found the scheduling effect

Every trial began with a fresh CPU library and one DFPN attempt. This produced 44 saved subtrees and ten gaps. We kept the initial graph and used at most 25 more CPU trials to complete the root. Both CPU limits and trial counts concern the main repair process. Optional batch work is additional. The single-threaded **cpu** baseline resumes immediately. It differs from the [uninterrupted control](../siblings/) because restarting reloads the graph and resets the scheduling interval.

| Worker | CPU, s | CUDA then CPU, s | GPU policy | Three CPU threads at 16M, s | Three CPU threads at 64M, s | Delayed CPU, s |
|---|---:|---:|---|---:|---:|---:|
| [0](rank0/results.tsv) | 112.27 | 51.72 | counter128 | 179.05 | 140.59 | 55.98 |
| [1](rank1/results.tsv) | 79.60 | 48.55 | bands128 | 146.00 | 115.55 | 45.65 |
| [2](rank2/results.tsv) | 105.92 | 56.30 | negamax128 | 163.01 | 151.29 | 48.05 |
| [3](rank3/results.tsv) | 90.13 | 54.64 | material128 | 193.82 | 138.21 | 60.46 |

* The hybrid passed the ten gaps to a resident CUDA service at 16 million slots each. It solved one or two gaps. The CPU batches attempted the same ten using three threads, solving six at 16M and nine at 64M. The batch jobs contributed only complete, independently checked trees. The main CPU job always ran single-threaded.
* The [repair scheduler](../../../repair.cpp) periodically retries an ancestor. In the [baseline trace](rank0/traces.tsv) that retry comes before searching **5.Qc2 Kd7 6.Qxc7 Kxc7 7.Ra2** in the 4.gxh3 Nh6 line. It then spends work under 7...Ng4 8.hxg4. Solving a different gap in advance shifts which leaf gets attempted before the retry.
* We tried a CPU-only change after inspecting these traces. **delay** executes one extra ordinary leaf step before restarting the scheduler. It reaches 7.Ra2 before reconsidering 4.gxh3. This cut main CPU expansions from 511,484,166 to 275,350,266. The change also forces an extra library reload. Its benefit on other openings remains untested.

One GPU policy per worker in the first experiment confounds policy and machine. The crossover tests only the delayed CPU and counter128 hybrid on the same machines. Live campaigns remained active. The timer includes subprocesses, service waits, proof reconstruction, both CPU checks and hashing. It excludes service startup and compilation. No CPU endgame files or saved opening strategies were supplied. The GPU service retained its live configuration. Peak RSS measures the timed client process tree as reported by GNU time, which excludes the existing GPU server and does not sum concurrent workers. No standalone GPU search was timed here.

## Reproduce

Run on Linux with the [week dependencies](../../../), Bash, GNU time and a [resident CUDA service](../../../gpu/). A clean service can be built using `bash bench/deterministic/experiments/device/service.sh NEW_DIRECTORY full` on a compatible GB10. Run `./server.full` there and point `OWNER` at that directory. The CPU-only modes accept a dash for `OWNER`. The 480M setting limits how many slots the client requests at once.

```bash
p=bench/deterministic/week
d=$p/final/a3/race
t=$(mktemp -d)
CERT_NODES=2000000 bash "$p/build.sh" "$t/tools"
export RESIDENT_SLOTS=480000000
# Set rank to 0, 1, 2 or 3 on each worker.
nice -n16 bash "$d/pair.sh" "$t/tools" "$OWNER" "$rank" "$t/repeat"
bash "$d/audit.sh"
```

The [audit](audit.sh) checks recorded counters and order and prints the mean comparison. For the initial comparison, run from the repository root.

```bash
mkdir "$t/test"
for tag in $(cut -f2 "$d/rank$rank/results.tsv");do
    /usr/bin/time -o "$t/test/$tag.time" -f '%e %U %M %x' \
        nice -n16 bash "$d/run.sh" "$t/tools" "$OWNER" "$tag" "$t/test/$tag"
done
bash "$d/collect.sh" "$t/tools" "$rank" "$t/test" "$t/evidence"
```

The results columns give worker, method, elapsed seconds, user seconds, peak KiB, exit code, main steps, main CPU expansions, batch expansions, verified batch roots, final tree nodes and SHA-256 of the entire proof row. Repeat results insert run number after worker. Traces prefix the [main trace fields](../) with the method or run number. CPU batch CSV files give method, history, expansions, used slots, kept strategies, pending positions and search seconds. [GPU records](../../../gpu/) use the service fields. Repeat rounds start with the run number.
