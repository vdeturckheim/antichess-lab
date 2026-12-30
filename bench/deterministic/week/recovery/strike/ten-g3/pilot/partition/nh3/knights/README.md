# Both knight offers after 17...Kd8

The [eighteenth-move inventory](../bc8/) leaves two knight and two bishop moves open. Each knight offer **18.Na3 bxa3** and **18.Nc3 bxc3** leads to twelve White choices. We verified [21 Black wins](results.tsv) at those choices.

| Route | Black wins | Missing replies |
|---|---:|---|
| 18.Na3 bxa3 | 10/12 | 19.Be2, 19.Bf1 |
| 18.Nc3 bxc3 | 11/12 | 19.Bf1 |

Neither result closes the parent yet. These counts cannot be added to the 11 of 15 checked on move 18.

## Repairing the last subproblem of 19.Be2

The first [24 assignments](main) closed twenty histories. Repeated attempts on the four bishop replies yielded one [3,937-line proposal](plan.zst) for 18.Nc3 bxc3 19.Be2. Direct completion stopped after 17 million steps. A second split at 240 lines generated [138 assignments](jobs). The workers completed 137. Job 114 followed **19...e5 20.e4 c2 21.Bf1**.

A fresh search on that job completed a strategy with 1,996,980 Black decisions, rejected by the array checker for excessive quiet play. The [repair](repair.txt) changed one decision. Both independent checkers accepted the [revised strategy](repair.tsv), with 3,163,114 reachable states and 1,996,901 Black choices. Repair took [3.55 s](repair.time), then [3.38 s](array.time) and [1.04 s](bits.time) for replay.

The joiner can pick different moves at positions shared between the submitted strategies. It verifies the children first, then checks the actual assembled strategy independently. The much smaller 19.Be2 result has **313,817 states** and **173,491 Black decisions** with at most 114 more plies.

## Reproduce

Use the [partition setup](../../#reproduce-on-linux). The script verifies both forced captures, reconstructs all cuts, checks all 138 submissions and verifies the parent alongside the twenty earlier proofs. No external table files are needed. The [38.09 s replay](replay.time) used the [accelerated verifier](../../../../../../../bridge/forward/) with the unchanged array implementation.

```bash
b=$d/nh3/knights
bash "$b/replay.sh" "$t/tools" "$t/knights"
```

For discovery, set WDL to your local antichess table directories and build the pilot. Run the two batches on each rank. The rank archives record job, profile, exit status, elapsed seconds and peak KiB in each cost file. The retry files record the intervening attempts on the four unresolved histories, ordered as in the table above.

```bash
export STEPS=10500000 PROFILES='4.14.5.9700000.5 5.13.6.14400000.6 3.16.4.19400000.5'
bash "$d/work.sh" "$t/pilot" black "$b/main" "$rank" "$t/trial-$rank"
export STEPS=10200000 PROFILES='3.13.6.8700000.5 3.14.5.22800000.5 4.14.6.11200000.5'
bash "$d/work.sh" "$t/pilot" black "$b/jobs" "$rank" "$t/split-$rank"
```

The [request for job 114](request.tsv) uses four-piece exits. To repeat the [repair procedure](../../../RESUME.md) use the unverified output only if the array checker actually rejects the original candidate for quiet risk. Table coverage or move ordering can change the draft.

```bash
export PILOT_SIDE=black PILOT_SIGN=1 PILOT_DEFER_MISSING=1 PILOT_RESET_DEPTH=14
export PILOT_PRUNE=6 WDL_PIECES=6
read -r k pieces slots steps profile scale <"$b/request.tsv"
bin=$t/pilot
"$bin/pilot" "$k" "$pieces" "$slots" "$profile" "$scale" >"$t/proposal"
"$bin/finish" "$k" "$t/proposal" "$steps" "$t/draft"
printf '%s\t1\n' "$k" >"$t/manifest"
if "$bin/black/verify" "$t/draft" <"$t/manifest" 2>"$t/errors";then exit 1;fi
grep -x 'quiet draw risk' "$t/errors"
PILOT_RESUME_MOVES="$t/draft/1.dag" PILOT_GRAFT=99 "$bin/finish-small" "$k" "$t/proposal" 22500000 "$t/fixed"
"$bin/black/verify" "$t/fixed" <"$t/manifest" |cmp - "$b/repair.tsv"
"$bin/black/verifybits" "$t/fixed" <"$t/manifest" |cmp - "$b/repair.tsv"
```
