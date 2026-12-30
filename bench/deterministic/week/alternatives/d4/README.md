# A partial White strategy after 1.c4 Nc6 2.d4

**2.d4 remains unresolved in this experiment.** Mandatory captures force 2...Nxd4 3.Qxd4. Of Black’s 19 legal replies, 14 have independently replayed White wins here. This count does not estimate how much work remains.

| Black’s third move | What we verified |
|---|---|
| a5, a6, b6, c5, c6, d6, e5, e6, f5, f6, h5, h6, Rb8, Nf6 | White wins against each |
| d5 | One candidate strategy reduces to four Black moves on a shared board |
| b5, g5, g6, Nh6 | No verdict |

## Why 3...d5 is a useful test

Play **4.Qxa7 Rxa7 5.cxd5 Qxd5 6.e4 Qxe4 7.g4 Qxg4 8.Bh6 gxh6 9.Nh3**. Twelve White win certificates cover Black deviations up to this point. The three remaining routes converge.

| Continuation | Halfmove clock |
|---|---:|
| 9...Qxh3 10.Bxh3 Rxa2 11.Rxa2 Bxh3 12.Kd2 | 1 |
| 9...Qxh3 10.Bxh3 Bxh3 11.Kd2 Rxa2 12.Rxa2 | 0 |
| 9...Rxa2 10.Rxa2 Qxh3 11.Bxh3 Bxh3 12.Kd2 | 1 |

The second route gives `4kbnr/1pp1pp1p/7p/8/8/7b/RP1K1P1P/1N5R b - - 0 12`. A single set of 16 certificates works on all three [histories](data/joins). Each history has 20 legal Black moves. **12...f5, 12...f6, 12...Bd7 and 12...Bf1** still need witnesses. A win for Black there would refute the particular White choice leading to it. Earlier White decisions may have alternatives.

For follow-up search, the [16 open histories](data/open.keys) consist of the four uncovered third moves and three copies of the four deeper moves. Search once per board when useful, then replay on each exact history before accepting any transposition. A search cutoff gives no outcome.

## Replay

From the repository root on Linux with Bash, GNU utilities and a C++23 compiler, run

```bash
d=bench/deterministic/week/alternatives/d4
bash "$d/replay.sh"
```

The script checks mandatory captures, regenerates the legal moves at every decision in the partial tree and compares all uncovered edges to the declared list. The array and bitboard verifiers independently check the complete signed witnesses with their full opening prefixes. The bundle stores 42 certificates. Expanding the shared suffixes yields **74 histories and 292,604 replay nodes**, counting repeated subproofs. Set `EXPORT_TSV` to a new file to retain the checked certificates. An optional first argument supplies an existing directory with `check`, `bits` and `expand`.

## Reproduce the retained CPU searches

```bash
d=bench/deterministic/week/alternatives/d4
tmp=$(mktemp -d)
bash bench/deterministic/week/shortcut/build.sh "$tmp/jobs"
bash "$d/regenerate.sh" "$tmp/jobs/split"
```

The script runs bounded DFPN on the 14 retained immediate replies, after 4.Qxa7 in the d5 line and on the second converging history. An extra search after 12...Bc8 leaves one gap. A second search fills that gap and the script combines the 50 pieces into an 85,001-node certificate. It compares the selected certificates byte for byte. The largest search uses 112 million slots. The [search log](search.csv) records a sequential replay of the search jobs on a shared GB10 host. It covers reproduction of these proofs only. Exploratory CPU and GPU searches and offline replay are outside those timings. No proof or novelty claim for 1.c4 follows from this result.
