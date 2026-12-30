# Two ways to reach 3.Qxb5

**Neither 2.Qb3 nor 2.Qa4 is settled.** A single successful continuation from the board after **3.Qxb5** could now settle both. Black plays 2...b5 in either case. All other legal White third moves have Black winning certificates.

| Opening | Other White choices after 2...b5 | Black winning proof, unfolded nodes |
| --- | --- | --- |
| 1.c4 Nc6 2.Qb3 | 3.cxb5 | 6,385 |
| 1.c4 Nc6 2.Qa4 | 3.cxb5 and 3.Qxa7 | 3,293 and 159 from the [earlier study](../../alternatives/qa4/) |

Both queens reach b5 on White's third move. The replay compares the full FENs and checks all subsequent strategies in each original history.

```text
r1bqkbnr/p1pppppp/2n5/1Q6/2P5/8/PP1PPPPP/RNB1KBNR b - - 0 3
```

Try **3...Nb4**. White must take on b4 or d7. Black wins against **4.Qxb4** in 521 nodes. Here are two independent plans against **4.Qxd7**. They complement the [4...Bxd7 study](../queenside/). Completing either one through both replays would suffice.

## 4...Nxa2

In antichess Black can leave the queen on d7. White has six captures. Black wins after **5.Qxe8, 5.Qxd8, 5.Qxc8, 5.Qxe7** and **5.Qxc7 Qxc7 6.Rxa2**. In the last line 6.Rxa2 is forced. The [remaining move](knight.open) is **5.Rxa2**.

After 5.Rxa2, Black has to take the queen with the bishop, queen or king. Each continuation forces 6.Rxa7. The bishop and king lines force 6...Rxa7 with 18 possible White seventh moves. In the queen line Black can also try 6...Qxd2, when White has five captures. This single gap is a large search target.

## 4...Qxd7

The [next experiment](../qb3-b5/) resolved four of these six openings at move five. Only 5.Na3 and 5.Nc3 are still outstanding in this plan.

The [open list](queen.open) has six of the 19 White fifth moves. They are **5.Nc3, 5.Na3, 5.g4, 5.f4, 5.d4** and **5.a4**. The other 13 are checked Black wins. The list stops before Black chooses a reply to each. Results for one Black fourth move do not cover White choices in a different plan without a fresh replay.

## Replay or repeat the search

On Linux, from the repository root, with GNU coreutils, gzip, zstd and the [week build dependencies](../../), run

```bash
week=bench/deterministic/week
d=$week/recovery/next16
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$d/replay.sh" "$t/bin" "$t/replay"
bash "$d/rediscover.sh" "$t/bin" "$t/rebuilt"
```

The first script verifies both sets of compact trees with the mailbox and bitboard checkers, takes the two extra Qa4 proofs from the earlier archive and regenerates the gaps from the legal move lists. It checks that each outstanding history has the reason `missing`. The output files `{a4,b3}.{queen,knight}` contain reusable TSV certificates with full UCI histories. Each has a corresponding `.sign` and `.open` file.

The optional second command reruns the five contributing CPU searches, compares the resulting trees byte for byte, then replays them. The [queen archive](pin13.zst) has 15 certificates including both common siblings. The [knight archive](knight.zst) has seven including the same two. The frozen [search logs](timings.csv) record key, expansions, slots used, exported trees, reported gaps and elapsed seconds. The slot limits, profiles, scales and extraction depths appear in [rediscover.sh](rediscover.sh). Raw search gap counts include unexplored parent choices and deeper alternatives. Only the independently checked certificates and reconstructed frontiers support the coverage statements. Timings exclude discarded searches and verification.
