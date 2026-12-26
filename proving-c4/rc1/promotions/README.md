# Why keep king promotions in the benchmark?

In the [23.Nh1 reduction](../), follow 23...Bb5 24.Nf2 Rxf2 25.h4 Rxg2 26.e5 Rg5 27.hxg5. Black is to move here.

```text
8/8/np2p3/1b2P1P1/8/8/8/8 b - - 0 27
```

We tested 27...Bc6, Bd7, Ba4, Bc4, Be2 and Bf1. In each case the line continues 28.g6 b5 29.g7 b4. White's two advances are compulsory. Black's advances were selected for this experiment. All five promotions are legal. The [verifier](verify.cpp) checks the moves from 20.Nxc1 and reconstructs all 30 FENs.

| Black proofs after 30.g8 | Knight | Bishop | Rook | Queen | King |
|---|---:|---:|---:|---:|---:|
| Cold | 5/6 | 6/6 | 6/6 | 6/6 | 0/6 |
| With prior strategies | 6/6 | 6/6 | 6/6 | 6/6 | 0/6 |

The [24 explicit certificates](replay.csv) show why skipping an unusual promotion can give a misleading impression of completion. In these original runs every position still needed the king case. The cold search also missed 27...Be2 30.g8=N (ID 21). In the pooled run a single lookup helped finish this job after three expansions. No budget exhaustion is counted as a draw.

## Protocol

The [measurements](results.csv) use a 126-million-arc limit, discount divisor 3, order 27, quiet layer limit 24, scale 6, slack 2 and a 21-bit mixed live table. Both runs used GB10 CPU cores. The pooled batch (`n10prom`) used 14 workers and the cold batch (`racefull`) used six. Throughput is not comparable across these runs. Search seconds exclude independent replay. The [pool](pool.list) contains 334 strategy streams from earlier branches and uses the modified index. Every stream is replayed before indexing. The sample was selected following public tablebase probes, and this is a small, correlated family.

From the repository root, the following commands verify all supplied strategies and reproduce the paired trial for ID 21.

```sh
bash proving-c4/rc1/promotions/verify.sh
bash proving-c4/rc1/promotions/run.sh n10prom 21
REBUILD=0 bash proving-c4/rc1/promotions/run.sh racefull 21
```

Use IDs 1–30 to select other [starts](starts.tsv). Each key starts with 2, identifying the second six-piece input in the local experiment, followed by the moves from 27.hxg5. The search requires Linux with GNU utilities and C++23. Neither replay nor the search commands require a tablebase.

## What happened in the six failed king searches?

The public [BNPPvKP giveaway table](https://tablebase.lichess.ovh/tables/antichess/6-giveaway/) reports **Black wins on all six boards**. Each probe occurs immediately after promotion, with a zero halfmove clock. The solver failed to generate a strategy even though the external oracle has a decisive result. This makes the positions useful regression tests for the cost of producing a certificate.

Run `bash proving-c4/rc1/conditional/kings.sh` to replay the positions and check those six WDL entries with locked Rust dependencies. The script downloads the file and checks its SHA-256 digest. Use KING_TABLE to point to a local copy. These six probes are separate from the 24 self-contained proofs.

## Follow-up with shared strategies

**All 30 positions now have self-contained Black proofs.** The [six missing king strategies](kings/) came from table-guided exploration followed by backward propagation on the graph of discovered states. After 27...Bc6, for example, the king strategy shrank from 10,449,463 to 3,182,125 states and from 248 to 170 plies. The longest quiet run still reaches 99 plies. The [six results](kings/results.csv) total 19,674,964 states when each file is counted separately. There is overlap across files.

Run `bash proving-c4/rc1/promotions/kings/verify.sh` for both stages. The first stage checks the original 24 successes and six historical unknowns. The second verifies the six compressed replacements. No tablebase is consulted. The original search results above remain unchanged.

This proves Black wins after 27.hxg5. For each of six bishop moves, White has one legal reply on moves 28 and 29 and then all five promotion choices lose. One successful bishop move would suffice.
