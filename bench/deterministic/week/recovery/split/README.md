# Splitting narrow GPU batches after 1.c4 Nc6

**Wider batches verified more parent outcomes per second. Direct search
proved more of the requested positions.** On this mixed workload the wide
pass returned 5.22 verified parents/s versus 3.42 for direct CUDA search.
All 25 parent histories it solved were also among direct search's 32.
No approach resolved any of the nine hard 4.Qxb5 histories in `scoop9`.
There is no new opening verdict here.

## Results

One GB10, 114 distinct input histories per method. Two passes in reversed
method order on a shared worker. The rate divides verified parent outcomes
in both passes by their total wall time. Each pass independently started
from the same histories without inheriting any proofs.

| Method | Distinct parents | Outcomes in both passes | Wall seconds | Search kernel seconds | Parents/s |
|---|---:|---:|---:|---:|---:|
| Direct | 32 | 64 | 18.733 | 13.357 | 3.42 |
| Wide | 25 | 50 | 9.581 | 3.752 | 5.22 |
| Adaptive | 26 | 52 | 12.203 | 5.340 | 4.26 |
| Select | 26 | 52 | 12.112 | 5.795 | 4.29 |

| Inputs | Side to move | Slots per original parent | Direct | Wide | Adaptive | Select |
|---|---|---:|---:|---:|---:|---:|
| full21 | White | 2,048,000 | 6 | 4 | 3 | 3 |
| witness19 | Black | 2,048,000 | 16 | 12 | 15 | 15 |
| covered11 | White | 3,400,000 | 9 | 8 | 7 | 7 |
| missing13 | Black | 3,400,000 | 1 | 1 | 1 | 1 |
| stalls14 | Black | 3,000,000 | 0 | 0 | 0 | 0 |
| deep27 | Black | 1,600,000 | 0 | 0 | 0 | 0 |
| scoop9 | Black | 4,800,000 | 0 | 0 | 0 | 0 |

The last three sets account for much of the wall-time difference. Excluding
them after the fact narrows the wide advantage to 8.62 versus 6.89 parents/s.
The direct arm was fastest on witness19 at 18.29 parents/s. A reasonable use
of splitting is a quick initial survey when many parents are eligible.
For a specific unresolved opening branch, these runs favor retaining a
direct search budget.

The direct arm spent 10.98 s in pass one and 7.75 s in pass two. Wide took
5.07 and 4.51 s. Background work, test order and GPU clocks could all affect
these short timings. A separate [half-budget direct rerun](half/summary.csv)
produced 29 distinct outcomes at 3.20 parents/s. It ran later under different
load. There is no fixed hardware speedup estimate from these observations.

## What was compared

The native [dispatcher](dispatch.cu) keeps one bounded CUDA arena for all
waves of one trial. Every arm uses the same 128-thread block per job, counter
policy, search kernel and recovery packer. Only scheduling changes. The
per-trial ceiling is the input count times the listed slot allowance. Splits
divide the remaining budget among the next jobs, rounding down. Across both
passes each arm had a ceiling of 583,840,000 slots and spent within 3,380 of
that ceiling. Allocated slots, expanded nodes and elapsed seconds are different
quantities. A solved job can leave most of its allocation unused.

- **Direct** searches each original history in one block.
- **Wide** enumerates legal children until it has at least 64 disjoint jobs or
  reaches three plies. It distributes the ceiling evenly across that frontier.
- **Adaptive** spends one eighth of the budget on each original parent. From
  unfinished searches it follows one proposed Black strategy and keeps every
  required White reply to four plies. A second wave receives the safe gaps.
- **Select** does the same pilot. It prioritizes parents with few gaps,
  admitting whole groups up to 80 jobs. The first group can exceed 80.

Timing includes process and CUDA startup, planning, search, extraction,
composition, both CPU replays and shutdown. CUDA event times cover the search
and pack kernels separately. Repetition, unsafe draw histories and overflows
cannot supply a verdict. The CPU composer regenerates the legal responses
before returning an outcome. Missing obligations remain unknown. Two CPU
checkers replay every accepted tree from the initial position. No rejection
or overflow occurred in the paired runs.

`full21` covers Black's legal fourth moves after 2.Qc2 f5 3.Qxf5 b5 4.Qxb5.
Its verified outcomes were wins for White, ruling out those Black moves.
The single `missing13` result was a Black win that still left another reply
open at its parent. These counts measure complete outcomes at the requested
histories. They are neither independent opening discoveries nor a percentage
of 1.c4 solved.

[cohorts.sh](cohorts.sh) reconstructs five existing lists and two derived
sets from the recovery archives. The latter start from parents seen at
least five times in a frontier. We regenerated their legal moves and checked
which history keys appeared in six frozen proof files. The 11 parents with
every reply represented form a reproof control. The 13 child histories from
nine parents with only one or two missing replies form a harder set. Archive
membership was used for selection only, with no archive lookups during trials.

## Reproduce on Linux

The compact evidence includes [measurements](results/metrics.csv),
[wave costs](results/waves.csv), [per-trial outcomes](results/wins.tsv)
and 52 distinct proof trees. Replay only needs a C++23 compiler and standard
GNU tools. It checks 41,542 proof nodes, including alternative certificates
for the same history.

```sh
s=bench/deterministic/week/recovery/split
bash "$s/replay.sh"
```

The CUDA rerun requires the week tools, nvcc, Bash, zstd and sufficient memory.
The trial checks for 42 GiB available host memory before each wave as headroom
on a shared unified-memory worker. The arena holds 46 million nodes each for
the tree and packed buffer, plus pending counters. The default architecture
is sm_121. All output goes under a fresh directory.

```sh
t=$(mktemp -d)
bash "$s/../../build.sh" "$t/tools"
bash "$s/build.sh" "$t/dispatch"
bash "$s/cohorts.sh" "$t/tools"
bash "$s/run.sh" "$t/tools" "$t/dispatch" "$t/paired"
bash "$s/lean.sh" "$t/tools" "$t/dispatch" "$t/half"
bash "$s/replay.sh" "$t/tools" "$s/half"
```
