# Testing 14...Rd8 against 14.Kd1

**Black has verified wins against 13 of the 16 White replies to 14...Rd8.** The other three are 15.Kc2, 15.Ke1 and 15.f3. None has a verdict here. This is the king move left over in the [joint study of the two f-pawn lines](../f3/).

Follow either [6.h3 move order](../) through 12...Rxf8, then 13.g4 g5 14.Kd1 Rd8.

```text
After 14...Rd8            After 15.f3 Ra8           After 17...d5 18.e4

8  . . . r . . . .        8  r . . . . . . .        8  . . . . . . . .
7  . . . . p p . p        7  . . . . p p . p        7  . . . . p p . p
6  . . k p . . . .        6  . . k p . . . .        6  . . k . . . . .
5  . . . . . . p .        5  . . . . . . p .        5  . . . p . . p .
4  . . . . . . P .        4  . . . . . . P .        4  . . . . P . P .
3  . . . . . . . .        3  . . . . . P . .        3  P . . . . P . .
2  . P . P P P . .        2  . P . P P . . .        2  . . . P . . . .
1  . N B K . B N .        1  . N B K . B N .        1  . . B K . B N .
   a b c d e f g h           a b c d e f g h           a b c d e f g h
```

On **15.f3 Ra8** only 16.Na3 remains open. The forced captures **16...Rxa3 17.bxa3** remove both the knight and rook. Against **17...d5**, eleven of twelve replies have certificates. The remaining 18.e4 forces 18...dxe4 19.fxe4. The resulting position is still open.

A [joint replay](replay.sh) starts from 14...Rd8, inserts the two proposed continuations and checks which replies are missing. It visits 12,599 states and stops at 15.Kc2, 15.Ke1 and 18.e4. These are gaps in the tested strategy. A different plan could have different gaps.

## Evidence

Thirteen [CUDA batches](batches.tsv) produced 1,338 signed [trees](trees.zst), including results for alternatives. The [trace](trace.zst) records batch, history key, proof number, disproof number, expansions, signed outcome for the mover and slot budget. Zero means unknown. Unsafe histories never receive a win by default.

Sixteen [pilot attempts](attempts.tsv) spent 1,001,495,191 expansions. We used four-piece exits, pruning level six, reset depth 42 and packed completion. Three successful [strategies](verified) cover 15.f4, 15.f3 Ra8 16.Ke1 and 15.f3 Rh8 16.Bh3. The last is outside the selected plan. The rows give key, sign, expanded visits, distinct states, decisions and depth. All 1,338 trees and all three strategies passed the two independent rule implementations in **both** move orders. These checks use no tablebases.

Run from the project root on Linux with Bash, C++23, SQLite development files and zstd.

```bash
w=bench/deterministic/week
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/week"
bash "$w/routes/shallow/h3/gpawn/kd1/replay.sh" "$t/week" "$t/proof"
```

The [replay time](replay.time) records elapsed seconds, user seconds, peak KiB and exit status. Success checks the reported gaps. No complete parent certificate is written.
