# The 9.bxc6 branch after 1.c4 Nc6 2.Qa4

**9...f6 loses to 10.Kd3.** The certificate covers all 16 legal replies to 10.Kd3 and contains 158,680 nodes. Together with the [eleven earlier wins](../rc8/), White now has a verified win against **12 of 17 replies** after this line.

```
1.c4 Nc6 2.Qa4 b5 3.Qxb5 Nb4 4.Qxd7 Bxd7
5.Na3 Nxa2 6.Rxa2 Bb5 7.cxb5 Qxd2 8.Kxd2 c6 9.bxc6
```

Five Black moves remain [open](open.txt) in this study. They are Kd8, f5, g5, g6 and h5. This leaves 9.bxc6, 2.Qa4 and 1.c4 unresolved here.

## Two chances to offer a knight

The last difficult defense to 10.Kd3 was 10...h6. White can give away the rook on h6 and promote to a second king.

```
9...f6 10.Kd3 h6 11.Bxh6 Rxh6 12.Kd4 Rxh2
13.Rxh2 Nh6 14.Rxh6 gxh6 15.Kc5 Kd7
16.cxd7 Rc8 17.dxc8=K Bg7 18.Nf3
```

Against either 18...Bf8 or 18...a6, White plays **19.Ne5 fxe5 20.Kc7**. The promoted king leaves c8. The two boards differ, so we searched and verified each continuation separately. Trying earlier White choices helped us avoid several long pawn endings.

## 9...h5 and a shared rook capture

After **9...h5 10.b3**, White wins against 17 of 18 legal replies. **10...Nh6** remains open. The proof against 10...Kd7 uses an exact transposition.

```
10...Kd7 11.cxd7 Rc8 12.dxc8=K Rh7 13.g4 hxg4 14.Nb5 Rxh2
10...Kd7 11.cxd7 Rc8 12.dxc8=K Rh6 13.g4 hxg4 14.Nb5 Rxh2
```

The rook reaches h2 from two starting squares. In both histories White can play 15.Nxa7 and answer 15...Rxf2 with 16.e3. The [transfer](transfers.txt) saves a search. We compare reconstructed FENs and check the candidate again against the entire second history, including repetitions and quiet clocks.

## Reproduce

On Linux with Bash, gzip, awk and a C++23 compiler, run from the repository root

```sh
bash bench/deterministic/week/alternatives/bxc6/verify.sh
bash bench/deterministic/week/alternatives/bxc6/rerun.sh /tmp/bxc6-new
```

The first command checks the prior proofs and replays the [18 additional certificates](extra.tsv.gz) with two independent implementations. It checks the partition of legal moves at 9.bxc6 and 10.b3. The new certificates contain 178,467 nodes in total.

The second command needs a new directory. It runs [45 selected native jobs](attempts.csv), combines proofs and compares every outcome. The selected jobs recorded 499,432,437 expansions. Their individual elapsed times exclude failed experiments, strategy selection, composition and final verification.
