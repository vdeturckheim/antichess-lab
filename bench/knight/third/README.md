# Two ways to take the knight after 16...Nc5

The [second checkpoint](../BA6.md) left 11...g5 unresolved. The following results concern positions **below that reply**. They are independently verified White wins or Black wins, with no priority claim. They do not settle 11...g5 or 1.c4.

    1.c4 b5 2.cxb5 e6 3.Nc3 d5 4.Nxd5 Qxd5 5.Qc2 Qxd2
    6.Kxd2 Ne7 7.Qxc7 Nd7 8.Qxa7 Rxa7 9.b4 Rxa2 10.Rxa2 Ba6
    11.bxa6 g5

White wins after **12.a7 e5** via **13.a8=K**. The `after-a7-e5.dag` strategy starts with this promotion to a non-royal king. The proof says nothing about the optimality of that promotion or other Black replies to 12.a7.

The other branch begins here.

    12.f4 gxf4 13.e3 fxe3 14.Kxe3 e5 15.Kd2 e4 16.Rc2 Nc5

**White wins after 15...e4** with 16.Rc2. The composite strategy `after-e4.dag` handles every Black response to 16.Rc2. Its hardest line was 16...Nc5, answered by 17.Rxc5. All 16 legal Black replies after that rook capture are covered. The checker counted 10,456,959,274,202 expanded nodes with multiplicity, 298,473 distinct positions and 150,899 choices. The height was 144 and the longest quiet run was 80 plies. These numbers describe a checked strategy. They are neither the search effort nor a proof of minimality.

Both 17.bxc5 and 17.Rxc5 are mandatory-capture options. The table records wins from the indicated descendants, with White to move in every row. The last column counts the longest run of consecutive quiet plies.

| After 16...Nc5 | Winner | Stream | Expanded nodes | Distinct positions | Choices | Height | Quiet |
|---|---|---|---:|---:|---:|---:|---:|
| 17.bxc5 Bg7 18.Rc3 Bxc3 19.Kxc3 e3 | White | after-e3.dag | 41,090,361,066 | 108,104 | 56,745 | 146 | 59 |
| 17.bxc5 Bg7 18.Rc3 Bxc3 19.Kxc3 h6 20.Bxh6 Rxh6 21.Ne2 Rxa6 22.c6 Nxc6 | Black | after-nxc6.dag | 91,277 | 22,266 | 10,746 | 47 | 10 |
| 17.Rxc5 e3 | White | after-r-e3.dag | 4,541,420,821 | 74,997 | 39,658 | 126 | 49 |
| 17.Rxc5 h5 | White | after-r-h5.dag | 8,779,717,898,800 | 85,073 | 47,829 | 140 | 79 |
| 17.Rxc5 Nf5 | White | after-r-nf5.dag | 1,673,952,065,802 | 177,376 | 86,564 | 134 | 80 |

The White strategy against 19...e3 starts with 20.Bxe3. A critical later position on that path was resolved by [26.Ke4](../ke4/), combining a material exclusion with a frozen strategy pool. The separate Black win after 22...Nxc6 covers all 18 White replies there. It refutes the plan of playing 22.c6 after 21...Rxa6. It does not prove that 21.Ne2 loses. The other White strategy answers 17.Rxc5 e3 with 18.Kxe3.

After 17.Rxc5 h5, the tactic 18.Rxh5 Rxh5 19.Bd3 lets Black take the rook pawn or bishop first. The two orders transpose after 21.Rxh2 or 21.Kxd3. Reusing the common strategy still required replaying the entire parent with its clock. This explains the large ratio between tree size and distinct positions.

### A seven-man refutation

    17.Rxc5 Nf5 18.Rxf5 Bxb4 19.Rxf7 Bxd2 20.Bxd2 Kxf7
    21.Bd3 exd3 22.Ne2 dxe2 23.Rf1 exf1=R 24.Bf4 Rxf4

Black wins from here. The stream `after-rxf4.dag` covers all five legal White replies. The independent replay measured 117,336,553,546,766 expanded nodes, 569,971 distinct positions, 382,886 Black choices, height 137 and maximum quiet run 97. Seven DFPN results from dBlack15 and eight from dBlack16 cover the short cases. The two hard cases follow 25.g4 Rxg4 26.h4 Rxh4 or 25.h4 Rxh4 26.g4 Rxg4, then 27.a7 Kf8 28.a8=K. [Lichess antichess](https://tablebase.lichess.ovh/antichess?fen=7r%2F5k1p%2FP7%2F8%2F7r%2F8%2F8%2F8%20w%20-%20-%200%2027) signaled the loss after 26...Rxh4, as did [the other position](https://tablebase.lichess.ovh/antichess?fen=7r%2F5k1p%2FP7%2F8%2F6r1%2F8%2F8%2F8%20w%20-%20-%200%2027). The [king-promotion study](../../../proving-c4/king/) supplied both independently checkable Black strategies. The join recomputed choices using the resulting union of states. No oracle calls occur in replay.

The successful White proof above avoids this branch. Its alternative after 20...Kxf7 is 21.Be1. One key defense was 21...Rf8, answered by 22.g3.

### An apparent draw barrier

The other plan, 20.Rxh7 Rxh7 21.Bxd2 Rxh2 22.Rxh2, had White witnesses against five of six Black replies. Against 22...e3 23.Bxe3 Kd8, dBlack19 proved Black wins against 26 of 27 legal moves. After the sole other move 24.Ba7 Kc8, dBlack20 proved Black wins against 21 of 22 moves. This leaves only 25.Bb8 Kxb8. The [public six-piece table](https://tablebase.lichess.ovh/antichess?fen=1k6%2F8%2FP7%2F8%2F8%2F8%2F6PR%2F5BN1%20w%20-%20-%200%2026) reports a draw. The archive proves the exclusions directly. The draw remains an external observation. A [different six-man draw probe](https://tablebase.lichess.ovh/antichess?fen=1B6%2F8%2F7B%2F8%2F8%2F8%2F4b1PP%2F7R%20w%20-%20-%200%2028) after an opposite-color bishop promotion also informed which lines to stop searching. Neither value enters the verifier.

## Other continuations of 15.Kd2

After **15...Bg7 16.Ne2 Ng6**, White wins via 17.Ra1. The replay of `after-ng6.dag` counted 6,967,213,690,897,205 expanded nodes, 103,700 distinct positions, 52,267 choices, height 178 and 82 consecutive quiet plies at most.

After **15...Bg7 16.Ne2 Bh6 17.Nd4 Bxd2**, Black wins. The replay of `refute-nd4.dag` checked both 18.Bxd2 and 18.Rxd2. Combining 44 strategies gave 317,225 expanded nodes, 118,374 distinct positions, 54,464 choices, height 63 and longest quiet run 17. The proposed knight sacrifice fails. Other White moves on move 17 remain possible.

The current partial strategy after 15...Bg7 16.Ne2 has unclosed continuations after two of the 23 Black replies, 16...f6 and 16...Bh6. After 15...Kd8 16.Bd3 it has unclosed continuations only against 16...e4 among 21 Black replies. These are counts of missing branches in a plan assembled from candidates. Neither parent has a complete verified proof. Both would have to pass replay from the earlier FEN. After packing, these two reports can be inspected from the repository root using the command below. The first field of an unresolved line is a question mark and its second field is the Black reply.

```bash
prefix="g8e7 c2c7 b8d7 c7a7 a8a7 b2b4 a7a2 a1a2 c8a6 b5a6 g7g5 f2f4 g5f4 e2e3 f4e3 d2e3 e6e5 e3d2"
bench/knight/join-extra.sh $prefix f8g7 g1e2
bench/knight/join-extra.sh $prefix e8d8 f1d3
```

## Archive and methods

The archive contains **7,634 independently replayed path certificates**, 7,286 for White and 348 for Black. The 2,338 harvest trials and 511 ordinary trials reported 61,942,890,702 search expansions. Concurrent worker durations sum to 9.513 worker-hours, and the largest recorded search RSS was 9,165,184 KiB. These CPU measurements exclude index construction, separate tablebase work, aggregate strategy assembly and final replay. They provide no CPU versus GPU comparison. Paths, transpositions, subtrees and previous campaigns overlap. The certificate count does not measure separate discoveries.

The [manifest](certificates.tsv) maps relative stream names to the winning side, expected expanded nodes and UCI paths from the standard initial board. The independent checker reconstructs each starting FEN, including its halfmove clock. Verification begins at that position. An earlier ancestor requires its own complete replay, including checks for repetitions and quiet runs. The joining heuristic can copy candidate moves between same-depth transpositions while ignoring the halfmove clock. Replay of every final join retains the real clock.

The [harvest trials](harvested.csv.gz) record completed child streams and unanswered continuations from several candidate plans. These are overlapping counts. Neither a zero frontier nor an empty output establishes an outcome. The [ordinary trials](trials.csv.gz) search the opposing objective. Unresolved and rejected outputs do not establish draws. Multiple strategies at a path are reduced to one independently verified stream for archiving. Different paths may still transpose.

The fourth White pool had 20,052 earlier strategies and 5,263,855 distinct positions. After dGraph32 the fifth pool added strategies from that wave and the preceding 31, reaching 25,066 input streams, 6,116,081 distinct positions and 4,656,747 occupied slots. The sixth pool added waves 33 through 55 and indexed 27,102 streams with 6,495,741 distinct states and 4,897,971 occupied slots. Each trial using a pool kept it immutable. The [driver](../third.sh) gives the per-trial order keys, table sizes and generation rules.

## Independent replay

Run from the repository root on Linux with Bash and GCC supporting C++23. No tablebase or search pool is needed.

```bash
bench/openhunt/build.sh
bench/knight/white-dag.sh
bench/knight/replay.sh bench/knight/third
```

## Search reproduction

First follow the [previous search](../BA6.md#fresh-search) including its dependencies, retaining all per-trial outputs. The two king-promotion inputs in `proving-c4/king/` are required for the final Black join. To supply a regenerated pair instead, set `KING_DIR` to a directory holding `rook-h4.dag` and `rook-g4.dag`. The example uses four workers. Use an empty build directory before the first checkpoint to avoid resuming earlier measurements.

```bash
set -euo pipefail
export CORES='0 1 2 3'
bench/knight/third.sh
bench/knight/extra-pack.sh
```

The packer audits the generated lists, composes complete strategies and replays every retained stream. The files appear under `build/knight/third-checkpoint`.
