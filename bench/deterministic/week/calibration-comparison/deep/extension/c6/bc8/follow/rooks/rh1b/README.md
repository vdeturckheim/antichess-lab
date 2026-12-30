# Black subtrees after 30.Rh1 Rh4 31.Rxh4 Ng5

These are independent four-piece exit trials at selected branches of the
[rook sacrifice](../rh1/). The Black search directly from 31...Ng5
exhausted 135 million slots after 105,119,684 expansions and 52.26 s.
The next runs used the six-piece proposal only to identify busy subtrees,
then searched those exact positions afresh. Both full-history rule engines
replayed each archived win without any table probes. These results alone
do not settle 32.Rh1, 32.Kd3 or 30.Rh1.

| Entry | Continuation from 31...Ng5 | Slots | Verified states | Black decisions |
|---|---|---:|---:|---:|
| 1 | 32.Rh1 Nf3 33.Rh4 Nxh4 34.Kb2 Nf3 | 18,900,000 | 751,982 | 470,426 |
| 2 | 32.Kd3 Kd7 33.Rh2 gxh2 34.Kc2 Ne6 | 18,900,000 | 2,116,412 | 1,369,553 |
| 3 | 32.Kd3 Kd7 33.Rh2 gxh2 34.h6 Ne6 | 87,600,000 | 2,436,956 | 1,575,128 |
| 4 | 32.Kd3 Kd7 33.Rh2 gxh2 34.Kd4 e5 | 21,900,000 | 1,672 | 789 |
| 5 | 32.Kd3 Kd7 33.Rh2 gxh2 34.Ke3 Ne4 | 21,900,000 | 130 | 51 |
| 6 | 32.Kd3 Kd7 33.Rh2 gxh2 34.Ke4 Nxe4 | 21,900,000 | 1,368 | 875 |
| 7 | 32.Kd3 Kd7 33.Rh3 Nxh3 | 98,000,000 | 3,184,982 | 2,052,961 |
| 8 | 32.Kd3 Kd7 33.Rh2 gxh2 34.Ke2 h1=N | 21,900,000 | 1,748,975 | 1,121,522 |

With the [previous 17 trees](../rh1/knight/), entry 7 brings this strategy
to **18 of 19 White replies after 32.Kd3 Kd7**. The only gap is 33.Rh2.
After 33...gxh2 the archived wins cover **six of nine choices**.
The remaining moves are **34.Kc3, 34.Kc4 and 34.Kd2**. Four-piece runs
from those three moves followed by ...Ne4, ...Ne6 and ...Nf3 respectively
each reached 21,900,000 slots without a complete proposal.

## Checking

Run from the project root on Linux. Each row of [verified.tsv](verified.tsv)
gives the exact history, outcome relative to the player to move (White),
unfolded node count, states, decisions and height. The replay script
derives the histories from the original rook position and checks both
outputs against the archived rows.

```bash
w=bench/deterministic/week
d=$w/calibration-comparison/deep/extension/c6/bc8/follow/rooks/rh1b
t=$(mktemp -d)
bash "$w/recovery/strike/ten-g3/pilot/build.sh" "$t/tools"
bash "$d/replay.sh" "$t/tools" "$t/check"
```

To reproduce the coverage counts, also replay the earlier trees and check the
legal move sets. This step uses the verified rows from the preceding replay.

```bash
CERT_NODES=2000000 bash "$w/build.sh" "$t/week"
bash "$d/coverage.sh" "$t/week" "$t/coverage"
```

## Search settings

For discovery only, set WDL to absolute colon-separated local antichess
table directories. Differences in table coverage can change search results.
Profile 14 and scale 0 used pruning up to six pieces. The initial completion
limit was 6,700,000 steps. Where that produced a prefix, the next pass
recovered it before continuing with an additional 20,800,000-step budget.
A prefix by itself has no proof value.

```bash
set -euo pipefail
export PILOT_SIDE=black PILOT_SIGN=-1 PILOT_PRUNE=6 WDL_PIECES=6
export PILOT_DEFER_MISSING=1 PILOT_MERGE=first PILOT_RESET_DEPTH=12
i=0
while read -r k _; do
  i=$((i+1))
  cap=18900000
  if [[ $i -ge 4 ]]; then cap=21900000; fi
  if [[ $k == *c3d3c8d7h4h3g5h3 ]]; then cap=98000000; fi
  if [[ $i == 3 ]]; then cap=87600000; fi
  "$t/tools/pilot" "$k" 4 "$cap" 14 0 >"$t/$i.plan"
  dir=$t/$i
  if ! "$t/tools/finish-small" "$k" "$t/$i.plan" 6700000 "$dir"; then
    test -s "$dir/prefix" || exit 1
    PILOT_RESUME_PREFIX="$dir/prefix" "$t/tools/finish-small" "$k" "$t/$i.plan" 20800000 "$dir.next" || exit 1
    dir=$dir.next
  fi
  for v in verify verifybits; do
    printf '%s\t1\n' "$k" | "$t/tools/black/$v" "$dir" >"$dir/$v.tsv"
  done
  cmp "$dir/verify.tsv" "$dir/verifybits.tsv" || exit 1
  awk 'NR!=1||$2!=-1{exit 1} END{if(NR!=1)exit 1}' "$dir/verify.tsv" || exit 1
done <"$d/verified.tsv"
```

Entries 2 and 3 cover two large choices below 33.Rh2 gxh2. The first
search at 34.h6 Ne6 spent 18,900,000 slots without producing a proposal.
Raising the limit to 87,600,000 found the one used here. Entries 4–6
come from a separate screen of the smaller replies.

A competing approach joined the seventeen immediate sibling trees after
32.Kd3 Kd7 to entries 2–6, then tried filling the five remaining holes
from a shared six-piece plan. A 33,000,000-step pass stopped early,
within 34.Kc3 Ne4 35.Kb2 Nc3 36.Kxc3 h1=N. All incomplete streams were
excluded. A failed pass supplies no game value.
