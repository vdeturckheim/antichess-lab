# Sharing unfinished DFPN positions after 1.c4 Nc6

The strongest local result is a checked Black win after **2.Qc2 f5 3.Qxf5 b5 4.cxb5**.
Stitching the independently searched branches produced a 548,310-node proof.
The direct shared search found a larger proof in 16.84 seconds.
Neither search resolves 2.Qc2 or 1.c4. No historical priority is claimed.

## Which branches still matter?

After 2.Qc2 f5 the only legal reply is 3.Qxf5. After 3...b5 the bundle verifies
Black wins against 4.cxb5, 4.Qxf8, 4.Qxh7 and 4.Qxd7. **4.Qxb5 remains**.
After that move and 4...Nb4, the bundle also proves a Black win after 5.Qxb4
(2,661 nodes). For 5.Qxd7 Bxd7 we have 16 of 19 White continuations.
Three are still missing, 6.Na3, 6.Nc3 and 6.g4.

A different Black strategy after 2.Qa4 b5 3.Qxb5 Nb4 4.Qxd7 Qxd7
leaves the same three moves missing at move 5, with 16 of 19 checked.
These positions differ. A proof for one history cannot be copied into the other.

The seven rows in `data/open.keys` are local gaps at the three specified
decision points. They include both 4.Qxb5 and three of its descendants.
They do not count independent unresolved roots or estimate the fraction of
the game tree solved. The public bundle holds 1,586 full histories with Black
wins, totalling 1,348,459 replay nodes, including smaller cuts within unresolved
branches. Each row starts from the normal antichess initial board.

## Measured trade-off

Same single-threaded [DFPN binary](../d5), 22-bit transposition table, profile
16, scale 4, cut height 8, 2,000,000-node certificate limit. The control sets
`D5_NO_SHARE=1`. Sharing lets two paths reuse unfinished work immediately after
a capture or pawn move. Proof numbers guide the search. Only checked finite
witnesses count as results.

| White move | Slots | Control expansions | Shared expansions | Control seconds | Shared seconds |
|---|---:|---:|---:|---:|---:|
| 2.a3 | 108M | 107,209,840 | 62,302,212 | 27.00 unresolved | 21.76 |
| 2.b3 | 108M | 78,728,229 | 50,452,878 | 22.80 | 18.37 |
| 2.h3 | 108M | 14,775,394 | 10,375,873 | 4.14 | 5.26 |
| 4.cxb5 in the Qc2 line | 164M | 104,076,938 | 51,172,125 | 25.54 | 16.84 |

Seconds include extraction and both replays, even on an unresolved cut.
Single observations on a shared GB10 CPU with up to three concurrent trials.
Process placement and load can affect timing. The lower slot reruns
(66M, 66M, 12M respectively) yielded 3/3 shared wins and 0/3 controls.
These limits were picked **after** seeing the 108M runs, so this illustrates
the memory threshold, with no out-of-sample inference.

At 108M each, neither mode closed any of the seven harder second moves
2.Qb3, 2.Qc2, 2.Qa4, 2.b4, 2.c5, 2.d4 and 2.g4. Sharing recorded
18,610,705 repeated visits. Summed elapsed times were 265.59 s shared
and 197.72 s control. Different selected cuts make gaps and node totals
poor metrics for comparing progress. Use sharing selectively on constrained
subtrees and continue testing the unshared control on difficult roots.

## Reproduction

Run from the repository root on Linux with Bash, GNU coreutils and a C++23
compiler. Proof replay requires no snapshots or search runs.

```sh
d=bench/deterministic/week/alternatives
bash "$d/share/replay.sh"
# Optional full search replication, one trial at a time.
tmp=$(mktemp -d)
CERT_NODES=2000000 bash "$d/../shortcut/build.sh" "$tmp/jobs"
bash "$d/d5/build.sh" "$tmp/jobs" "$tmp/engine"
bash "$d/share/run.sh" "$tmp/engine/split" "$tmp/jobs" "$tmp/out"
```

Replay checks hashes, independently replays every history on array and
bitboard implementations, checks turn and signs, and regenerates the missing
legal replies at all three decision points. Set `EXPORT_TSV` to a new filename
to export verified JSON trees keyed by full histories.

`results.csv` records the search parameters, arena slots used, visits to
reused owners, root PN/DN, checked trees retained, unresolved cut positions,
root sign (+1 means a verified win for the side to move, 0 means unknown),
total replay nodes and two timings. Search time is the solver timer.
Elapsed microseconds include both verifiers. The full rerun checks all
non-timing fields and compares rebuilt proof bytes. The `deeper` rows
are follow-up searches of selected gaps. The `focus` rows are separate
direct tests, excluded from composition. Only the shared medium trials and
the merged shared Qa4 and Qc2 branches are stored in the public proof file.
