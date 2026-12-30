# Sharing one branch after 20...Rb8

After 19.g5 a5 20.Kxa5 Rb8, these histories reach the same position.

* 21.g6 Nxg6 22.Kb6 Rxb6
* 21.Kb6 Rxb6 22.g6 Nxg6

The second history replaces the [previous 22...hxg6 plan](../split/2.gaps).
Of 17 legal White moves, 16 lose to Black in **both** histories. Both
replays accepted each [source tree](../split/3.tsv) used here and
its transferred copy. Those 16 trees total 228 nodes per history.
The sole gap is **23.Bd2**, when 23...Rxd2 24.Rxd2 is forced.

In the resulting position White defeats 17 of 22 Black moves.
These [17 trees](white.tsv.gz) total 998 nodes per history, from the
[bl8 trials](../attempts.tsv). Only **24...Rb2, ...Rb4, ...Rb5,
...Rd6 and ...Rf6** remain without a verdict here. A Black win in any
one of these five could serve both histories. Even then the 21.Kb6
branch still needs 22.Rd2. The transfer by itself changes no
opening verdict.

## Replay

From the repository root on Linux, run

```bash
week=bench/deterministic/week
d=$week/recovery/strike/ten-g3/e5/ka5/g5-replies/wing/transfer
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$d/replay.sh" "$t/bin" "$t/out"
```

This checks both full histories, compares the complete FENs before
23.Bd2 and after 24.Rxd2, enumerates legal replies and checks the two
forced captures. The array and bitboard checkers must agree on all
66 records. The output includes `target.tsv` for the transferred
Black wins, `targets` for the two 24.Rxd2 histories and `remaining`
for all ten full keys of the five unresolved Black moves.

## Search attempts

[Probes](probes.tsv) list GB10 CPU trials using the [pilot](../../../../../pilot/).
Runs a and b tried Black wins after 24.Rxd2 with different search
profiles. Each returned a zero disproof number in the search using
table hints. Neither produced a verified result. The opposite
direction in c and d also failed. Further probes split the five
remaining rook moves. [A separate trial](split.tsv) used no table
hints. No search score here is an adjudication.

The pilot runs used locally available antichess WDL tables for pruning
through six pieces. To repeat an individual row, build the pilot and
substitute its columns in the command below. Wall times and peak
resident memory in KiB are per process. At most two searches ran
concurrently on a shared worker.

```bash
PILOT_CACHE=1 bash "$week/recovery/strike/ten-g3/pilot/build.sh" "$t/pilot"
export WDL=/path/to/antichess/tables
PILOT_PRUNE=6 PILOT_SIDE="$side" PILOT_SIGN="$sign" \
  "$t/pilot/pilot" "$history" "$pieces" "$slots" "$profile" "$scale"
```
