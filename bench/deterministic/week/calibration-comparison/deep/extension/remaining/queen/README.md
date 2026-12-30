# White's fourth move after 3.g4 Bxg4

The [deeper comparison](../) suggested **1.c4 b5 2.cxb5 d6 3.g4 Bxg4 4.Qc2** under the flat profile. Black must play **4...Bxe2**. White has five captures. We checked every immediate Black response to each of them as an independent search. The [37 verified White wins](checked.tsv) cover 37 of the 69 histories. None covers an entire fifth move.

| White move | Checked White wins | Legal Black replies | Still open here |
|---|---:|---:|---:|
| 5.Kxe2 | 14 | 21 | 7 |
| 5.Bxe2 | 12 | 21 | 9 |
| 5.Nxe2 | 10 | 21 | 11 |
| 5.Qxh7 | 1 | 3 | 2 |
| 5.Qxc7 | 0 | 3 | 3 |

Small proof counts favor easy replies. The original selector preferred 5.Bxe2. Both 5.Kxe2 and 5.Qxh7 now deserve independent tests for different reasons. The former has the most verified successes and the latter needs just two more successes to settle 4.Qc2.

## What the four machines did

A first CUDA pass with the counter policy found 34 wins. Retrying with a 12-million-slot budget added two. Switching successively to material, bands and negamax on the remaining roots added none. The last counter pass spent 43 million slots per search limit, and no root qualified for the configured 96-million retry. A native CPU search of the remaining 33 positions at 14.1 million slots with weighted profile 16 and scale 4 added **5.Bxe2 g6**. The CPU and GPU faced different positions, policies and budgets. This is an incremental coverage experiment. It cannot establish a hardware speed ratio.

The four rank folders contain [scout measurements](../../../../../gpu/), prefixed with the trial name. The wall files give trial, elapsed seconds, client peak KiB and exit code. Client RSS excludes the resident GPU service. CPU raw rows and paths use the [comparison format](../../../../), with elapsed seconds, user seconds and peak KiB in timing. Each compressed file contains full tree certificates for the successes on that rank. Independent replay from the opening checks all 28,586 expanded nodes.

## Reproduce on Linux

From the repository root use the [week build](../../../../../build.sh). Ordinary replay requires no CUDA service.

```bash
week=bench/deterministic/week
q=$week/calibration-comparison/deep/extension/remaining/queen
t=$(mktemp -d)
bash "$week/build.sh" "$t/tools"
bash "$q/replay.sh" "$t/tools" "$t/replay"
```

For a fresh search set OWNER to a running [resident service](../../../../../gpu/). Run one rank 0 through 3 per worker. Collect each public directory as rank0 through rank3 under a common directory. The optional third replay argument selects that directory. The published inventory is a regression test for the recorded settings.

```bash
rank=1
bash "$q/search.sh" "$t/tools" "$OWNER" "$rank" "$t/new-$rank"
# After collecting the four public directories
bash "$q/replay.sh" "$t/tools" "$t/fresh" "$t/collected"
```
