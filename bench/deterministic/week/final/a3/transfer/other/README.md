# Which third moves let Black keep 5...Qd7?

We tested how far the [3.a3 proof](../../) carries over to nearby boards. After **1.c4 b5 2.cxb5 d6**, we tried
**3.X Bh3 4.Nxh3 g5 5.Nxg5 Qd7** with different choices for X.
Both independent replayers accepted the following strategies.

| X | Winner after 5...Qd7 | First White move in a winning strategy | Distinct states | Maximum remaining plies |
|---|---|---|---:|---:|
| b3 | White | Nxf7 | 375,564 | 160 |
| Qc2 | White | Nxh7 | 9,127 | 76 |
| Na3 | White | Nxf7 | 5,269 | 66 |
| f4 | Black | Both captures lose | 40,851 | 43 |

The larger White win has over 29 quadrillion nodes when expanded as a
tree. The compressed stream contains only the chosen side’s decisions.
The two verifiers regenerate legal moves with the full history, require
all opposing continuations, and check termination and draw safety. They
do not need any endgame tables for this step.

The [3.a4 case](../) also loses for Black after 5...Qd7. No result
was obtained for 3.b4 or 3.Qa4 in these trials. White can deviate
earlier as well. In particular 3.f4 gives White the alternative
**5.fxg5**. The four certificates alone settle none of the third moves.

## Verification

Run from the repository root on Linux.

```bash
w=bench/deterministic/week
d=$w/final/a3/transfer/other
t=$(mktemp -d)
bash "$w/recovery/strike/ten-g3/pilot/build.sh" "$t/pilot"
bash "$d/replay.sh" "$t/pilot" "$t/check"
```

[Verified rows](verified.tsv) give the full UCI history beginning with
`x`, sign relative to the side to move, unfolded tree size, distinct
states, decisions, and height. The script fixes each full history
and expected sign, and compares every column from both verifiers.

## Search

These are fresh searches with the native [pilot](../../../../recovery/strike/ten-g3/pilot/).
The following is the Black discovery command for 3.f4 with local WDL
tables configured as described there. The cutoff of four applies to
the proposal. Proof completion uses a separate work budget and the
independent replay above decides whether a certificate is accepted.

```bash
export PILOT_SIGN=-1 PILOT_SIDE=black WDL_PIECES=6 PILOT_PRUNE=6
export PILOT_MERGE=first PILOT_RESET_DEPTH=12 PILOT_DEFER_MISSING=1
key=xc2c4b7b5c4b5d7d6f2f4c8h3g1h3g7g5h3g5d8d7
"$t/pilot/pilot" "$key" 4 19700000 14 0 >"$t/seed"
"$t/pilot/finish-small" "$key" "$t/seed" 12500000 "$t/candidate"
zstd -qdc "$d/f2f4.zst" | cmp - "$t/candidate/1.dag"
```

Changing the table selection can change the proposal or prevent completion.

For each White win use `PILOT_SIGN=1 PILOT_SIDE=white`, take the
corresponding key from [verified.tsv](verified.tsv), and replace
`19700000` with `14500000`. All three White proposals were regenerated
byte for byte under the original table configuration.
