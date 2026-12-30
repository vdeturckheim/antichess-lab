# A new use for an old knight promotion

After [14...Kd7 15.cxd7](../) **15...e5 16.dxc8=B e4**, White wins with **17.Be6**. This was one of [five open replies](../open17) following the bishop promotion. White now has seven of eleven replies covered there. The other four remain unresolved, including ...Be7.

In the earlier [two-way timing test](../reuse/), both targets were known wins. This time we tried a source of moves on two unresolved targets. We kept the first plan fixed within each pair and supplied an extra move stream to just one worker. The source was the verified [knight strategy](../reuse/warm1.sign) against 15...a6. No search started from an assumed result at the target.

| Black move | Pilot exit | Without moves | With moves | Outcome |
|---|---:|---:|---:|---|
| ...e4 | 5 men | 27.64 s | 15.07 s | Same 23 missing decisions in both |
| ...Be7 | 5 men | 129.14 s | 133.46 s | Both exhausted 31 million steps |
| ...e4 | 4 men | 27.82 s | 9.65 s | Identical White proofs |

The five-man ...e4 route still had 13 missing decisions after raising the reset horizon from 20 to [42](log) and then [94](second.log). A fresh four-man plan changed the route. Both completions passed full replay, with 2,145,509 states and 182 plies. The four-man plan took 9.07 s. Adding proposal, completion and both verification times gives **39.77 s versus 22.61 s**. This sums stage timings from one pair on a shared machine. It excludes generating the existing donor, earlier failed searches and any queue time. Reuse did not suffice to finish the five-man plan.

[Search rows](pilot.tsv) use the naming and fields of the [parent experiment](../search.tsv) with batch and suffix joined. The remaining columns start at proof number. Profile 13, scale 4, four-piece cutoff and 66.8 million slots were used for redo17. The five-piece next17 limit was 46.1 million slots. The big17 retries used four pieces and 103 million slots. [Completion rows](results.tsv) record batch, wall seconds, user seconds, peak KiB and exit code. A leading `use` denotes the extra move stream. Failures include the diagnostic. Successful rows continue with steps, plan entries, states, choices, internal microseconds and timing groups for each verifier.

## Replay from the initial board

From the checkout root, follow [the weekly and White checker build](../#replay-without-any-tables) and run the command below. The replay regenerates every legal opposing move without tables.

```bash
d=$w/armsprint/bh3/king/e4
bash "$d/replay.sh" "$t/white" "$t/e4-result"
```

To try the successful plan with local tables, follow [the donor experiment](../reuse/) including its offline replay. Use its reconstructed warm stream as input.

```bash
k=$(cut -f1 "$d/signed")
export PILOT_SIGN=1 PILOT_SIDE=white PILOT_RESET_DEPTH=20
export PILOT_DEFER_MISSING=1 PILOT_PATH_LIMIT=511 WDL_PIECES=6
zstd -dcq "$d/redo17.e7e5d7c8be5e4.zst" >"$t/e4-plan"
export PILOT_DONOR_KEY=$(cut -f1 "$d/../reuse/warm1.sign")
export PILOT_DONOR_MOVES="$t/reuse-replay/warm1/1.dag"
"$t/pilot/finish-small" "$k" "$t/e4-plan" 32500000 "$t/new"
for v in verify verifybits;do
  printf '%s\t1\n' "$k" |"$t/white/$v" "$t/new" |cmp - "$d/signed"
done
```
