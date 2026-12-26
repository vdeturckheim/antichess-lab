# Testing the Swiss opening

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
