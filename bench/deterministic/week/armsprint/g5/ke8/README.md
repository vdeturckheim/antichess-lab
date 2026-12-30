# White wins after 19...Ke8

In the [19.Rxb1 position](../rxb1/), **20.Rd1** defeats all eight replies after **19...Ke8**. Against the difficult **20...Kf8**, White plays **21.e4**. Both independent verifiers accepted the archived strategy with 6,468,178 states, 3,981,153 White decisions and a maximum continuation of 192 plies.

The two 14.Ke3 and 14.Ke1 histories reach the same position after the king capture on d1 and the exchanges leading to Rxb1. The [Ke8 history](key) ends with Black's king on e8, White to move and a halfmove clock of one. This covers one of the five missing replies in the original 19.Rxb1 snapshot. It gives no verdict against a different reply.

## Offline verification

From the repository root on Linux with C++23 and zstd, run

```bash
week=bench/deterministic/week
d=$week/armsprint/g5/ke8
t=$(mktemp -d)
bash "$week/build.sh" "$t/week"
bash "$week/recovery/pawn/nh4/build.sh" "$t/week" "$t/white"
bash "$d/replay.sh" "$t/week" "$t/white" "$t/check"
```

The archive stores move ranks. Replay reconstructs `check/streams/1.dag` and runs both verifiers on each full history. The manifests are `check/manifest` and `check/manifest.2` respectively. The [expected output](sign) lists the full history, result for the mover, expanded node count, states, decisions and maximum depth. No tables or donor are needed.

## Two ways through 20...Kf8

A four-piece pilot reached plans for seven other replies to 20.Rd1. Even 129.8 million slots did not yield a complete plan after 20...Kf8. Splitting at 21.e4 worked. Six replies used up to 29.3 million slots each. For 21...Kg7, 11,493 candidate histories came from **19...Kf8 20.Rd1 Kg8 21.e4 Kg7**, with their prefixes changed to **19...Ke8 20.Rd1 Kf8 21.e4 Kg7**. Only the final full-history checks make reuse valid.

Copying just one branch of a shared proof can drop needed decisions. For **21...Kg8** an initial [112-history excerpt](cut.zst) left seven such [gaps](risk.tsv). Both a cold run and a run with a donor stalled there. Raising the bound for a resetting move from 20 to 32 did not help. Seven targeted four-piece searches provided [replacement paths](repairs.zst) and a restart from the unfinished warm run gave a verified 6,606,318-state strategy. The 7.25-second restart timing excludes the earlier run.

A fresh search after **21...Kg8** took 9,137,763 expansions to produce 2,237 paths. This simpler route yielded the [19,680-path plan](plan.zst) for the archived proof.

## Reusing the 19...a6 strategy

Both runs used the same plan, tables and completion binary on one shared GB10 at low priority. Both passed the two checks. The donor provided additional candidate moves. The final strategies differ.

| Completion | Elapsed seconds | Guide steps | Peak KiB | States |
|---|---:|---:|---:|---:|
| Cold | 66.04 | 19,959,233 | 1,049,792 | 6,487,659 |
| With the [a6 strategy](../a6/) | 17.62 | 4,998,036 | 586,496 | 6,468,178 |

The observed **3.75×** ratio concerns completion only. It includes reading the donor. It excludes creating it, planning, verification and packaging. These were two concurrent single-thread runs on one position, with no control over file cache order.

For a repeat, install Rust and set `WDL` to the colon-separated absolute antichess table directories, then continue in the same shell. Local table coverage can change the generated strategy.

```bash
PILOT_CACHE=1 bash "$week/recovery/strike/ten-g3/pilot/build.sh" "$t/pilot"
bash "$d/../a6/replay.sh" "$t/week" "$t/white" "$t/a6"
key=$(cat "$d/key")
zstd -qdc "$d/plan.zst" >"$t/plan"
export PILOT_SIDE=white PILOT_SIGN=1 PILOT_PRUNE=6 WDL_PIECES=6
export PILOT_DEFER_MISSING=1 PILOT_RESET_DEPTH=20 PILOT_PATH_LIMIT=511 PILOT_MERGE=first
unset PILOT_DONOR_KEY PILOT_DONOR_MOVES
for mode in cold warm; do
  if [[ "$mode" = warm ]]; then
    export PILOT_DONOR_KEY="${key%e7e8}a7a6"
    export PILOT_DONOR_MOVES="$t/a6/streams/1.dag"
  fi
  /usr/bin/time -f '%e %U %M %x' "$t/pilot/finish-small" "$key" "$t/plan" 95000000 "$t/$mode"
  "$t/white/verify" "$t/$mode" <"$t/check/manifest" >"$t/$mode.array"
  "$t/white/verifybits" "$t/$mode" <"$t/check/manifest" | cmp - "$t/$mode.array"
done
```

The [outer trials](outer.tsv) give move, slots, paths, proof and disproof numbers, expansions, used slots, then one timing group. The last row refers to the transposed Kg7 source. Profile 13, scale 4, cutoff four. [Inner trials](inner.tsv) give history, cutoff, slot cap, profile, scale, frontier height, timing group, proof and disproof numbers, expansions, slots used, extracted fragments and holes. Rows after the first seven cover the repairs.

[Results](results.tsv) give run name, guide steps, plan entries, states, decisions, internal microseconds and two timing groups for completion and the array check. Rows cold, clean and fix refer to the cold run, warm run and restart. [Unfinished runs](incomplete.tsv) give diagnostics for the excerpt and a timing group. A timing group is elapsed seconds, user seconds, peak KiB and exit status.
