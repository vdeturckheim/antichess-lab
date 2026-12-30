# Reusing the 11.Raa3 policy in the 11.Rh6 proof

**A verified donor cut mean time to a checked proof from 66.75 s to 39.31 s, a 1.70× speedup on this position.** [Both pairs](times.tsv) improved. The first went from 67.52 s to 40.41 s. In reversed order, the donor run took 38.21 s and the run without one took 65.98 s. Completion alone improved 2.52×, from a mean of 45.93 s to 18.20 s. Every run passed independent array and bitboard replay.

After **14.Na3 Kd7 15.cxd7 a6 16.dxc8=N**, Black has the move. White wins from both opening histories. This test fixes the [11.Rh6 line](../../) as the target and uses [11.Raa3](../../../king/) as the source. The different surviving White pieces prevent immediate reuse at move 16. The earlier [comparison](../overlap.tsv) found 2,551,715 shared positions farther down the proof, with three conflicting White choices. See the [reverse experiment](../../../king/reuse/) for the opposite direction.

## What the timers measure

We used one low-priority CPU process at a time on one GB10 system with shared workloads, GCC 13.3 and the packed CPU completion tool. Each trial uses the same 896 pilot histories, 45 million guide-step limit, order of table directories and verifier programs. Each starts a fresh process with a bounded 512 MiB table file cache. **Cold** means the completion engine has no donor. **Warm** means it first reads the existing plain UCI donor strategy and indexes its choices by exact board, turn and en passant state. The kernel page cache was left alone.

The 4,211,243 donor states supplied 2,643,566 additional move suggestions. Each pilot decision takes precedence over donor moves. Recovery clears the visited set before the target search. The replay programs use the target's full history and independently reject missing choices, cycles and draw hazards. No donor verdict or clock is imported.

The finish timer includes reading and indexing the donor, consulting tables and writing the new stream. Verified time adds serial array and bitboard replay. Building the tools, finding the original pilot, decoding archives, establishing the donor and computing file digests are outside this measure. The result addresses completion when a verified policy is already available. The trial does not measure the cost of discovering an opening from scratch.

The [raw results](results) contain run and mode, then three groups of elapsed seconds, user CPU seconds, peak resident KiB and exit status. The groups are finish, array and bitboard. Next come guide steps, guide plans, distinct states, choices, internal microseconds and the SHA-256 digest of the stream. [Diagnostics](diagnostics) report the number of donor hints. Both runs within each mode produced identical bytes. The warm stream has 121 fewer states and 62 fewer White choices, with unchanged maximum continuation length. The [signatures](warm.sign) use −1 because the player to move loses.

## Verify the two outcomes offline

Run at the checkout root on Linux with C++23 and zstd with patch support. The stored patch reconstructs the warm stream from the original target proof and is used only for replay.

```bash
week=bench/deterministic/week
d=$week/armsprint/bh3/rh6/knight/reuse
p=$week/recovery/strike/ten-g3/pilot
t=$(mktemp -d)
bash "$week/build.sh" "$t/week"
bash "$week/recovery/pawn/nh4/build.sh" "$t/week" "$t/white"
bash "$d/replay.sh" "$t/white" "$t/offline"
```

## Repeat the search and timing

Use local antichess WDL and DTZ directories in WDL. The [preparation script](prepare.sh) extracts the target plan, decodes the other line's strategy, checks input digests and verifies the donor. The [measurement script](measure.sh) has no access requirement for the target's existing strategy. Only its 896 pilot histories are supplied to the solver.

```bash
PILOT_CACHE=1 bash "$p/build.sh" "$t/pilot"
bash "$d/prepare.sh" "$t/white" "$t/input"
bash "$p/pin.sh" "$d/files.sha256" "$t/tables"
export WDL="$t/tables"
in=$t/input
nice -n 17 bash "$d/measure.sh" "$t/pilot/finish-small" "$t/white" \
  "$(cat "$in/target")" "$in/plan" "$(cat "$in/donor")" "$in/src/1.dag" "$t/run"
awk -f "$d/summary.awk" "$t/run/results"
```

Two observations per mode on one pair of highly overlapping proofs cannot predict an opening-level speedup. The order reverses once to expose large drift. Unrelated machine activity and prior page-cache contents can still influence timings.

The file list covers the tables opened in separate instrumented repeats that reproduced the timed streams. The timed runs used the full local collection. Only checksums are supplied. The cached Rust guide used for both modes predates the optional missing-table trace logging. The C++ donor code, compilation flags and binary were identical between modes.

To compare actual decisions, run the following after offline verification. The comparison first reproduces the original cross-root counts. Then it compares the two target policies and the donor against the new target.

```bash
bash "$d/compare.sh" "$t/offline" "$t/compare"
```

The [two target strategies](same-root) differ at only three of their 2,357,476 shared White decisions. After reuse, [all 1,611,835 shared decisions](donor-warm) agree with the donor. The bulk of the saving came from repeating less guide work, with 5,499,802 steps instead of 13,192,549. Both verified proofs still span more than 3.7 million states and reach 201 plies.
