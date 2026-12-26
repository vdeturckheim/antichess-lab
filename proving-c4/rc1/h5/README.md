# Can Black beat 24.h5?

After [20.Nxc1](../), follow 20...Bd7 21.Ne2 Rc8 22.Ng1 Ba4 23.h4 Rf8 24.h5. Black has 27 legal moves.

```text
5r2/8/np2p3/7P/b3P3/8/6P1/6N1 b - - 0 24
```

**Twelve Black moves remain candidates for a forced win.** This count relies on the public giveaway tables. Without table assumptions, nine replies are excluded by explicit White wins.

| Evidence for White | Black replies |
|---|---|
| Complete winning strategy | Bb5, Bc6, Be8, Bc2, Bd1, Nc5, Rg8, Rh8, Rf4 |
| At least a draw, conditional on tables | Bd7, Nc7, Nb4, Rf5, Rf2, Rf1 |
| Unresolved | Bb3, Nb8, b5, e5, Re8, Rd8, Rc8, Rb8, Ra8, Rf7, Rf6, Rf3 |

A useful example is 24...Rf5 25.exf5 exf5 26.g4 fxg4. The resulting six-piece board is a table draw. This suffices to exclude a forced Black win by that move. It doesn't establish the exact value after 24...Rf5.

**24...Bb3** is a concrete target. Five of seven White replies lose by full replay. The search still needs answers to 25.Nf3 and 25.h6.

**24...Rf3** gives White exactly two captures. 25.Nxf3 loses to 25...e5 in a nine-node strategy. After 25.gxf3, White wins outright against Bb5, Be8 and Bd1. The tables give wins against Bc2 and Nc5 and at least a draw against Bc6 and e5. That leaves Bd7, Bb3, Nb8, Nc7, Nb4 and b5.

## Replay

From the repository root, use C++23 and Bash for the first command. The optional second command needs Rust 1.95, curl and sha256sum. It downloads about 2.6 GiB from the [Lichess giveaway tables](https://tablebase.lichess.ovh/tables/antichess/) and checks [SHA-256 digests](SHA256SUMS). Set TABLES to a local cache to reuse files.

```sh
bash proving-c4/rc1/h5/verify.sh
SEARCH=1 bash proving-c4/rc1/h5/tables.sh
```

The [55 offline results](replay.csv) give winner, moves from 23.h4, unfolded nodes, distinct states, choices, maximum plies and quiet bound. They include 12 White wins immediately after Black's 23rd move, nine after Black's 24th, three after 25.gxf3 and 31 Black wins after White's 25th. These positions overlap in the game tree. The C++ verifier reconstructs legal moves and rejects cycles, missing choices and excess quiet runs.

[Initial search logs](initial.csv) follow the original Black move order. Each row prefixes the solver CSV with the UCI move. We used a GB10 CPU, 15 concurrent White DFPN workers, 161 million arc slots per job, 21 mixed index bits, 20 closed bits, order 27, discount 3, scale 6, slack 2 and reset layer 24. DAG-only mode skips JSON, so its raw status can say rejected for a valid strategy. We accept wins only after separate replay. The later targeted searches used different settings. No speed comparison follows from these counts.

The [Rust search](search.rs) uses iterative deepening with a transposition cache. It treats a missing table as an unsuccessful search. The [separate replay](check.rs) reads White choices in depth-first order, regenerates every Black reply in sorted UCI order and rejects repeats. Both Rust programs use Shakmaty and the same Syzygy reader, so this checks the strategy coverage, not the underlying table values. Probes require a fresh clock. Only full wins and draws for White are accepted.

The [table results](table.csv) list the continuation from 24.h5, White-winning paths, drawing paths and distinct table positions. The ten strategies touch 2,096 different table positions in total. Restricting discovery to the pinned files changes two strategies compared with the broader exploratory cache while preserving the ten bounds. SEARCH=1 regenerates all ten streams from [these positions](research.tsv) and compares them byte for byte.

## A matching Black strategy

After **24...Rf1**, White can hold with 25.g3. The [Black strategy](black/table.csv) also guarantees at least a draw, reaching 25 distinct table positions. Thus 24...Rf1 draws under the table values. The remaining twelve candidates may still contain a Black win. Run both commands from this directory to check the opposing bounds.

```sh
bash tables.sh
BRANCH=h5 bash ../e5/tables.sh
```
