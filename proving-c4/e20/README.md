# 12.e4 leaves 12...f6 to check

**Update.** The [full 12.e4 proof](../e4win/) now covers 12...f6 as well. This earlier snapshot records the first 20 replies.

For 1.c4 b5 2.cxb5 e6 3.Nc3 d5 4.Nxd5 Qxd5 5.Qc2 Qxd2 6.Kxd2 Ne7 7.Qxc7 Nd7 8.Qxa7 Rxa7 9.b4 Rxa2 10.Rxa2 Ba6 11.bxa6 g5 12.e4, these strategies demonstrate White wins against 20 of 21 legal Black replies, conditional on the WDL probes below. **12...f6 is unclassified here.** No claim follows about the opening or the value of 12.e4 itself.

```text
4kb1r/3nnp1p/P3p3/6p1/1P2P3/8/R2K1PPP/2B2BNR b - e3 0 12
```

The e3 en passant square records White's two-square push. No Black pawn can take on e3. The replay reconstructs the position from the initial board under compulsory capture, king capture, king promotion and stalemate-win rules.

Seventeen replies terminate entirely within the certificates. Three more use strict White-win WDL probes after clock resets. Two of the latter, 12...Nf5 and ...Nd5, reach the same position by 13.exf5 Bxb4 14.fxe6 or 13.exd5 Bxb4 14.dxe6. Against 14...Bxd2, White chooses 15.Rxd2 fxe6 16.Rxd7 Kxd7 17.Bxg5. Each of the two certificates covers all alternatives and contains 92,114 distinct visited states after the first Black move. They share many states, so their counts cannot be added to obtain unique coverage.

## Verification

Run `bash proving-c4/e20/verify.sh` from the repository root with xz, C++23, Rust 2024, curl and SHA-256 tools. This downloads 594 checksum-pinned files totalling 13,435,501,024 bytes from [Lichess antichess tables](https://tablebase.lichess.ovh/tables/antichess/) into a temporary directory. For a local cache use `ANTICHESS_TABLES=/absolute/path/to/tables bash proving-c4/e20/verify.sh`. No table data is bundled.

The replay regenerates all Black responses in ascending UCI order. For each newly visited nonterminal position the stream gives the legal White choice, a dash for all Black replies or an asterisk for a WDL exit immediately after a pawn move or capture. The array-based checker rejects unfinished references, repetitions and 100-ply quiet stretches. The separate Rust probe confirms all 17,611 distinct frontier rows are strict White wins relative to the named tables. Results use this clock convention and these exact table versions.
