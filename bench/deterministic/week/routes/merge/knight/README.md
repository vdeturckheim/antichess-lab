# A test of the 7.Nxf3 strategy

At **16.Bxd2**, 12 of Black's 15 choices lose. That makes this a useful place to test an entire candidate strategy. A forced win for Black here would prove a Black win after 7.Nxf3. A White win or non-loss here would require changing an earlier Black choice. Neither side has a verified verdict here.

```text
1.c4 b5 2.cxb5 d6 3.Qc2 Bb7 4.Qxh7 Rxh7
5.f3 Rxh2 6.Rxh2 Bxf3 7.Nxf3 Nc6 8.bxc6 g5
9.Nxg5 Rc8 10.Nxf7 Kxf7 11.Rh6 Nxh6 12.g4 Nxg4
13.Kf2 Nxf2 14.e4 Nxe4 15.Ba6 Nxd2 16.Bxd2

8 . . r q . b . .
7 p . p . p k . .
6 B . P p . . . .
5 . . . . . . . .
4 . . . . . . . .
3 . . . . . . . .
2 P P . B . . . .
1 R N . . . . . .
  a b c d e f g h
```

The check enumerates every legal White alternative **starting after 7.Nxf3**, keeping Black's choices fixed along this line. Both verifiers confirm **73 Black wins** covering 9,643 expanded nodes. The 57 earlier proofs are in [support.zst](rank3/support.zst). CUDA supplied 14 wins against the other 15th moves. The CPU supplied the remaining two, 16.Nxd2 and 16.Bxc8. Other replies to 6...Bxf3 belong to the [larger plan](../).

| Remaining Black option | Required captures or choices | White alternatives proved losing here |
|---|---|---:|
| 16...Kg6 | 17.Bxc8 Qxc8 | 10 of 15 at move 18 |
| 16...Kg7 | 17.Bxc8 Qxc8 | 11 of 15 at move 18 |
| 16...Bh6 | 17.Bxc8 or 17.Bxh6 | 1 of 2 at move 17 |

After 16...Bh6 only 17.Bxh6 is still open in this archive. The mandatory captures in both king lines leave different king squares. No proof was copied from one to the other. The twelve losing Black moves are certified by supplying one verified White win for each.

## Replay on Linux

Use the [week dependencies](../../../). The check needs neither a GPU nor tablebases.

```bash
p=bench/deterministic/week
d=$p/routes/merge
t=$(mktemp -d)
CERT_NODES=2000000 bash "$p/build.sh" "$t/tools"
bash "$d/build.sh" "$t/bin"
bash "$d/knight/replay.sh" "$t/tools" "$t/bin" "$t/check"
```

The output includes the 73 required histories in `needed`, their signed results in `selected.checked`, White's counters in `counters.checked` and the remaining king lines in `f7g6.open` and `f7g7.open`. A positive sign means a win for the side to move.

## Generating the candidates

Each rank ran one [CUDA scout](../../../gpu/) on each of three sets, sharded in move generator order by zero-based row modulo four. The first set tested 15 White moves. The second tested 59 histories one White move after Black's 15 choices. The third tested 30 White replies across the king lines. Each directory records the raw round and score files in the pairs `rounds.tsv` and `scores.tsv`, `turn17` and `t17score`, and `turn18` and `t18score`. The 85 verified GPU results include wins for both sides. Queue waits vary with other work on the machine.

To repeat a shard, set `owner` to the running local service directory and `rank` to 0 through 3. Use the variables from the replay block.

```bash
g++ -O3 -std=c++23 -I. "$p/b6/reorder/successors.cpp" -o "$t/successors"
bash "$d/knight/screen.sh" "$t/tools" "$t/successors" "$owner" "$rank" "$t/search"
```

We ran the [four-piece pilot](../../../recovery/strike/ten-g3/pilot/) with 9,650,000 slots, profile 13, scale 4, Black as the proving side and pruning level 6 for 16.Nxd2 and 16.Bxc8. The raw logs in [rank 1](rank1/extra) and [rank 3](rank3/extra) start with pilot and completion counters. The four time rows give wall seconds, user seconds, peak KiB and exit status for proposal, completion and both checks. The archive stores these two small proofs unfolded alongside the other certificates.
