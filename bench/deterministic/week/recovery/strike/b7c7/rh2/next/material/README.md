# A bishop endgame rules out a White win through 11.Qxe7

**Black has a strategy that prevents White from winning after 11.Qxe7.** This is a one-sided result. A forced Black win and a draw are both compatible with it. White still has 11.Qxf7 and 11.Qxf8 at the preceding position. The [earlier proof](../) covers three moves on turn 12. Here we account for the fourth, 12.Qxf8.

```text
1.c4 Nc6 2.Qb3 Nb4 3.Qxb4 d5 4.cxd5 Qxd5 5.Qxb7 Qxg2
6.Qxa8 Qxh2 7.Qxc8 Qxf2 8.Kxf2 g5 9.Rxh7 Rxh7 10.Qxe8 Rh2
11.Qxe7 Rxf2 12.Qxf8 Rxe2 13.Qxg8 Rxd2 14.Qxf7 Rxb2
15.Qxc7 Rxb1 16.Rxb1 g4 17.Qxa7 g3
```

This line records Black's choices. Both replay programs require every legal White option. The chess kings are ordinary capturable pieces. Captures are compulsory, and a side with no legal moves wins on its turn.

One revealing continuation is **18.Qf2 gxf2 19.Rb6 fxg1=B**. White has bishops on c1 and f1, a rook on b6 and a pawn on a2. Black has just one bishop on g1. The bishop on f1 is forever safe from the bishop on g1. To rule out a White win we must also rule out White immobilizing its own army.

## Why the material bound holds

The [checker](nonloss.cpp) requires exactly one Black bishop and a surviving White bishop on the other square color. White may have any subset of a queen, rook, two bishops, knight and one pawn on the a-file. The test applies only to these inventories.

1. Black's bishop stays on one square color. It cannot capture the White bishop on the opposite color. A White capture of Black's last piece gives Black an immediate win. The White pawn can therefore be assumed to stay on the a-file up to promotion. Check, pins and attacks on kings impose no restrictions in antichess.
2. Because White always retains at least one piece while play continues, White can win only by having no legal moves. At a position with no moves, every neighboring square along a slider's rays and every king or knight destination must be full of friendly pieces. An enemy occupant gives a capture. An empty destination gives a move if there are no captures, and a compulsory capture elsewhere already prevents stalemate.
3. Place the surviving bishop on each possible square. Add its immediate diagonal neighbors to a set of required friendly blockers. Pick one outstanding square and try every still-available White piece there, adding its own required squares. Each step consumes a piece. A branch with too many required squares is impossible. A branch with no outstanding squares would invalidate the argument, even if unused White pieces remained. This covers **every smaller surviving army** as well as the whole inventory.
4. The search gives a pawn a generous allowance, treating it as immobile anywhere on a2 through a7. It repeats the enumeration with the pawn replaced by a king, queen, rook, bishop or knight anywhere on the board. Even with this extra freedom, no self-blocking arrangement exists.

Black need not achieve any particular result beyond these endpoints. A Black stalemate is a Black win, and repetition or a draw rule cannot give White a win. This argument does not show that White can hold a draw.

## Replay and audit

Use the [week binaries](../../../../../../build.sh), a C++23 compiler, zstd and a new directory on Linux. No GPU, opening database or endgame tables are used by verification.

```sh
p=bench/deterministic/week/recovery/strike/b7c7/rh2/next/material
w=$PWD/build/cluster-bin
bash "$p/replay.sh" "$w" build/material-replay
```

Use the wrapper as the verification entry point. It calls the earlier replay, then derives the permitted Black wins from the actual DAGs and [ten small trees](cut.tsv) under both verifiers. It checks all signs and the side to move. The standalone C++ executable takes this verified list on trust.

The two C++ builds use independent rule engines to follow the exact history and generate legal moves. They share the strategy and proof argument. For the blocker search they use different formulas for the required squares and opposite orders of placing blockers. They examined 4,033 and 3,957 recursive states respectively. The complete strategy traces agreed byte for byte.

| Endpoint | Visits |
|---|---:|
| Verified Black win at an earlier certificate | 13 |
| Black win directly by the rules | 253 |
| Black cannot lose by the bishop argument | 43 |

The wrapper also tests that missing, substituted and duplicate proof histories fail. Inspect `squares.log` or `bits.log` for each history, side, board and legal alternatives. Board squares run from a1 through h8. The side flag is 1 for Black.

To reproduce the ten short trees using the [shared search](../../#search-again), run in a fresh directory under the repository root.

```sh
mkdir build/cut-test
cut -f1 "$p/cut.tsv" >build/cut-test/keys
while read -r key; do
    QUIET=16 build/rh2-search/split "$key" black 3200000 13 10 10 build/cut-test/holes
    test ! -s build/cut-test/holes || exit 1
done <build/cut-test/keys >build/cut-test/trees
cmp "$p/cut.tsv" build/cut-test/trees
```
