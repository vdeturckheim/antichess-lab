# Eight candidates after 23.e5

From [20.Nxc1](../), play 20...Bd7 21.Ne2 Rc8 22.Ng3 Rf8 23.e5. The Black rook can be offered to the knight or a pawn, but three apparently forcing sacrifices allow White to hold.

```text
5r2/3b4/np2p3/4P3/8/6N1/6PP/8 b - - 0 23
```

| Black reply | What White can force |
|---|---|
| Be8, Bc6, Bb5, Rg8, Rh8, Re8, Rd8, Rc8, Rb8, Ra8, Rf5, Rf4, Rf2 | Win with [offline strategies](replay.csv) |
| Rf1, Rf3, Rf6 | At least a draw assuming the public endgame tables |
| Nb8, Nc7, Nc5, Nb4, b5, Bc8, Ba4, Rf7 | Black can force at least a draw under the tables |

**The position after 23.e5 is open.** The eight candidates are the remaining possibilities for a Black win under the table assumptions. Each of the eight has a [Black strategy](black/table.list) that rules out a White win. Even one such strategy suffices to rule out a forced White win after 23.e5. Whether Black can force a win or White can hold remains open.

## Verification

Run these commands from the repository root.

```sh
bash proving-c4/rc1/e5/verify.sh
bash proving-c4/rc1/e5/tables.sh
BLACK=1 bash proving-c4/rc1/e5/tables.sh
```

The first command uses Bash and C++23. It replays the 13 winning strategies against an independent array-based move generator. The [replay rows](replay.csv) give winner, move, unfolded nodes, states, choices, maximum plies and quiet bound.

The second command needs Cargo, Rust 1.95, gzip, curl and GNU utilities. It checks 50 files against the [SHA-256 manifest](SHA256SUMS). Set TABLES to a local cache or allow about 3.4 GiB of downloads from the Lichess [two to five piece](https://tablebase.lichess.ovh/tables/antichess/2-3-4-5-giveaway/) and [six piece](https://tablebase.lichess.ovh/tables/antichess/6-giveaway/) archives.

The [table-assisted strategies](table.list) start immediately after the listed Black moves. They begin with 24.Nxf1, 24.gxf3 and 24.exf6 respectively. The [Rust checker](../h5/check.rs) reconstructs every Black response and rejects repeats, missing choices and probes with a nonzero halfmove clock. It accepts only White wins and draws. The [output](table.csv) lists the path from 20.Nxc1, White-winning paths, drawing paths and distinct table positions. The strategies together use 9,012 distinct table positions. The checker shares Shakmaty and the Syzygy probe with the search, so the table values remain an external assumption.

## Search

[Initial CPU results](white.csv) give Black move, independently verified White status, expansions, stored arcs, generated moves, hits and search seconds. We ran up to 15 concurrent DFPN searches on a GB10 with 25.1 million arc slots each, order 27, discount 3, scale 6, slack 2, reset layer 24 and a 21-bit mixed transposition table. Times exclude replay and are sensitive to concurrent work.

The first table-assisted traversal of the Rf3 line overflowed the stack during export. A deeper call could solve a position and a returning ancestor could replace its move with one that led back to it. The [search](../h5/search.rs) now preserves the first successful choice. The stored strategies passed replay with explicit repeat detection. The earlier [24.h5 study](../h5/) still regenerates its ten original strategies byte for byte.

## The opposite bound

The third command checks Black's eight strategies from the same position using the [90-file manifest](black/SHA256SUMS). It needs about 6.5 GiB of table files, some shared with the White check. The [results](black/table.csv) count Black wins and draws on the exported paths and give the number of distinct six-piece boards per strategy. Across all eight there are 1,776 distinct table positions. The checker regenerates **all White replies** after each selected Black move. Every table entry is reached with a reset clock.

The smallest example by number of paths is 23...Ba4. Its 111 paths reach 64 Black wins and 47 draws in the tables. A draw on a path is enough for this bound. It leaves open whether a different choice could win. The optional final argument `--black` selects this direction in the Rust search. We increased the search cap from 2 million to 15 million states for 23...Nb8, which succeeded after visiting 2,312,279 states.
