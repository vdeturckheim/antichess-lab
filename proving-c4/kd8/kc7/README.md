# White win after 12.Kd1 Kc7

This antichess certificate is conditional on 16,740 distinct strict White wins in the public Lichess WDL tables. It covers one Black reply to 12.Kd1.

The line from the initial position is 1.c4 b5 2.cxb5 e6 3.Nc3 d5 4.Nxd5 Qxd5 5.Qc2 Qxd2 6.Kxd2 Ne7 7.Qxc7 Nbd7 8.Qxa7 Rxa7 9.b4 Rxa2 10.Rxa2 Ba6 11.bxa6 Kd8 12.Kd1 Kc7. White plays 13.Bg5.

The strategy contains 905,383 states and 419,260 White choices. Fully expanding transpositions gives 40,525,568,848 nodes to the certificate boundary. The longest path to that boundary is 142 plies. The longest quiet run inside the strategy is 48 plies. Neither measure includes play after the table cut.

## Replay

From this directory run

```sh
bash cross-check.sh
ANTICHESS_TABLES=/absolute/path/to/tables bash verify.sh
```

Use C++23, Cargo with Rust 2024 edition support, xz and SHA-256 tools. The first command compares the replayed legal move sets with Shakmaty without tables. The second verifies the strategy, checks table file digests, and probes every frontier position at a fresh clock using shakmaty-syzygy. It requires all 671 files listed in SHA256SUMS (37,598,430,640 bytes). Running verify.sh without ANTICHESS_TABLES downloads those files to a temporary directory from the [Lichess tables](https://tablebase.lichess.ovh/tables/antichess/).

The replay reconstructs the opening from the initial position, tracks earlier quiet positions, rejects repeated states on a path and enforces the 100-ply quiet limit. Captures are mandatory, kings are ordinary pieces, and having no pieces or no legal moves is a win for the side to move.
