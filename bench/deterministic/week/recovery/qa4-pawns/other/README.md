# Two alternative Black strategies after 6.b3

Both remain open. This experiment starts from the antichess line
`1.c4 Nc6 2.Qa4 d5 3.Qxc6 bxc6 4.cxd5 Qxd5 5.g4 Bxg4 6.b3 Bxe2`.
It considers 7.Kxe2 and 7.Bxe2. The sibling 7.Nxe2 has separate evidence
[one directory up](../). For both choices here Black plays 7...Qxb3
and White must play 8.axb3.

| White choice | Black continuation | Verified Black subtrees | Tree nodes summed | Open histories |
|---|---|---:|---:|---:|
| 7.Kxe2 | 8...Rc8 9.Rxa7 Ra8 10.Rxc7 Kd7 | 139 | 100,841 | 10 |
| 7.Bxe2 | 8...Rd8 9.Rxa7 Rxd2 10.Rxc7 Rxe2 | 13 | 2,852 | 3 |

The counts describe the selected plans. A different Black move or
stopping depth changes how many open histories appear. These counts
cannot estimate remaining work, compare proof speed, or establish
the result of either seventh move.

## Subsequent check

[White avoids defeat after 14...Ng4](be8/) by playing 15.Nb5. This invalidates that part of the 12.b4 plan. The original counts and open histories below are retained for reproducibility.

## Where each plan stops

After 7.Kxe2, choosing 10...Kd7 instead of the earlier 10...Ra4
exposes two captures. 11.Rxd7 is a verified Black win.
11.Rxc6 Kxc6 has 17 of 20 White replies verified as Black wins.
The three remaining lines are as follows.

* 12.Kd3 Ra4 13.bxa4 e5 leaves 14.Kc2, 14.Kc3 and 14.Ke2.
* 12.Ba3 Rxa3 13.Nxa3 Nf6 leaves 14.Nb1, 14.Nc2, 14.b4, 14.Kd1 and 14.Ke1.
* 12.b4 Ra5 13.bxa5 Nf6 leaves only 14.Na3 out of 20 choices.
  14...Ng4 leaves only 15.Nb5 out of 21. After 15...Nxf2 16.Kxf2
  Kxb5 17.Bxb5 e6 the only remaining move out of 26 is 18.Ba3.
  On 18...Bxa3, the open pair is 19.Be8 and 19.Bf1. The other
  22 replies are verified. Each member of the open pair still had
  dozens of descendant gaps at a 46.8 million slot limit.

After 7.Bxe2, the three residual histories after 10...Rxe2 are

* 11.Kxe2 g5 12.Bxg5 Kd8 13.Rxe7 Bxe7 14.Bxe7
* 11.Nxe2 g5 12.Bxg5 f5 13.Rxe7 Bxe7 14.Bxe7
* 11.Nxe2 g5 12.Bxg5 f5 13.Bxe7 Bxe7 14.Rxe7

For the last two, each of 14...Kxe7 and 14...Nxe7 produces identical
FENs across the two capture orders. This allows shared search hints
with a separate replay per history. Direct 19.8 million slot probes
of the four distinct positions after the recapture each left at least
15 White replies unresolved in the selected search. Three gaps can
hide a wide frontier.

## Reproduction

From the repository root on Linux with zstd on PATH, build the week tools
and run the checks.

```sh
week=bench/deterministic/week
d="$week/recovery/qa4-pawns/other"
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$d/replay.sh" "$t/bin"
bash "$d/rebuild.sh" "$t/bin"
```

`replay.sh` expands 152 canonical JSON subtrees from `trees.zst` against
four exact opening histories each. The two possible orders of White's
captures on moves 3 and 4 combine with the two possible orders of
Black's captures on moves 6 and 7. Both checkers must agree on all
608 signs and node counts in `signs.tsv`. A fresh database then
reconstructs the eight plans from 8.axb3 with search disabled. The open
list must match `open` after exact prefix substitution. The script
also checks the two recapture transpositions described above.

`rebuild.sh` reruns the 23 selected jobs, compares the recovered
certificates byte for byte and invokes replay. `screen.jobs` records
the broader single-thread CPU experiment in the same format as
`rebuild.jobs` (key, target, slot limit, profile, scale, extraction
height). Each line corresponds in order to a row of `measures.csv`
(key, expansions, used slots, extracted trees, deferred histories,
elapsed seconds reported by split). All 321 trials together reported
1,308,167,258 expansions and 284.224 seconds rounded. Trials overlap
in search space. Their aggregate excludes external replay and
process startup. Only the checked witnesses are used for proof.
