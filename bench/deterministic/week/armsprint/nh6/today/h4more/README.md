# A Black hold after 17.Rh4 gxh4 18.Kg3 hxg3

After [17...gxh4](../finalreply/rh4/key), White has 19 legal moves. The previous search verified a Black win against ten. This experiment rules out one more as a forced White win. In the mandatory reply to 18.Kg3, Black can avoid defeat with a policy covering 1,864,908 states. Two independent checkers traversed all 11,696,515 White edges. A safety strategy can use repetitions. It leaves both the exact score of 18.Kg3 and the verdict after 17.Rh4 open.

Eight candidates remain in this sample. They are 18.a5, e3, Bh3, Nh3, Ke1, Ke3, Kf3 and Kg2. A second search from the 106 unclassified Black replies under the original nine candidates found seven White wins deeper in the tree. In particular 18.a5 Kc8, 18.e3 Kb6 and 18.e3 Kc6 lose for Black. None of these wins covers every Black answer to the same White move.

## Offline replay

Run from the repository root with Bash, GNU coreutils, C++23 and development packages for SQLite and zstd, plus the zstd CLI. No tablebases are needed to check the certificates.

```bash
week=bench/deterministic/week
d=$week/armsprint/nh6/today/h4more
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/tools"
bash "$d/replay.sh" "$t/tools" "$t/checked"
```

The wrapper regenerates the two legal move layers and verifies the earlier wins before matching the exact input set of this pass. It then checks the seven signed trees and the safety policy with both move generators. The final list contains unresolved White moves in coordinate notation.

## Search records

The prefix splitter used 4,040,000 slots per unresolved reply with White as target, profile 14 and scale 0. The rows in `split.csv` give history, expanded count, slots used, retained count, pending count and seconds. The direct trials in `pilots.tsv` include objective, sign, cutoff, slot budget, profile, scale, raw solver counters starting with proof and disproof numbers, wall seconds, user seconds, peak KiB and exit status. A capped search has no game-theoretic interpretation. Even the direct White run with 130.6 million slots at cutoff four did not settle the parent.

For optional discovery with local WDL tables, use the pilot policy driver below. The compressed seed is retained alongside the verified policy and stage logs. Only the latter policy is evidence for the safety conclusion.

```bash
pilot=$week/recovery/strike/ten-g3/pilot
bash "$pilot/build.sh" "$t/pilot"
bash "$pilot/build-policy.sh" "$t/policy"
k=$(cat "$d/../finalreply/rh4/key")
export WDL=/path/to/tables WDL_PIECES=6 PILOT_SIDE=black PILOT_SIGN=-1 PILOT_PRUNE=6
bash "$pilot/run-policy.sh" "$t/pilot" "$t/policy" "${k}f2g3h4g3" "$t/regen" 4 42200000 10000000 8 13 4
```

## Next test

The attempt to secure Black after 18.e3 Rc8 reached its 15 million state cap. The last progress sample shows 71,552 pending positions at 14.75 million processed. This queue may grow as positions are expanded. See `e3.log` for the full trace. A larger trial can replay the same proposal algorithm with a higher cap. Neither this log nor a zero proof number in an unfinished pilot establishes a verdict.

```bash
bash "$pilot/run-policy.sh" "$t/pilot" "$t/policy" "${k}e2e3a8c8" "$t/rook" 4 31000000 24000000 8 13 4
```
