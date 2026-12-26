# White strategies below 11...Kd8 12.Kd1

After 1.c4 b5 2.cxb5 e6 3.Nc3 d5 4.Nxd5 Qxd5 5.Qc2 Qxd2 6.Kxd2 Ne7 7.Qxc7 Nbd7 8.Qxa7 Rxa7 9.b4 Rxa2 10.Rxa2 Ba6 11.bxa6 Kd8 12.Kd1, White has a verified winning strategy **after 12...Nc5 13.bxc5 Kd7**, conditional on strict tablebase wins. Other defenses after 13.bxc5 are still under investigation. No result for 12.Kd1 or 1.c4 follows yet.

The [first strategy](results.csv) covers 380,077 states with a longest line of 156 plies to a terminal position or table lookup. The next two paths reach the same position in different move orders. We replay both histories. The final path covers a separate continuation of 12...g5. See [all four paths](paths) in UCI coordinates from just after 11...Kd8.

## Replay

Run from this directory with C++23, Rust 2024, Cargo, xz and SHA-256 tools.

```bash
bash cross-check.sh
ANTICHESS_TABLES=/absolute/path/to/tables bash verify.sh
```

The first command compares legal moves with Shakmaty without table files. The second replays the opening and strategies, checks the [manifest](SHA256SUMS) and independently probes 9,701 distinct fresh-clock exits. Every exit must be a strict White win. The four replays include repeated positions across paths, so their summed state counts overstate unique coverage.

If ANTICHESS_TABLES is unset, verify.sh uses curl to fetch 585 files totaling 39,161,920,400 bytes from the [Lichess antichess collection](https://tablebase.lichess.ovh/tables/antichess/) into temporary storage. The repository contains compressed strategy streams and expected probe outputs. Table files are excluded.
