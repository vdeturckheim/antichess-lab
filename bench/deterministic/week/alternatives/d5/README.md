# Sharing work after 3...d5

**The four open defenses in the [2.d4 study](../d4/) remain unresolved.** This follow-up closed one complete branch beneath 12...f6, two replies after 12...Bf1 13.Rxf1 and several other subtrees. These are engine results. They carry no claim of historical novelty.

## What changed

With Black to move in the three [converging histories](../d4/data/joins), try **12...f6 13.Ra6 bxa6 14.Na3 Bc8**. White wins by **15.Ra1**. A separate search of 15...Kd7 supplied the final missing reply. The resulting certificate covers all 17 legal Black moves and has 21,295 nodes. Both verifiers replayed the complete result from all three opening histories.

Another useful transposition occurs across different defenses. These two orders reach the same board, with a different halfmove clock.

- 12...f5 13.Ra6 bxa6 14.Na3 Bf1 15.Rxf1
- 12...Bf1 13.Rxf1 f5 14.Ra6 bxa6 15.Na3

The same holds with ...f6 in place of ...f5. Replaying the same continuation against each original history lets a single proof cover six paths. In particular, **15...c5 and 15...a5 both allow White wins** on each of the two resulting boards.

| Black defense | Checked terminal witnesses per history | Unresolved paths per history |
|---|---:|---:|
| 12...f5 | 19 | 7 |
| 12...f6 | 21 | 7 |
| 12...Bd7 | 70 | 4 |
| 12...Bf1 | 11 | 23 |

These counts describe one partial White strategy at different depths. Its 112 stored witnesses expand to **363 checked histories and 402,144 replay nodes**. The [123 open paths](data/open.keys) reduce to 27 distinct board keys when clocks are ignored. Preserve the individual histories at verification time. A failed trial establishes neither a loss nor a draw.

## Sharing incomplete DFPN searches

The reference solver reuses solved subtrees. The [experiment](reuse.inc) also shares search work immediately after a capture or pawn move. A played capture reduces the material count. A quiet pawn step cannot be reversed. Both prevent a return to the preceding positions. The solver compares the entire board before sharing.

On the first match, the solver moves the search state to a separate slot. Each incoming edge keeps its own last proof and disproof numbers. Updating one edge in place would silently change another parent’s totals. The other parent refreshes its numbers on its own next visit. Search depth cutoffs and repeated states can exclude a route, so every reported win still requires a full replay at the original history.

### Paired measurement

On the already solved [12...Bc8 test](compare.csv), a single GB10 CPU thread ran the same binary with sharing off, on, on, then off. Both modes used a 22-bit transposition table, 84 million slots, profile zero and zero material weight. The wall timer starts before search and ends after the array and bitboard checks agree.

| Mode | Expansions | Mean verified time | Certificate nodes |
|---|---:|---:|---:|
| Solved only | 51,820,393 | 16.67 s | 91,210 |
| Also share incomplete states | 29,561,299 | 11.94 s | 91,807 |

This is a **1.40× speedup** on one selected case, with a slightly larger certificate. The two runs per mode used a shared host. The case was used during development.

Across [six additional solved positions](more.csv), the mean times summed to **18.15 s off and 13.45 s on**, a 1.35× speedup. All 24 runs ended in checked certificates. One position, 15...c5 in the ...f6 line, was essentially tied at 4.07 s versus 4.04 s. We picked these positions from a successful run of the new solver, so this comparison cannot establish general improvement on arbitrary positions. Some exploratory searches on the four harder defenses remained unresolved even with larger budgets. No CPU–GPU comparison follows from this test.

## Reproduce

From the repository root on Linux with Bash, GNU utilities and a C++23 compiler, run

```bash
p=bench/deterministic/week/alternatives/d5
bash "$p/replay.sh"
```

The script verifies every original prefix, checks exactly one legal White move at each choice, enumerates every legal Black reply and compares the gaps to the published list. Set `EXPORT_TSV` to a fresh output path to retain all checked witnesses. The optional first argument is a directory containing `check`, `bits` and `expand`.

To repeat the searches and timing runs, use

```bash
tmp=$(mktemp -d)
j=$tmp/jobs
s=$tmp/shared
bash bench/deterministic/week/shortcut/build.sh "$j"
bash "$p/build.sh" "$j" "$s"
bash "$p/regenerate.sh" "$j" "$s/split"
bash "$p/compare.sh" "$s/split" "$j/check" "$j/bits"
bash "$p/more.sh" "$s/split" "$j/check" "$j/bits"
```

[Search records](search.csv) cover only the ten CPU trials that regenerated the retained certificates. They exclude failed alternatives, composition, verification and timing controls. The shared solver uses the existing `split` arguments. Set `D5_NO_SHARE=1` for the control. The additional diagnostic row on standard error gives the history, proof number, disproof number and number of visits through shared slots.
