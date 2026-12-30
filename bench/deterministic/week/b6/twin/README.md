# Two histories of the same unresolved position

After the [open line](../README.md) ending in 16.Ra1 d5, **17.b3 axb3** and **17.b4 axb3 en passant** lead to the same White-to-move position. The intervening b-pawn is removed on b3 or b4 respectively. Both captures reset the halfmove clock.

```
5bnr/4pk2/2n4p/3p4/8/Np6/3KBP1P/R7 w - - 0 18
```

We verified Black wins against 20 of the 32 legal White choices. The other 12 remain open in this set of proofs.

```
18.Ra2   18.Rd1   18.Re1   18.Rf1   18.Rh1   18.Kc1
18.Ke1   18.Ba6   18.Bf1   18.f3    18.h3    18.h4
```

A forced win for White here would close both incoming paths. A Black win would require coverage of every remaining White choice. This transposition alone supplies no result for the position or either 17th move.

## Reproduce and audit

From the repository root run

```sh
bash bench/deterministic/week/b6/twin/verify.sh > open18.txt
```

The script rebuilds the 20 Black strategies from `attempts.csv` using the native split solver. The search includes every required reply and uses profile 14, scale 4 and a cap of 940,000 slots per job. After byte comparison with `ordinary.tsv.gz`, the script replays the same strategies under **both full histories** using the independent square-based verifier and the separate bitboard checker. The 1,006 tree nodes per history represent 20 proofs reused across two histories. Signs are positive for Black, who is to move at each certificate root. The timing rows measure the selected searches and exclude exploratory work.

Each output line is a complete key for one open White choice. The first 12 keys use the ordinary capture and the last 12 use the en passant capture.
