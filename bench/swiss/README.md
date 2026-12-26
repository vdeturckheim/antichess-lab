# Testing the Swiss opening

**Later result.** [The combined replay](../../proving-c4/qxa2/) proves a White win after 5...Qxa2 under the public giveaway tables. The original checkpoint follows.

After **1.c4 b5 2.cxb5 e6 3.Nc3 d5 4.Nxd5 Qxd5 5.Qc2 Qxa2 6.Rxa2**, White has verified wins against 27 of 28 legal Black replies. **6...Bc5** is outstanding. A single winning Black reply would defeat this White move.

The new certificate [nc6.json](nc6.json) proves a White win after **6...Nc6** via **7.Qxc6**, with 4,259 expanded nodes. From the repository root on Linux with a C++23 compiler, run

```sh
bash bench/swiss/verify.sh
```

This regenerates the prefix and all 28 replies, matches the outstanding position by key and FEN, and independently checks this certificate and 26 [earlier certificates](../qc) with tests/replay.cpp. Expected total is 10,810 nodes across 27 wins.

To repeat the successful native search and compare the resulting tree, run

```sh
TAG=nc6 ROUNDS=8 WORKERS=8 DEPTH=23 SLOTS=12600000 SCALE=7 SLACK=2 bash bench/frontier/adaptive.sh bench/swiss/nc6.tsv
cmp bench/swiss/nc6.json build/frontier/nc6/2-1.json
```

The two-round search also passed a restart test using ROUNDS=1 followed by RESUME=2 ROUNDS=2. Propagation now keeps short opening prefixes and supports either target color. Only independently replayed strategies count here. A search cutoff leaves the result unknown.

## Other branches

The separate [5...Qxd2 6.Kxd2 Nc6](../qxd2) proof also wins with 7.Qxc6. Its remaining sibling obligation is under 6...Ne7 7.Qxc7 Nbd7. Both Nc6 wins are local to their respective positions. Neither settles 5.Qc2 or the value of 1.c4.

The scripts `bash bench/swiss/run.sh c7` and `bash bench/swiss/run.sh h7` collect the larger experiments by machine. Use separate build directories on high-memory Linux hosts. The stages were run individually during exploration. Search logs include repeated positions and attempts for both colors. They are unsuitable for counting unique proofs or comparing CPU with GPU speed.

## Interim measurements

| Archive | Last adaptive stage included | Trials | Wins for the mover | Unknown | Expanded nodes |
|---|---|---:|---:|---:|---:|
| [c7](c7.csv.gz) | fn-1 | 7,435 | 3,546 | 3,889 | 32,869,994,862 |
| [h7](h7.csv.gz) | zh7-9 | 12,127 | 6,151 | 5,976 | 43,129,101,942 |

Each key concatenates UCI moves from the starting board. Rows report individual subsearches before propagation. To collect the same stages from the two corresponding working directories, run `FN_ROUNDS=1 bash bench/swiss/measure.sh c7` and `H7_ROUNDS=9 bash bench/swiss/measure.sh h7`. Search times are per worker and overlap.
