# A seven-leaf reduction after 27.hxg4

**Black wins.** From the [20.Nxc1 position](../), follow 20...Bd7 21.Ne2 Rc8 22.Ng3 Rf8 23.Nh1 Bb5 24.Nf2 Rxf2 25.h3 Rxg2 26.e5 Rg4 27.hxg4. Playing e5 before h3 reaches the same position.

```text
8/8/np2p3/1b2P3/6P1/8/8/8 b - - 0 27
```

Black can play 27...Be2 28.g5 b5 29.g6 b4 30.g7 Bh5. White must promote. The [seven paths](lines.tsv) give the complete continuation through the first capture, including three paths after 31.g8=N. The [C++ verifier](verify.cpp) checks every White choice and replays a complete Black strategy at each endpoint. Each capture resets the clock. The endgame tables are unnecessary for verification.

Run `bash proving-c4/rc1/g4/verify.sh` from the repository root with Bash, C++23 and xz. The [replay](replay.csv) gives path ID, unfolded nodes, distinct states, Black choices, maximum plies and longest quiet run, starting at each endpoint.

## Why change algorithms?

A depth-limited search looked for a forced capture into a winning five-piece position. Next we tried Black DFPN on all seven endpoints with a 345-million-arc budget each. [Raw solver rows](raw.csv) follow the order of lines.tsv. Jobs used order 27, scale 6, slack 2, discount 3, reset layer 37 and 21 mixed index bits. The four successful DAG exports skipped JSON and therefore have the raw status rejected. All four passed separate verification.

DFPN ran out of space for all three knight endings. For these we used the [table-guided extraction and reduction code](../promotions/kings/), with dependencies added as needed. The raw traversals visited 1,186,967, 1,193,697 and 1,826,514 states respectively. Reconstructing the legal edges across all three and propagating from Black terminal wins gave the smaller strategies in this directory. To rerun discovery, use rows 4–6 of lines.tsv as the three input FENs, numbered 1–3 in the reducer. Use the [giveaway](https://tablebase.lichess.ovh/tables/antichess/2-3-4-5-giveaway/) and [pawnless](https://tablebase.lichess.ovh/tables/antichess/2-3-4-5-pawnless/) archives as required by probes. The exact choices can vary with table availability.
