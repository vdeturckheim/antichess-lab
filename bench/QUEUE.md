# Scheduling antichess proof searches on the GX10

The [fixed split](BATCH.md) happened to put every black double pawn
push on the CPU. All six two-ply roots solved by DFPN and missed by
CUDA negamax at two million slots followed such a push. This is a
post-hoc observation on one population. It suggested a routing experiment.

## One queue, two consumers

All three queue policies shuffle the input for each trial with a common
seed (42 + trial). Twenty CPU workers take roots from one end. Each of
192 persistent CUDA blocks takes a root from the other end and searches
it with 128 threads. The two claim counts fit in one managed 32-bit word.
System-scope atomics keep a CPU and GPU claim from taking the same root.
Search trees stay private. The host checks the number of claimed roots
against GPU activity and independently replays certificates in the original
input order.

- **Queue** uses the shuffled order directly.
- **Priority** puts double pushes at the CPU end. CUDA can take them
  when other work runs out.
- **Reserve** excludes those pushes from GPU claims. The CPU can still
  claim any remaining work. The generator records a FEN en passant
  square after every double push, even when no capture is legal. A FEN
  producer that suppresses these squares would change this policy.

The CPU and CUDA controls and the original even split keep generator
order. The CUDA policy is negamax throughout. Timings include shuffling,
scheduling, search, transfer and independent verification with JSON
serialization. Each row uses a warmup and three measured runs on the same
machine. Mode order rotates. The slot budget is per input, including
unexpanded siblings. Unresolved inputs remain unknown.

## Results

Each cell gives verified inputs and median batch milliseconds at two million
slots per root. Ranges show changes in coverage across the three trials.

| Policy | All 400 two-ply openings | 400 three-ply samples |
|---|---:|---:|
| CPU DFPN | 82 / 1,039 | 115 / 998 |
| CUDA | 76 / 776 | 107 / 786 |
| Even rows on GPU | 82 / 548 | 112 / 515 |
| Queue | 77–78 / 666 | 107–113 / 669 |
| Priority | 79–80 / 691 | 112 / 627 |
| Reserve | 82 / 527 | 112 / 608 |

Reserve reproduced the full CPU outcome vector on the original population
in every measured run. It assigned exactly 240 inputs to CUDA each time.
The GPU reached its cap, so the reservation rule determined this split.
The margin over the fixed split is small compared with run-to-run variation.

For the new sample we drew one legal third move per two-ply root using
MT19937 seed 1729 modulo the legal move count. These 400 lines include
396 distinct FENs. This tests a different ply of the same openings.
Every proof found by any GPU or mixed policy was also found by CPU at
two million slots. On the new inputs reserve sent 273 to CUDA, consistently
missing three CPU results. The unprioritized queue varied by six results.
No conflicting verdicts were observed.

A follow-up CPU budget check found 111 verified inputs in 499 ms at
[1M slots](results/third-half.csv) and 112 in 595 ms at
[1.2M slots](results/third-time.csv). That puts the CPU close to reserve
on both time and coverage. The 112-result sets overlap on 111 inputs.
The earlier two-ply speedup does not establish
a general gain for dynamic scheduling or single-position latency.

Run `bench/queue.sh` from the repository root on a GX10 with CUDA 13.
The queue requires concurrent managed access. Raw [two-ply](results/replies-queue.csv)
and [three-ply](results/third-queue.csv) trials include GPU assignment counts
and outcome strings in generator order. Trial zero is warmup.
