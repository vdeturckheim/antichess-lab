# Avoiding a return to the opening history during search

The [17.Kd1 proof](../strike/kd1/) needed three large subproofs. We tried a second extractor on those positions. **Both versions verified one of the three at the original budgets** on this worker. The successful pair was 23.Kc1 c5 24.Kc2. A larger run also found a proof after 23.Kc2. This test adds no new opening coverage.

## Method

The input is a full opening history. The [shared search](../../alternatives/d5/) normally sees only the board at the start of its trial. Here it can also exclude returns to boards earlier in that history. A pawn step or a capture makes a return impossible, so the implementation retains only prior boards with unchanged pawn squares and piece count. Repetition checks ignore the en passant marker.

The extractor visits the solved tree in postorder, keeping the first completed choice per board. For this choice it merges boards that differ only in a marker that enables no legal en passant move. The final move stream has separate visits for the exact marker values expected by each verifier. In an early test a stream that distinguished the two choices failed the repetition check after loss of en passant. We discarded it. Both checkers must accept each new stream on the full original history. A failed extraction can still hide a finite solution. The [rank-based alternative](../strike/kd1/rank.cpp) considers additional choices.

## Paired test

The three histories and budgets come from [the earlier experiment](../strike/kd1/cuts/). We used the same list of [available WDL files](table.names) for both members of each pair on a shared GB10, with one trial per setting. The optional tables guide pruning only. This machine had a different collection from the [worker that solved all three](../strike/kd1/tables.txt). The comparison isolates the history filter within each pair.

| Position | Slots without prefix | Slots with prefix | Time to both replays without / with |
|---|---:|---:|---|
| 23.Kc2 | 20,400,000 | 20,400,000 | Both exhausted the cap |
| 23.Kc1 c5 24.Kc2 | 12,999,193 | 12,440,736 | 14.334 s / 12.825 s |
| 27...c5 | 42,800,000 | 42,800,000 | Both exhausted the cap |

[Raw timings](pairs.tsv) include solver wall time and total time through both verifications on success. Other jobs ran concurrently. The 24.Kc2 pair used about 4.3% fewer slots with prefix filtering. This single timing pair gives no general speed estimate.

The [plain](plain.zst) and [aware](aware.zst) streams are the two successful paired outputs. Two more runs with profile 16 and scale zero produced [23.Kc2](first.zst) at a 124 million slot cap and [24.Kc2](kc2.zst) at 89 million. The [27...c5 trial](third.search) remained unresolved at 124 million. Each search log begins with history, slots used, shared hits, proof and disproof numbers and exclusion flag. A successful second row gives traversal visits, policy entries and exact states emitted.

## Replay without tables

Build the [week tools](../../build.sh) on Linux and use a fresh scratch directory.

```sh
p=bench/deterministic/week/recovery/prefix
w=$PWD/build/cluster-bin
bash "$p/replay.sh" "$w" build/prefix-replay
```

## Repeat the search

Use a local [Lichess antichess table collection](https://tablebase.lichess.ovh/tables/antichess/) matching the file list and a Rust toolchain. The WDL variable accepts colon-separated directories. The first build also prepares the shared DFPN source. The comparison script runs both checkers and reports rejected or missing candidates separately.

```sh
s=$PWD/build/prefix-search
mkdir "$s"
bash "$p/../strike/kd1/build.sh" "$w" "$s/tools"
lib=$s/tools/target/release/libleaf_guide.a
bash "$p/build.sh" "$s/tools/shared" "$s/bin" "$lib"
export WDL=/path/to/local/tables
bash "$p/compare.sh" "$w" "$s/bin/emit" "$s/pairs"
```

With an existing GUIDE_LIB, supply its path as the third build argument in place of the library under the target directory. An unknown result has no game value.

## Repeat just the profile 16 search after 24.Kc2

We logged which WDL files the solver opened, then reran this search with only those 254 files visible (about 967 MiB). [The file hashes](kc2.sha256) identify that set. It is sufficient for this run. A smaller set may also work. With WDL set to the source directories as above, this command makes a fresh directory of symbolic links, checks the hashes, repeats the search, compares the counters and move stream byte for byte and verifies the resulting proof twice.

```sh
bash "$p/kc2.sh" "$w" "$s/bin/emit" "$s/isolated"
```
