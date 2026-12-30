# How fast can we verify the same four fifth moves?

Each trial starts at the [same six histories](../../next16/queen.open) under **1.c4 Nc6 2.Qb3 b5 3.Qxb5 Nb4 4.Qxd7 Qxd7**. A timer starts before enumerating 13 Black choices and 63 White replies. It stops after two independent checkers replay every newly composed winning parent. All modes that obtained four wins proved **5.a4, 5.d4, 5.f4 and 5.g4**. The two knight moves remain open.

| Mode | What ran | Verified parents | Median elapsed s | CPU expansions |
|---|---|---:|---:|---:|
| plain | CPU split, 26.6M slots on every response | 4 | 53.62 | 241,550,438 |
| small | CPU split, 4.5M slots on every response | 4 | 10.37 | 48,327,104 |
| staged | CPU screen at 180k, selected retries at 4.5M | 4 | 7.64 | 31,300,687 |
| cuda | Resident CUDA scout and CPU replay | 2 | 1.93 | 0 |
| hybrid | Same scout, selected CPU retries at 4.5M | 4 | 9.28 | 28,904,059 |
| native | One CPU process, 16k screen, selected retries at 4.5M | 4 | 6.36 | 29,327,196 |

**The native time was 8.4 times faster than the plain baseline on this set.** Three of the 12 GPU misses from the [initial survey](../) took fewer than four million CPU expansions to solve. The nine remaining searches consumed most of the original work. This informed our budget choice, so the six histories are a tuning set.

[screen.cpp](screen.cpp) enumerates legal replies and first tries options with fewer replies. After the small search it prioritizes Black choices with the fewest remaining replies. Within each choice it tests the reply with the largest proof-to-disproof ratio first. Once a required reply resists the larger budget, the scheduler looks for another Black choice. This can miss solutions. Independent history-aware checkers establish every reported win. The C++ version also changes cache size and process overhead, so the experiment does not isolate a single optimization.

## Independent test on harder positions

We then tried [the four outstanding eighth-move histories](../keys) on separate workers. CPU used 24,000 and 12.8M slots, CUDA used bands128 at 96,000, 640,000 and 4.1M. The CPU recovered 738 winning children from 1,549. CUDA found 737 Black wins and 27 White wins. The union gave 741 Black wins. **Neither engine nor the combined witnesses closed any of the four parents.** These are coverage measurements with different budgets. We have no opening-level speedup or sub-week solve time to report.

## Method and reproduction

Each mode ran once per Linux GB10, alongside other search workloads. The first four modes rotated in the order `small hybrid cuda staged`, starting with the rank's entry on each machine. Plain ran last in the rotation and native ran separately after implementation. Four samples per mode provide no reliable ranking of small timing differences. Queue delays are included. There is no charge for compilation, starting the CUDA service or transferring input files. CPU split and native used one search thread each. The GPU-only row still uses CPU work for scheduling, assembly and verification. Its two wins do not meet the four-win target.

The directories named 0 through 3 contain measurements, search logs and verification summaries. The five measurement columns give mode, verified parents, CPU probes, CPU expansions and elapsed seconds. CPU log columns are history, expansions, slots used, exported trees, missing continuations and seconds. The native log appends slot cap, proof number and disproof number. [audit.sh](audit.sh) checks totals and agreement across workers. [deeper/check.sh](deeper/check.sh) replays the harder test from archived witnesses. The [parent replay](../replay.sh) separately verifies the opening results from the original archive.

```bash
d=bench/deterministic/week/recovery/qb3-b5/race
t=$(mktemp -d)
bash "$d/audit.sh"
bash "$d/deeper/check.sh" "$week_bin" "$t/deeper"
bash "$d/build.sh" "$week_bin" "$t/screen"
export SCREEN="$t/screen"
parents="$d/../../next16/queen.open"
root=$(head -1 "$parents"|cut -c1-33)
for mode in native small staged plain;do
    bash "$d/race.sh" "$week_bin" "$t" "$root" "$mode" "$parents" "$t/$mode"
done
# With a resident service, set owner to its absolute directory.
for mode in cuda hybrid;do
    bash "$d/race.sh" "$week_bin" "$owner" "$root" "$mode" "$parents" "$t/$mode"
done
```

For each deeper rank, feed its line of `../keys` to `"$SCREEN" 24000 12800000 "$t/graph"` on standard input, redirecting stdout to the proofs and stderr to the CPU log. Replay both outputs before using a result. The timing wrapper assumes three further nonpromotion plies and Black-to-move parents sharing a common prefix.
