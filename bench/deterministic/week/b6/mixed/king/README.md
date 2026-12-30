# A knight retreat and the promotion to a second king

Two candidate Black defenses on the [3.b6 axb6 4.Qc2 route](../) deserve separate tests. Both start after **16.Ra1 d5**. Neither has a finite winning tree at its root here.

## 17.Kc2 Na7

**Thirty of White's 33 legal moves lose.** The [30 compact Black wins](a7.gz) have 1,014 nodes. The three remaining moves each force ...axb3.

| White choice | Black's only capture | Next White decision |
|---|---|---|
| 18.b3 | 18...axb3 | 19.Kxb3 forced |
| 18.b4 | 18...axb3 en passant | 19.Kxb3 forced |
| 18.Kb3 | 18...axb3 | The b2 pawn is still present and the king is gone |

The first two captures give the same board, turn and clock. The audit checks each exact history. A Black proof against both resulting positions, replayed at all three histories, would rule out 17.Kc2. White only needs one winning reply to 17...Na7 but would still have to meet 17...Nb8 and ...Nd8. The [17.Kc2 loss after a different move order](../../reorder/kc2/) does not apply.

```
After 18.b3 axb3          After 18.Kb3 axb3
8 . . . . . b n r        8 . . . . . b n r
7 n . . . p k . .        7 n . . . p k . .
6 . . . . . . . p        6 . . . . . . . p
5 . . . p . . . .        5 . . . p . . . .
4 . . . . . . . .        4 . . . . . . . .
3 N p . . . . . .        3 N p . . . . . .
2 . . K . B P . P        2 . P . . B P . P
1 R . . . . . . .        1 R . . . . . . .
  a b c d e f g h          a b c d e f g h
```

After 19.Kxb3, two Black alternatives have [checked partial coverage](twins.gz). **19...Nb5** offers a knight to both White minor pieces. White loses with 20.Nxb5. Only **20.Bxb5** remains open in that plan. **19...d4** leaves 20.Kc2, Kc3 and Rg1 open, with 29 verified Black wins against the 32 legal replies. Both sets replay in the ordinary and en passant histories. Black needs one complete defense against the pawn offers and a separate answer to 18.Kb3.

## 17.b3 axb3 18.Ra2 bxa2 19.Bd1 a1=K 20.Be2

Black can give away the new king with **20...Kb1 21.Nxb1**. The capture is compulsory. After **21...Bg7**, 21 of 22 White moves lose. Only **22.Bc4** lacks a finite win here. Black must answer 22...dxc4. Six of the 14 choices then lose to Black, with **23.Kc1, Kc2, Kc3, Kd3, Ke2, f3, f4 and h3** left in this finite-tree search.

The [27 Black trees](be2.gz) total 6,313 nodes. Both verifiers check them again under 17.b4 axb3 en passant. A proof covering all eight remaining decisions would refute 20.Be2. The six other White alternatives from the [parent study](../) would still need answers to prove a Black win after 19...a1=K.

## Reproduce the trees

Use Linux with Bash, C++23, gzip, zstd and GNU coreutils. From the repository root, choose fresh output directories.

```sh
w=$PWD/bench/deterministic/week
d=$w/b6/mixed/king
bash "$w/shortcut/build.sh" king-bin
bash "$d/replay.sh" king-bin king-test
bash "$d/regenerate.sh" king-bin king-regen
```

The [audit](audit.cpp) compares mailbox and bitboard legal sets with the full move history at each branching point. Every stored key ends with Black to move. Both independent checkers must return +1 and identical tree sizes. The generated `*.targets` files identify the checked and open histories. [Regeneration](regenerate.sh) reconstructs the selected wins from individual CPU searches, combines losing child trees where needed and compares the three archives byte for byte. Some child searches ask for a White win and return a checked White loss. A failed search alone supplies no result.

Each row in the generated `search.tsv` contains the job group, exact key, target color, slot limit, profile and scale. These selected rows exclude exploratory searches. Use [the earlier replay](../replay.sh) separately for the signs above these positions.

## A separate Black non-loss after 20.Be2

The compact [safety policy](hold.zst) excludes a forced White win after **20.Be2**. It can use draws as well as wins, so the eight open questions above remain relevant for a strict Black win. A draw threshold reached earlier during a replay would be safe for Black. The two verifiers examine all White moves, one legal Black move at every reachable Black decision and every terminal result. They do not assume that a cycle wins. Both start with the complete ordinary and en passant histories. The safety replay needs zstd but no endgame tables.

For discovery, compile the [pilot and policy tools](../../../recovery/strike/ten-g3/pilot/) with a local WDL collection. This is optional and missing tables can change the policy. The packed sequence contains move indices only. A truncated prefix is useful for resuming the proposal but cannot pass final verification.

```sh
p=$w/recovery/strike/ten-g3/pilot
bash "$p/build.sh" pilot
bash "$p/build-policy.sh" safety
key=$(awk '$1=="be2"{print $2}' king-test/b3.targets)
export WDL=/path/to/antichess/tables
export PILOT_PRUNE=6 WDL_PIECES=6 PILOT_SIDE=black PILOT_SIGN=1
pilot/pilot "$key" 4 33000000 13 4 >plan
safety/propose "$key" plan 32000000 8 /dev/null black >hold
safety/mail "$key" black <hold >stats
safety/bits "$key" black <hold |cmp - stats
```

The resumed planner processed 20,411,452 states, with 3,902,876 label probes in the resumed run after a 12.8-million-state cap. The resumed process rebuilt its queue from the saved prefix. The independent checkers include terminal material states omitted by the proposer. They visit 20,808,481 distinct states, with 13,875,568 Black decisions, 63,431,073 White edges and 413,144 terminal states. Running a single 32-million-state proposal skips the restart. A partial policy alone certifies nothing.

At **19...a1=K**, the earlier 15 checked White losses and this safety policy exclude 16 of 22 moves from a *forced White win*. They establish 15 losses and one result of at most a draw for White. **20.Nb1, Nc4, Kc1, Kc2, Ke1 or Ke2** would need investigation for a White win here. A failed bounded attempt against any of those does not settle it.

[Measured stages](times.tsv) are individual GNU time observations on one shared ARM worker. The seed phase is `be2-4/plan`. The optional forced-win completion `be2-4/find` hit a 33-million-step cap. The first policy proposal `hold4` exhausted its 12.8-million-state cap. The resumed proposal `hold4x` used the earlier prefix as a starting point. The last two rows measure the independent checks on the en passant order. These rows omit compilation, other attempts, compression and the first history's checks. They do not measure time to a forced win.
