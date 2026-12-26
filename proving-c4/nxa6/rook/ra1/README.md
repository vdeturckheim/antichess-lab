# 19.Ra1 after 18.Ne2 b2

**Historical reduction.** The [parent study](../) now includes a complete proof to terminal states with no table assumptions. The smaller certificate here relies on two Syzygy giveaway WDL entries. From the [17...Nxa6 position](../../), the line 18.Ne2 b2 19.Ra1 leaves

```
r1b5/8/np2p3/8/4P3/8/1p2N1PP/R7 b - - 1 19
```

Black plays 19...bxa1=N. The certificate covers all legal White defenses until a terminal position or one of two exact boards in [frontier.txt](frontier.txt). Both exceptions follow a White pawn capturing on g8 and promoting to a non-royal king. Both reset the halfmove clock and make prior repetitions irrelevant. The independently probed result in each case is a full win for Black, with neither a cursed win nor a draw accepted.

## Reproduce

Run `bash proving-c4/nxa6/rook/ra1/verify.sh` from the repository root. It needs Bash, C++23, Cargo with Rust 1.95 or later, curl and a SHA-256 utility. It fetches about 356 MB from the Lichess [five-piece](https://tablebase.lichess.ovh/tables/antichess/2-3-4-5-giveaway/) and [six-piece](https://tablebase.lichess.ovh/tables/antichess/6-giveaway/) archives into a temporary directory. Alternatively set `ANTICHESS_TABLES` to an absolute path containing both files listed in [SHA256SUMS](SHA256SUMS). The probe uses only these two files and the locked Shakmaty dependencies. No table files are distributed here.

Running `bash proving-c4/nxa6/rook/ra1/replay.sh` checks the conditional reduction alone. The C++ verifier replays the opening, generates every defense, checks Black's move stream, enforces the clock and rejects cycles. It treats each listed board as an explicit leaf only after h7g8k. The stream follows the [parent study](../) format with no Black move consumed at a frontier leaf. The separate Rust probe checks the exact WDL assumptions.

## Size and scope

The reduction covers 256,017 distinct states before the two frontier boards and 1,886,577,165,173 nodes with transpositions expanded. The longest path in the reduction is 152 plies, with at most 48 consecutive quiet plies. These counts stop at the frontier. The continuation inside each tablebase is outside this certificate. This result alone leaves 19.Rc1 open.
