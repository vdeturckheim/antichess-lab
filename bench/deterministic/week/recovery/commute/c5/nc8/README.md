# The four knight moves after 17...Nc8 18.Nf3

Follow the [queen recapture line](../README.md) through 16...Ra3
17.Nxa3. Now try 17...Nc8 instead of [17...c6](../c6/). White can
answer with 18.Nf3. Black has ten choices here. None of the four knight
moves can win for Black.

| Move | Checked result for White | Certificate |
|---|---|---|
| 18...Na7 | Win | 17 nodes |
| 18...Ne7 | Win | 17 nodes |
| 18...Nb6 | Win | 912,778 distinct states and 560,264 White choices |
| 18...Nd6 | Non-loss | 7,281 states and 4,666 White choices |

The Nb6 proof would have 167,137,212,213,315,681 nodes as an unfolded
tree. Both verifiers separately confirm this count and a maximum height
of 146 in the shared graph. The Nd6 policy allows cycles. A draw or
White win there is undecided. The pawn push 18...c6 and all five king
moves remain open. This does not resolve 18.Nf3 or 17...Nc8.

## Replay on Linux

From the repository root, use the two tree checkers, the two safety
checkers and the two White DAG checkers. No table files are needed.

```bash
week=bench/deterministic/week
p=$week/recovery/commute/c5/nc8
pilot=$week/recovery/strike/ten-g3/pilot
t=$(mktemp -d)
(cd "$p" && sha256sum -c SHA256SUMS)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$pilot/build-policy.sh" "$t/policy"
PILOT_CACHE=1 bash "$pilot/build.sh" "$t/tools"
bash "$p/replay.sh" "$t/bin" "$t/policy" "$t/tools/white" "$t/check"
cat "$t/check/open"
```

## Search evidence

The [finite tree search](trees.tsv) used the shared split binary with
WDL_PIECES=0, White, 13,600,000 slots, profile 13, scale 6 and height
1. Two tiny trees survived replay. [Pilot runs](search.tsv) then
targeted individual replies. Six-piece candidate exits produced many
apparent successes that have no completed certificate. They are excluded
from the result. [Wall times and peak KiB](stages.tsv) include both
the unused Nb6 safety proposal and its stronger winning proof.

For the harder two branches, use local WDL files to try the following
commands. The available tables can affect move selection. Every new
proposal must pass both relevant checkers.

```bash
export PILOT_SIDE=white PILOT_SIGN=1 PILOT_PRUNE=6 WDL_PIECES=6
k=$(cat "$p/history")
bash "$pilot/run.sh" "$t/tools" "${k}c8b6" "$t/b6" 4 21800000 16000000 14 2
bash "$pilot/run-policy.sh" "$t/tools" "$t/policy" "${k}c8d6" "$t/d6" 4 18800000 4800000 12 14 2
```
