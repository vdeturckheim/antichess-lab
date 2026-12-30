# One Black plan for both captures after 12...d5

Following [the 10.Na3 branch](../kc3/README.md), White is still looking
for a win and Black is trying to refute it. This tests the sibling of
[12...h6](../safety/README.md).

```text
1.c4 Nc6 2.b4 Nxb4 3.Qa4 Nxa2 4.Qxa7 Rxa7 5.Rxa2 Rxa2
6.Bb2 Rxb2 7.e3 Rxd2 8.Kxd2 c5 9.Kc3 Qc7 10.Na3 Qxh2
11.Rxh2 b5 12.Nxb5 d5
```

White has exactly two captures. On either line Black can choose a
reply that forces White's other capture.

| White starts with | Black's plan | Halfmove clock before move 15 |
|---|---|---:|
| 13.Rxh7 | 13...Rxh7 14.cxd5 Bg4 | 1 |
| 13.cxd5 | 13...Bg4 14.Rxh7 Rxh7 | 0 |

Both reach `4kbn1/4pppr/8/1NpP4/6b1/2K1P3/5PP1/5BN1 w - -`.
Replaying the same Black strategies separately from each full history
refutes **20 of 24** White moves. **15.Be2, 15.f4, 15.Kb4 and 15.Nd6**
remain open in this test. This does not prove 12...d5 wins.

## A second opportunity to reuse proofs

15.Be2 forces 15...Bxe2 16.Nxe2. Black can choose 16...e6 or
16...e5. In each case 17.dxe6 fxe6 is forced. The first pawn capture
is en passant on the second line. The resulting board has four
relevant histories, two initial orders times two e-pawn moves.

Black refutes **19 of 23** White moves from each history.
**18.Kb4, 18.Na3, 18.Na7 and 18.Nd6** remain open. There are two
knight moves to d4, and both are covered. The verified 18.Nbd4
strategy uses 67,329 graph states. Its fully expanded tree would
contain 65,097,454,263 nodes.

## Independent replay

From the repository root with the [week binaries](../kc3/README.md)
available, run

```sh
here=bench/deterministic/week/alternatives/bc6/joint/d5
bash "$here/replay.sh" "$WEEK_BIN" fresh-d5
```

The script checks the legal alternatives, both clocks and the
forced continuations. It verifies 36 JSON trees and three move
streams under the applicable histories, giving 106 tree replays
and [ten DAG replays](dag.tsv). Both the mailbox and bitboard
checkers must accept every instance. The output directory includes
`open`, a list of 24 history keys across eight different unresolved
White choices. The 18th-move cases are nested under 15.Be2.

## Search notes

The short trees came from a shared GPU scout with counter128 ordering.
Its slot stages were 220,000, 1,300,000 and 3,200,000 on move 15, and
250,000, 1,100,000 and 2,800,000 on move 18. The CPU pilot found the
three larger strategies. [requests.tsv](requests.tsv) records the
source history, table cutoff, slots, completion budget, profile and
scale for each. To repeat the search with a local WDL collection and
the [pilot binaries](../../../../recovery/strike/ten-g3/pilot/README.md),
run the following in Bash.

```sh
export PILOT_SIDE=black PILOT_SIGN=1 PILOT_PRUNE=6 PILOT_RESET_DEPTH=14
export PILOT_DEFER_MISSING=1 WDL_PIECES=6 RAYON_NUM_THREADS=1
unset PILOT_MERGE PILOT_RESUME_PREFIX PILOT_RESUME_MOVES
pilot=bench/deterministic/week/recovery/strike/ten-g3/pilot
while read -r key pieces slots steps profile scale;do
    bash "$pilot/run.sh" "$PILOT_BIN" "$key" "discovery-${key: -4}" \
        "$pieces" "$slots" "$steps" "$profile" "$scale" </dev/null
done <"$here/requests.tsv"
```

Set `WDL` to your local search table directories before discovery.
The table inventory and the shared scout's state can change the
search. Replay requires neither tables nor a GPU. A failed search
contributes no verdict.
