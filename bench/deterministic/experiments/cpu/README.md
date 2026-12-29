# Changing DFPN effort on the d6 branch

After **1.c4 b5 2.cxb5 d6**, two changes to CPU search each recovered 99 of
110 known White wins, up from 97 at four million tree slots per key.
**No remaining third reply was closed.** This is a tuning experiment on known
positions. Its most promising use is a second search order after a failed
first pass.

## Paired trial

The [four-way run](results/adaptive.csv.gz) kept 18 cache bits, scale 6,
a 96-ply White-directed search, the original legal move order and a separate
full opening replay. Two low-priority workers ran on one Linux GB10 host.
The profile order reversed on even rows. Times sum individual process wall
seconds, including failures and independent replay on successes. Two jobs
can overlap. Other work on the machine makes small timing differences noisy.

| Profile | Wins / 110 | All expansions | Seconds | Expansions on 97 shared wins | Seconds on 97 | Replay nodes on 97 |
|---|---:|---:|---:|---:|---:|---:|
| B, original | 97 | 63,929,266 | 12.16 | 12,545,685 | 2.81 | 186,802 |
| 3, relative material | 99 | 62,677,843 | 12.98 | 14,905,139 | 3.53 | 155,961 |
| 14, relative + opponent slack | 99 | 61,840,602 | 10.85 | 14,033,516 | 3.06 | 154,670 |
| 16, relative + asymmetric slack | 99 | 63,121,169 | 10.25 | 15,782,374 | 3.15 | 209,538 |

B was fastest on the shared wins. Profile 14 cut their total proof size by
17.2% while expanding 11.9% more nodes there. It also proved **3.a4 Kd7**
and **3.Na3 Qd7**. Profile 16 added **3.a4 Kd7** and **3.f4 h5** to B.
The union is 100/110, with separate budgets. The [three extra certificates](results/extras.tsv.gz)
use profile 14 for the first two and 16 for the last. All were already known.

## Method and controls

* B assigns positive implicit sibling costs of 2 to the power of
  floor(6 × own pieces / 16). Profile 3 uses the exponent
  floor((6 × own pieces − 3 × opposing pieces + 24) / 16), clamped to 0–10.
  The weights guide unresolved moves only.
* When the runner-up cost is at most 1.5 times the best cost, profile 14
  lets the current opponent choice spend an extra half of the runner-up
  cost before switching. Profile 16 adds that whole cost for White and
  one eighth for Black. The inherited threshold still caps this increase.
  Neither change skips a legal reply. The [source](relative.inc) includes
  the other prior and threshold ablations.
* [Initial sweep](results/sweep.csv.gz) and [paired repeat](results/repeat.csv.gz)
  used the same known cohort. The sweep also discounted wide AND sums by
  two at opponent nodes (D2) or both sides (D3). These recovered only 54
  and 39 wins respectively. [Slack tuning](results/tune.csv.gz) used the
  13 baseline misses. These are exploratory comparisons with selection bias.
* The [109 remaining keys](results/fresh.csv.gz) yielded zero White proofs
  under B and 3 at 4M each. For each profile we ranked the final PN divided
  by the square root of DN, ascending. We selected seven low-ratio keys
  while the last trials were still running. After 3.a3 a5 and 3.a3 a6 the
  forced b5a6 produces the same board, so we retained just the former. [Seven probes](results/near.csv.gz) at
  24M each and [two more](results/push.csv.gz) at 80M each on 3.Qc2 f5
  and 3.b4 f6 also failed. The last batch contained the lowest ratio under
  profile 3, [3.f4 g6](results/g6.csv.gz), also unknown at 80M under both
  B and 3. [A four-profile trial](results/latency.csv.gz)
  on the seven at 4M found no wins. Low residual PN did not predict a quick
  finish in this sample. All these results remain unknown.

## Reproduce

Use Linux, Bash 5 and a C++23 compiler (measured with GCC 13.3). From the
repository root, choose a new scratch directory. No engine files are modified.

```bash
d=$PWD/bench/deterministic/experiments/cpu
nice -n 15 bash "$d/rerun.sh" /tmp/antichess-dfpn-study
gzip -dc "$d/results/extras.tsv.gz" | /tmp/antichess-dfpn-study/v1/check
```

For a custom White-to-move d6 cohort, run inside the resulting scratch directory.

```bash
bash "$d/bench.sh" /path/to/keys.txt new-run 4000000 B 14 16
```

The checked-in CSVs record attempted keys, counters, slot limits, residual
proof and disproof numbers and local search timings. The initial sweep
predated external replay timings. The rerun uses the final common driver
and includes that column for every set. The verifier replays the opening
history and certificate independently. Timeouts and excluded cycles never
count as a draw or win.
