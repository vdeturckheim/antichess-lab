# Completing a winning proof through table exits

The [19...g6 line](../ne7/) left [eleven White-to-move positions](../ne7/g6.keys). Rebuilding these eleven proofs independently took **182.4 s** in a sequential CPU run. Both verifiers accepted every full opening history, and the regenerated streams matched the original [hashes](proofs.sha256). The [parent certificate](../ne7/1.zst) connects the endgames to the earlier opening. These eleven positions alone say nothing about the other replies to 1.c4.

The first history ends with 32...Rf7. With a five-piece cutoff, the pilot proposes **33.Nxf7 f4 34.Rg2 f3 35.a4 fxg2**. White offered a rook to the last Black pawn. The pilot expanded 937 positions. Producing the rest of the strategy required 44,541 White decisions in a graph of 72,463 states. The longest verified continuation from 32...Rf7 is 88 plies.

For large runs, [save and resume an incomplete proposal](RESUME.md). For a complete traversal with a quiet-clock failure, [locate the risky decisions and replace a subtree](REPAIR.md). The replay checks remain mandatory. [Compact indexing](memory/) reduced peak memory on a larger proof by 56%.

## Replay the small example offline

From the checkout root on Linux, the quick check needs Bash, C++23, awk, sed and zstd. It uses the [array and bitboard verifiers](../../../pawn/nh4/build.sh). Each replays the shipped [move stream](example.zst), including the opening prefix, and must also reject a truncated stream.

```bash
week=bench/deterministic/week
p=$week/recovery/strike/ten-g3/pilot
t=$(mktemp -d)
mkdir "$t/checkers"
bash "$week/shortcut/build.sh" "$t/checkers/jobs"
bash "$week/recovery/pawn/nh4/build.sh" "$t/checkers" "$t/checkers/white"
bash "$p/test.sh" "$t/checkers" "$t/check"
```

## Rebuild proofs from positions

For generation, add Cargo, a recent Rust toolchain, Bash 5, GNU time and local [Lichess antichess tables](https://tablebase.lichess.ovh/tables/antichess/). No GPU is needed. Set `WDL` to a colon-separated list of absolute table directories. For a fresh installation, the following optional commands use the repository's downloader with the [39-file example list](example.sha256). Use `tables.sha256` in place of `example.sha256` for all eleven cases. The files remain outside the repository.

```bash
mkdir "$t/get"
cp "$p/../../../forcing/guide/fetch.sh" "$t/get/"
cp "$p/example.sha256" "$t/get/tables.sha256"
bash "$t/get/fetch.sh" "$t/wdl"
export WDL="$t/wdl"
```

Build the solver and run the small positive and negative tests. Regeneration also checks that a one-step budget, a malformed move and an invalid threshold cannot yield a verified stream.

```bash
bash "$p/build.sh" "$t/plain"
bash "$p/test.sh" "$t/plain" "$t/test" --regenerate
```

To run a White-to-move history, pass a full UCI history beginning with `x`, a fresh output directory and the largest piece count for a provisional table exit. The remaining arguments are DFPN slots, guide step budget, profile and scale. The example shows the defaults.

```bash
key=$(head -1 "$p/../ne7/g6.keys")
bash "$p/run.sh" "$t/plain" "$key" "$t/one" 5 7000000 5100000 13 6
```

Only `verified/` holds a completed result. It contains `1.dag`, the key and availability in `manifest`, and the two checkers' common result in `sign`. The sign fields give the history, side-to-move result, unfolded visits, distinct states, choices and longest continuation. A failed attempt leaves diagnostics. A missing table, unresolved cycle, exhausted budget or failed replay gives no verdict.

For the complete comparison use the [312-file set](tables.sha256) covering two to five pieces. The script creates a private directory of links and checks every file before running. It reconstructs each input separately, then checks all [verification records](sign.tsv) and proof hashes.

```bash
bash "$p/g6.sh" "$t/plain" "$t/all"
```

### Reusing a transposition

After the forced bishop capture in cases 9 and 10, the positions agree. In case 9 the bishop moves from b2. In case 10 it moves from b4. Replacing the first choice and then replaying every continuation from the new history took [5.19 seconds](reuse.tsv), compared with 28.15 seconds to solve case 10 from scratch. Reuse assumes the donor proof is already available. The unmodified first move failed replay.

```bash
key=$(sed -n '10p' "$p/../ne7/g6.keys")
bash "$p/run.sh" "$t/plain" "$key" "$t/reused" --reuse "$t/all/bundle/9.dag" b4c3
cmp "$t/reused/verified/1.dag" "$t/all/bundle/10.dag"
```

## How it works

1. [The pilot](pilot.cpp) uses [shared DFPN](../../../../alternatives/d5/) with a search cutoff of 90 plies. A favorable WDL probe at a threshold of three to six pieces can end a proposed branch. Missing probes permit further search. A repetition, depth exclusion or unfavorable label never certifies a result.
2. For a White strategy, the extractor merges occurrences by board, side and relevant en passant state. Starting with terminals and provisional exits at rank zero, it admits a White node with one ranked successor and a Black node when every successor has a rank. A cycle with no exit stays unresolved. The [candidate histories](example.plan) include the incoming edges of transpositions.
3. For the same strategy, [completion](finish.cpp) checks that the prescribed White moves are legal and mutually consistent. The [endgame guide](../../../forcing/guide/) tries material reductions, distance to the next pawn move or capture, and bounded search. It emits White moves at first visits and explores every Black response. A repeated active state fails.
4. Independent CPU verifiers regenerate the legal antichess moves, including all compulsory captures, en passant and all five promotions. They check non-royal kings, terminal positions, cycle safety and the quiet-move clock. Neither verifier consults a table.

## What dominated time

The [sequential run](times.tsv) on a shared GB10 Linux system used one low-priority CPU process at a time, GCC 13.3 and Rust 1.97. The solver used profile 13 and scale 6. The pilot took about 2.1 seconds across all eleven positions. Completing the strategies took 153.6 seconds, and the two replays took 26.4 seconds. Peak resident memory of a single stage was 768,320 KiB. Concurrent activity and heterogeneous CPU cores affect elapsed times.

**Cutoff tradeoff.** On the first history, switching from a four-piece to a five-piece exit cut pilot expansions from 13,717 to 937. Both took roughly 1.5 seconds through verification. The six-piece pilot expanded just one position but completion reached an unavailable probe after 482,586 guide steps. This failure concerns the pinned local coverage. It cannot establish a result about that position. The [paired trials](levels.tsv) use a [separate 76-file list](levels.sha256), including the six-piece KRNPPvP WDL file.

**File cache.** An optional [bounded cache](../../nxh3/cache.rs) reads individual files of at most 20 MiB into memory with a 512 MiB total cap. Larger files use normal reads. WDL labels and DTZ rounding stay unchanged. In the [paired runs](cache.tsv), the mean time through verification fell from 1.48 to 0.97 s on case 1 and from 28.54 to 19.76 s on case 8. The order was plain, cached, cached, plain. All eight streams were byte-identical to their respective references. Two runs per setting on two positions do not establish a general speedup.

```bash
# The levels run additionally needs the files in levels.sha256.
bash "$p/levels.sh" "$t/plain" "$t/levels"
PILOT_CACHE=1 bash "$p/build.sh" "$t/cached"
bash "$p/cache.sh" "$t/plain" "$t/cached" "$t/compare"
```

The TSVs record the configured limits, proof and disproof numbers, expansions, slot use, shared hits, table probes with known results, graph size and choices, guide steps and plan entries. The pilot's zero proof number applies to a provisional graph. Only a completed double replay establishes a win. Stage times ending in `_us` cover internal work. Columns ending in `_s` give elapsed seconds. `verified_s` includes process startup, both replays and record comparison, excluding build and table preparation. Peak RSS is in KiB. Overlapping positions across histories are counted within each individual replay.

## Separating two table thresholds

The optional `PILOT_PRUNE` setting allows the pilot to consult larger tables to stop exploring adverse lines, while demanding a smaller position before it accepts a favorable hint as a candidate exit. It must be at least the exit threshold and at most six. The default keeps the two equal. Both settings affect search only.

The [eleven-piece experiment](eleven/) starts after 23...Nc6 on the [15...g5 line](../e5/g5/). With the broader research tables accessible through `WDL`, run

```sh
read -r key cutoff slots budget profile scale <"$p/eleven/request.tsv"
PILOT_PRUNE=6 bash "$p/run.sh" "$t/plain" "$key" "$t/eleven" \
    "$cutoff" "$slots" "$budget" "$profile" "$scale"
cmp "$p/eleven/sign" "$t/eleven/verified/sign"
```

The pilot used 7,648,073 expansions and wrote 631 paths in 6.21 s. A single completion pass shared choices across all paths and took 78.25 s. Two independent replays took 3.66 s and 14.16 s. Elapsed time including file operations was 102.31 s. A second generation reproduced the move stream byte for byte. The 3,489,869-state result is one solution to this subproblem. The parent proof archives a smaller variant. The broader table collection is not pinned by the small example list above. Different table availability can change regeneration. The parent replay requires no tables.

## Four-machine reproducibility check

All four Linux GB10 workers independently regenerated the same 72,463-state strategy for the first history above. Both checkers accepted the exact stream and rejected its truncated version on each worker. The full test suite passed, including the one-step completion failure. [Elapsed time through both checks](fleet.tsv) ranged from 0.94 to 1.59 seconds. Each worker ran one CPU trial alongside the continuing opening searches. These timings test reproducibility under load and cannot establish an opening speedup.

Use the sources together at `3ede471`, including `bench/cluster/leaf/guide.rs`. Three workers initially had an older copy missing the Rust `measure` export. Those builds failed at link time. We synchronized the file and rebuilt in fresh directories before recording the four runs.

Set up `p`, `t` and `WDL` as above. The test selects and checks the same 39 files on each machine.

```bash
PILOT_CACHE=1 nice -n16 bash "$p/build.sh" "$t/fleet"
nice -n12 bash "$p/test.sh" "$t/fleet" "$t/regenerated" --regenerate
(
    cd "$t/regenerated/first"
    cat pilot.time finish.time verify.time verifybits.time seconds | paste -sd '\t' -
    sha256sum verified/1.dag
)
```

The expected SHA-256 of the uncompressed strategy is `ea9115f0107018f15cd219f6c4d4b923c80cc007b07a3c1d2af54c0757dae0ac`. The cache is enabled only in the pilot build. The test uses five pieces for both table thresholds.

## Choosing a side and a proof type

Set `PILOT_SIDE=black` to look for a Black win. With either color, set `PILOT_SIGN=-1` if the opponent is to move at the root. The defaults are White and +1. The selected side must agree with the prefix and the replayed sign. Every entry in a successful manifest has a presence flag of one. The sign is recorded separately by both verifiers.

```bash
k=$(cut -c1-97 "$p/../../../forcing/g4/key")f1h3
PILOT_SIDE=black bash "$p/run.sh" "$t/plain" "$k" "$t/black" 4 2100000 1100000 14 0
PILOT_SIDE=black PILOT_SIGN=-1 bash "$p/run.sh" "$t/plain" "${k}e6d5" "$t/replies" 4 2100000 1100000 14 0
```

The first history has 15 pieces. The first Black move is 13...Kd5. The second search covers every White reply from there. Both streams have the same suffix. The [four-worker test](both.tsv) ran these cases and the 72,463-state White example with the cache enabled. All passed regeneration and both replays. The test also rejects invalid colors, signs and mismatched turns. Elapsed seconds include generation and both checks in each trial, excluding compilation and table preparation. These small controls exercise correctness on occupied hardware.

The [large-position key](large.inc) stores exact board identities in a dictionary above eleven pieces and sets bit 127 on the local identifier. The compact format for eleven or fewer pieces never reaches bit 127. This removes a representation limit. Search time and memory can still grow sharply.

The separate `policy-seed` program permits provisional neutral exits. Its output never certifies a win or a draw. The [12...Rh3 study](../../../forcing/g4/rh3/) demonstrates how to convert these choices into a complete safety policy and verify it against every opposing move.

## Run a replay-checked safety search

Use the same pilot build and `WDL` settings. [build-policy.sh](build-policy.sh) builds the proposal generator with unclocked hints and two independent safety checkers. [run-policy.sh](run-policy.sh) searches for a plan, generates all reachable opposing moves and runs the two checkers concurrently. A `verified/result` file reports **NONLOSS** for the selected color only. No timeout, table label or exhausted budget assigns a draw.

```bash
bash "$p/build-policy.sh" "$t/policy"
bash "$p/test-policy.sh" "$t/cached" "$t/policy" "$t/test-policy"
k=$(cat "$p/../../b7c7/g5/follow/hold/root")
PILOT_PRUNE=6 bash "$p/run-policy.sh" "$t/cached" "$t/policy" "$k" "$t/defense" \
    4 5000000 10000 12 14 0
```

The example defense needs more tables than the pinned smoke test. After the output directory, the arguments are piece threshold, DFPN slots, policy state budget, center weight, profile and scale. The last five have defaults. A failed proposal returns 2, an incomplete policy 3, and a replay error returns a nonzero status. Set `POLICY_PREFIX` to a previous run's `partial` file when increasing the state budget. Use a new output directory. The generator rebuilds the reachable graph from the beginning and checks each saved index against legal moves. The complete policy still needs both replays.

To skip a repeated DFPN search, also set `POLICY_SEED` to the original run's `seed` file. A restart copies these proposed moves to the new output and creates `seed.reused`. The slot, profile, scale and table threshold arguments have no effect on a reused seed. Only the policy generator sees these moves. It checks the history and move legality. The checkers still start at the initial position.

```bash
POLICY_SEED="$t/defense/seed" POLICY_PREFIX="$t/defense/verified/policy" \
    bash "$p/run-policy.sh" "$t/cached" "$t/policy" "$k" "$t/repeat" 4 5000000 20000 12
cmp "$t/defense/verified/policy" "$t/repeat/verified/policy"
```

For a run that exceeded the budget, use `partial` in place of `verified/policy` and omit the comparison. The smoke test covers an exhausted budget, a two-byte restart with and without a saved seed, a seed from another history, an invalid byte, Black on either turn and a White safety strategy. The proposal generator and bitboard checker sort by a [numeric encoding of UCI order](../../nxh3/kd8/order.hpp). The array implementation still sorts move strings independently. See the [paired timing trial](../../b7c7/g5/follow/hold/#timing-the-move-order-change).

## Completing a saved plan when a table is missing

[complete.sh](complete.sh) enables the native guide's missing-table trace and accepts a hard limit on optional downloads. The final argument **0** keeps the run offline. The guide first uses your local `WDL` paths. A nonzero limit permits up to that many requested files from the Lichess antichess table directory, restricted to at most five pieces and 64 MiB per file. The script records new file hashes, per-attempt logs, finish times and peak KiB in a fresh output directory. Set `MIN_FREE_KB` to reserve disk space before downloads. These files are untrusted search guidance. Two independent move-based replays must agree with the requested side and sign before a directory named `verified` appears.

For example, after the [16.Rxa6 reproduction](../../../nd4/advance/joint/rook/) has built the pilot binaries and assembled the final table inventory, use

```bash
d=bench/deterministic/week/recovery/nd4/advance/joint/rook
key=$(cut -f1 "$d/request")
zstd -dcq "$d/plan.zst" >"$t/plan"
PILOT_SIDE=black PILOT_SIGN=1 WDL="$t/tables" \
  bash "$pilot/complete.sh" "$t/pilot" "$key" "$t/plan" 6000000 "$t/check-again" 0
```

A return code of 3 means that a plan still lacks a complete strategy. It says nothing about the outcome of the position. A failed verifier or invalid input also prevents acceptance.

## Combining independently generated plans

The default `finish` rejects conflicting prescriptions at a transposed position. Set `PILOT_MERGE=first` only when combining candidate paths. This selects the first action encountered for the board and reports conflicting occurrences, including duplicates. Other values are rejected. Each line is still checked for the expected prefix and legal moves. A resulting cycle, an uncovered reply or a bad choice may invalidate a plan. Require both independent replays on the entire original history. See the [four input orders](../../../qa4-king/endings/split/) tested on 18.Bxg8.

## Use moves from a different root

Set both `PILOT_DONOR_KEY` (the complete UCI history of the other root) and `PILOT_DONOR_MOVES` (a path to its decoded, complete move stream) on `finish` or `finish-small`. Choose a donor for the same winning side. The loader traverses the other board's legal moves. The current plan and any earlier resume choices have priority. The loader discards donor traversal marks before walking the target. A missing file, hole, illegal move, premature end or trailing data fails the load.

Use a separately checked donor. The loader does not validate draw clocks or certify a strategy. Always replay the complete target history with both verifiers. See the [paired runs and offline examples](../../../../armsprint/bh3/king/reuse/). With the example tables available via `WDL`, run `bash "$p/test-donor.sh" "$t/pilot" "$t/test-donor"` against a full pilot build.
