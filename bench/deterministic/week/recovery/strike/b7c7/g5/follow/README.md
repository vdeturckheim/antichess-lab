# Testing the two alternatives to 8...g5

**[White can hold against 14...Ng7](hold/)** in the tested 11.Kg3 Rh4 line. The four gaps below describe the earlier state. The 21.d4 defense prevents this Black policy from winning.

Both 8...h5 and 8...Nf6 remain open. These results narrow the [seven histories](../next.keys) at the first three bottlenecks. All counts below describe particular positions in antichess. They do not measure progress toward solving 1.c4.

```text
1.c4 Nc6 2.Qb3 Nb4 3.Qxb4 d5 4.cxd5 Qxd5 5.Qxb7 Qxg2
6.Qxa8 Qxh2 7.Qxc8 Qxf2 8.Kxf2
```

## 8...h5

White wins after **9.Qxe8 g5** by 10.Rxh5 Rxh5, and also after **9.Rxh5 Rxh5 10.Qxe8 g5**. Both routes meet the existing [8...g5 proof](../) after 9.Rxh7 Rxh7 10.Qxe8 Rh5. The double pawn push in the second route leaves no legal en passant capture. We extracted the White strategy and replayed it starting at each actual history. The two verifiers agree on 319,623 and 319,621 unfolded visits respectively.

After **9.Qxe8 e6 10.Qxe6 fxe6 11.Rxh5 Rxh5**, Black has finite wins against 17 of 19 White moves. The open continuations are

* **12.Kg2**. White wins against 25 of 29 replies. The remaining candidates here are Rh1, Rh2, Rh3 and Ba3.
* **12.a3 Bxa3**. Black wins against both 13.Rxa3 and 13.Nxa3. After **13.bxa3**, White wins against 13 of 24 replies. On the candidate 13...Rh3, the only two responses are 14.Nxh3, which loses, and 14.Bxh3, which is open.

All these certificates were checked again after the two other move orders, with Rxh5 before Qxe6 or before Qxe8.

## 8...Nf6

After **9.Qxe8 Nxe8 10.Rxh7 Rxh7**, White wins against 16 of 19 replies to 11.Kg2 and 15 of 19 replies to 11.Kg3. Reversing the two pairs of captures also passes both replays.

| White move | Black candidates left in this sample |
|---|---|
| 11.Kg2 | Rh1, Rh2, Rh3 |
| 11.Kg3 | Rh2, Rh3, Rh4, g5 |

Both 11...Rh2 lines force 12.Kxh2. Black should avoid 12...c5 and 12...e5 at the common position. A search here could settle both branches with one strategy, subject to replay at each history.

### Reducing 11.Kg3 Rh4 to two positions

We fixed one Black policy. White's captures from moves 12 through 17 are forced.

```text
11.Kg3 Rh4 12.Kxh4 g5 13.Kxg5 Bh6 14.Kxh6 Ng7
15.Kxg7 a5 16.Kxf7 c5 17.Kxe7 c4
```

**21 of 22 White moves lose** here. At 18.a3 a4 every response except 19.b3 and 19.b4 loses. Both allow 19...cxb3, en passant in the second case. The only unresolved White continuations then run through 20.Ra2 bxa2, either 21.Bb2 or 21.d4, and 21...axb1=B 22.e4 Bxe4. The four histories yield two different positions with White to move. Their FENs are in the replay output `rh4-fens`. Black wins at both, if confirmed and assembled, would suffice for this policy. A White win in either would only refute this policy. The surviving black a-pawn makes a lone-bishop argument inapplicable.

## Reproduce

From the repository root on Linux with Bash, Zstandard and the native build dependencies described [one level up](../)

```sh
week=bench/deterministic/week
p=$week/recovery/strike/b7c7/g5/follow
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$week/recovery/pawn/nh4/build.sh" "$t/bin" "$t/white"
bash "$p/replay.sh" "$t/bin" "$t/white" "$t/replayed"
```

Discovery used native CPU frontier splits, principally profiles 14/6 and 13/10 (profile and scale), with opposite-side searches to eliminate alternatives. For the Rh4 line the bishop filter was disabled to explore promotions. The compressed file contains 284 finite strategy trees, including 21 sibling proofs at move 18 and 172 deeper ones under 18.a3. The script expands each named cut, requires every covered child to have a winning strategy for the new side to move, and compares array and bitboard replays across all 630 exact histories. It also reconstructs the two White DAGs directly from the parent proof. No tablebase, GPU or search is required. The `frontier` file lists moves omitted at each cut, including moves that lead to deeper cuts. Only the replayed strategies establish wins.
