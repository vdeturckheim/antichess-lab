# King promotion after 3.a4

The following antichess line leaves Black to play with White kings on **a8 and e1**.

```
1.c4 b5 2.cxb5 d6 3.a4 Nc6 4.bxc6 Bb7 5.cxb7 Qd7
6.bxa8=K Qxa4 7.Qxa4
```

The proposed **7...a5** strategy remains open. We have 58 independently replayed Black wins on side branches and 11 separate White wins against other Black decisions. These certificates do not determine 7.Qxa4, 3.a4 or 1.c4.

## Where Black still needs a proof

After 7...a5 White has two captures. **8.Qxe8 loses**. Capturing a king does not end an antichess game. The other capture leads to the candidate continuation **8.Qxa5 Nf6 9.Qxc7 Ng4**. Now both captures by the queen must be handled.

| Chosen continuation | Verified Black wins | Unresolved White moves |
|---|---:|---|
| 10.Qxd6 exd6 | 10 of 25 | Ka7, Kb7, Kb8, Kd1, Ra3, Ra4, Ra6, Na3, Nf3, b3, b4, e3, f3, f4, h3 |
| 10.Qxe7 Bxe7 | 24 of 25 | 11.h3 |
| 11.h3 Nxf2 12.Kxf2 Bd8 | 23 of 26 | 13.Ra5, 13.Na3, 13.b4 |

The last row replaces the single unresolved move in the preceding row. That leaves [18 open histories](open.txt). Alternative Black replies could change these obligations. The counts do not estimate remaining search time.

## White counterexamples

These 11 Black choices each allow a verified White win. The rows list one winning continuation for each choice. Black's king on e8 is a legal capture with no check or checkmate rule.

| Prefix after 7.Qxa4 | Black choice | White response |
|---|---|---|
| 7...a5 8.Qxa5 | 8...e5 | 9.Qxe5 |
| same, then 8...Nf6 9.Qxc7 | 9...d5 or 9...Rg8 | 10.Qxe7 |
| same through 9.Qxc7 | 9...e5, 9...Kd7, 9...Nd5, 9...g5 or 9...h5 | 10.Qxd6 |
| same through 9.Qxc7 | 9...e6 | 10.Qxf7 |
| same, then 9...Ng4 10.Qxe7 | 10...Nxf2 or 10...Nxh2 | 11.Qxe8 |

This eliminates eight of the 16 legal Black choices after 9.Qxc7. In particular, **9...Kd7 10.Qxd6** took multiple rounds to establish. We ranked candidates by the ratio of proof to disproof numbers at the Black-to-move child after each White capture. A high ratio triggered a White-directed search. Each incomplete search emitted exact certificates and a list of missing replies. We searched these replies separately and joined the certificates into a 14,610-node proof. Neither the ratio nor an exhausted search budget supplies an outcome.

## Replay and reproduce

From the repository root with Bash, gzip, awk and a C++23 compiler, run

```sh
bash bench/deterministic/week/king/verify.sh
bash bench/deterministic/week/king/rerun.sh /tmp/king-reproduction
```

The second command needs a fresh output directory. The first verifies all 69 certificates from the initial position using both [square](../../check.cpp) and [bitboard](../shortcut/bits.cpp) rules. It reconstructs the missing siblings from the 18 full histories and checks the exact set of Black proofs. The signs are relative to the player to move. The Black file contains 12,709 proof nodes, the White file 18,847.

The second command runs 55 selected [native DFPN jobs](attempts.csv), assembles the White responses and compares both sets of certificates byte for byte. These jobs recorded 90,924,798 expansions. The CSV covers this reproducible subset of the campaign and excludes other exploratory searches, compilation, joining and replay. Job times are elapsed seconds under concurrent load.
