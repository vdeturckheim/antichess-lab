# White beats 21...a5 even after promotion to king

In the first [10.e4 strategy](../ten4/) under **1.c4 Nc6 2.Qc2**, White wins against seven of eleven Black moves after 21.dxe6. The four remaining moves leave 10.e4 and 2.Qc2 open.

| Black choice | Checked result |
|---|---|
| Rb8, Rd8, Re8, Rf8, Rg8, Rh8 | White wins |
| a5 | White wins with 22.Rb1 |
| a6, Rc8, c5, c6 | Unresolved here |

Both capture orders on move 14 pass replay. The first is 14.cxd5 exd5 15.exd5 and the second is 14.exd5 exd5 15.cxd5. The checks keep each opening history through the en passant capture 20.fxg6. In the other 10.e4 strategy White beats [all four single pawn advances](bishop/), including [19...a6 20.Bxa6](bxa6/). The four double steps remain open.

## Steering the pawns

After six direct wins, the GPU ranked 22.Rb1 first against each of the five remaining Black choices. Of 54 Black replies across those positions, 49 lose to White and the other five are ...Rb8. All five force 23.Rxb8. Black has two pawns left. Across these positions there are 16 legal Black continuations.

The [restricted search](funnel.cpp) tries White waiting moves and sacrifices. It needs a successful continuation for every Black response. Eleven of the sixteen continuations work, including all three after 21...a5. The 70 paths per capture order converge on one position before Black promotes. The fullmove counter varies. One example is

```text
21...a5 22.Rb1 Rb8 23.Rxb8 c5 24.Rd1 a4 25.Rd3 c4
26.Bf4 cxd3 27.Be2 dxe2 28.Be3
1R6/8/4P1P1/8/p7/P3B3/4p1PP/8 b - - 1 28
```

White beats all five promotions. Short trees handle queen, rook, bishop and knight. For promotion to a **non-royal king**, a search that exhausted 46 million completion steps left us with a [safety policy](khold.safe). It permitted cycles. Completing a later [checkpoint](checkpoint.zst) produced a [winning strategy](king.zst). The earlier policy remains a regression test. Only the winning strategy enters the parent proof.

| Certificate | Distinct states | White decisions | Height in plies | Unfolded visits |
|---|---:|---:|---:|---:|
| [After ...e1=K](king.sign) | 2,003,287 | 1,292,958 | 152 | 191,290,211,906,051,715,073 |
| [After 21...a5](a5.sign) | 2,003,642 | 1,293,125 | 168 | 1,339,031,483,342,362,006,791 |

The visits count the unrolled strategy with repeated positions. They do not measure search work.

## Reproduce on Linux

Use the week C++23 build, GNU utilities and zstd. Verification needs no GPU or tables.

```sh
week=bench/deterministic/week
d=$week/recovery/qc2-revisit
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$d/replay.sh" "$t/bin" "$t/test"
```

[Replay](replay.sh) checks the [59 trees](sign), the safety policy and Black move coverage. The [batch driver](shared.cpp) uses the [existing White verifier sources](../pawn/nh4/build.sh) to replay the discovery prefix and 140 histories through the king promotion. Both implementations require identical endpoint boards, including en passant, and zero quiet clocks. Each checks the shared suffix against all preceding boards across all prefixes and the longest incoming depth. A negative control mixes two legal king promotions ending on different boards. Both checkers must reject it.

[Assembly](resolve.sh) uses the ordinary White joiner and verifies the complete strategy separately from each 21...a5 history with both ordinary DAG checkers. The resulting streams and signatures are in `$t/test/a5`. The four unresolved choices are in `$t/test/first/open`, and the missing continuations in `$t/test/first/rejected`.

## Rediscover the king strategy

The [pilot](../strike/ten-g3/pilot/) used the [primary seed](seed), called `kplan` in the run, and `PILOT_RESET_DEPTH=14`. Setting `PILOT_RESUME_MOVES` to `filled/unfinished` restored [405,211 states](restored.txt). The successful completion made [6,710,471 calls](completion.tsv) and used [43.76 seconds and 839,616 KiB peak RSS](second.time). This measures the final completion pass alone.

To retry with local tables and a Rust toolchain, put the files named in [the hash list](tables.sha256) in one directory. A separate replay of discovery using just these 66 files reproduced the strategy byte for byte. No tables are distributed.

```sh
p=$week/recovery/strike/ten-g3/pilot
bash "$p/build.sh" "$t/pilot"
export WDL=/path/to/tables
list=$(realpath "$d/tables.sha256")
(cd "$WDL" && sha256sum -c "$list")
bash "$d/resume.sh" "$t/pilot" "$t/completion"
```

[GPU round one](gpu1.tsv) included 175 probes across both 10.e4 strategies. Only eleven were direct tests after 21.dxe6. [Round two](gpu2.tsv) ranked 115 White replies by decreasing Black proof number divided by disproof number among [uncertified rows](order.tsv). [Round three](gpu3.tsv) tested the 54 Black responses. The optional `bash "$d/retry.sh" "$t/bin" "$OWNER" "$t/discover"` repeats the relevant probes against a running scout service.

The [four small promotion trees](sign) used a three-piece exit. The initial king proposal used four pieces, profile 14 and scale 6. The earlier safety regression used a [different set of 36 files](policy.sha256). That subset separately reproduced the policy byte for byte.

```sh
bash "$p/build-policy.sh" "$t/policy-tools"
export WDL=/path/to/safety-tables
POLICY_BIN="$t/policy-tools"
"$POLICY_BIN/propose" "$(cat "$d/king")" "$d/seed" 6100000 8 /dev/null >"$t/policy"
cmp "$d/khold.safe" "$t/policy"
```
