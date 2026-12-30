# 16.Ng5 is the only winning move against two king advances

Follow the [12.Qxd5 line](../) through **12...Nh6 13.Qxf7 Kxf7 14.h3 Bxh3 15.Nxh3**. Instead of 15...Be7, try bringing the king closer to the knight.

| Black move | White moves | Verified Black wins | Only White win |
|---|---:|---:|---|
| 15...Kf6 | 20 | 19 | 16.Ng5 |
| 15...Kg6 | 20 | 19 | 16.Ng5 |

The point is the forced capture. Both **16...Kxg5** replies leave the same arrangement and side to move. White must now play **17.Rxh6**, taking Black's knight. Black can take the rook with the bishop or the king. The archived strategy handles both. Each replay begins at the initial board and preserves the exact earlier history.

The 38 [Black trees](trees.zst) require 689 visits in total. The complete [White proof](choices.zst) covers **5,044,692 distinct states**, 3,175,691 decisions and up to 180 further plies from each king move. The two copies share the same move stream. These are counterexamples to ranking Black moves by how many White replies a short search can handle. Neither proves the outcome of 15...Be7 or 12.Qxd5.

## Verification

From the repository root on Linux, with Bash, a C++23 compiler and zstd, run

```bash
week=bench/deterministic/week
d=$week/armsprint/f4/qd5/ng5
t=$(mktemp -d)
bash "$week/build.sh" "$t/bin"
bash "$week/recovery/pawn/nh4/build.sh" "$t/bin" "$t/white"
bash "$d/replay.sh" "$t/bin" "$t/white" "$t/results"
```

The script checks the 38 trees, generates the legal move sets and verifies that each consists exactly of the 19 losing choices plus Ng5. It reconstructs and checks the same candidate decisions under both full histories. The independent White verifiers run concurrently. No tablebases, GPU or engine evaluations are used in replay.

## Why search deeper before consulting tables?

The five-piece proposal took only 0.66 s to find. Its completion hit the 72 million step budget after 255.74 s. Revisiting the same post-capture position with four-piece proposals took more discovery work. Three profiles reached complete strategies in 16.7 to 18.7 million completion steps each. We kept the smallest one, FW1. A three-piece search exhausted its slot budget without a proposal. These are different searches on a single position, with different caps. They give no general cutoff recommendation.

The [scout log](scout.tsv) includes a wider batch. Its verified replies were filtered by full key. The [pilot](pilots.tsv) and [completion](completions.tsv) logs cover the position after 16...Kxg5. The last four timing fields give wall seconds, CPU seconds, peak resident KiB and exit status. For FW1, use the [pilot tools](../../../../recovery/strike/ten-g3/pilot/) with local antichess WDL and DTZ tables in WDL, using absolute paths separated by colons.

```bash
p=$week/recovery/strike/ten-g3/pilot
bash "$p/build.sh" "$t/pilot"
export PILOT_SIDE=white PILOT_SIGN=1 PILOT_PRUNE=6 WDL_PIECES=6
export PILOT_RESET_DEPTH=14 PILOT_DEFER_MISSING=1 PILOT_PATH_LIMIT=511
k=$(awk '$1=="FW1"{print $2}' "$d/pilots.tsv")
"$t/pilot/pilot" "$k" 4 58300000 14 0 >"$t/proposal"
"$t/pilot/finish-small" "$k" "$t/proposal" 21600000 "$t/finished"
```

The archived stream prepends h3g5 to the post-capture decisions. A different table collection may yield a different proposal. Independent replay is required for any new strategy.
