# Testing Black strategies after 2.d4

**2.d4 remains open.** The [combined replay](joint/) connects 2.d4 to both the [new knight capture](bxa6/) and the [4.Bxg5 search](d4share/next/). Expanding the latter into a partial strategy and checking a new win under both orders left 73 distinct full positions. [Three alternative continuations](joint/switch/) reduce this to 32. The [5...Nxe2 investigation](nxe2/) covers the separate 2.Qc2 line.

## Earlier bishop capture

The original Black strategy has seven unsolved boards among thirteen histories. A shorter or stronger strategy may exist. The number of missing boards gives no estimate of the fraction of computation remaining.

After **1.c4 Nc6 2.d4 Nxd4 3.Qxd4 g5**, White has four legal captures. The [paired trial](../) supplies Black wins against **4.Qxd7** by 4...Bxd7 and **4.Qxh8** by 4...Nh6. Both strategies reach terminals and pass the two checkers. One open board is **4.Bxg5**. The other six are inside the following choice of strategy.

```text
4.Qxa7 Rxa7 5.Bxg5 Rxa2
```

White can take the rook or the e7 pawn. Consider these two lines.

```text
6.Bxe7 Bxe7 7.Rxa2 b5 8.cxb5
6.Rxa2 b5 7.Bxe7 Bxe7 8.cxb5
```

Both reach the same board. The plan continues **8...Bxa3**. After 9.Rxa3 or 9.bxa3, Black tries **9...Ba6**. In each case **10.bxa6** remains open. The other choices have Black certificates.

There is also **6.Rxa2 b5 7.cxb5 Ba6**, where two more orders reach the same piece placement.

```text
8.Bxe7 Nxe7 9.bxa6 Qa8
8.bxa6 Qa8 9.Bxe7 Nxe7
```

Four replies are still missing here. They are **10.Nf3, 10.Na3, 10.g3 and 10.f3**. The halfmove clock differs for the two knight moves across histories. Every strategy must pass replay from its own prefix.

The [twelve unresolved histories](gaps) within 4.Qxa7 form six pairs. [Preparation](prepare.sh) reconstructs the partial strategy from 42 [sibling proofs](siblings) plus the two earlier fourth-move results. The entire research index has 3,407 checked rows, including deeper partial results and a different investigation under 2.Qc2. The rows do not have to form a single strategy.

## Another route through 2.Qc2

```text
1.c4 Nc6 2.Qc2 f5 3.Qxf5 b5 4.Qxb5 Nd4 5.Qxd7 Nxe2
```

White must play 5.Qxd7. Black could instead capture the queen with the bishop, queen or king. We tested all four choices. The [GPU and CPU batch](../data/0/) reached Black wins after 20 of 65 White sixth moves across them. Only the **5...Nxe2** path starts with eight White captures. Black has checked wins after 6.Qxc8 and 6.Qxe7. The other six are 6.Kxe2, 6.Bxe2, 6.Nxe2, 6.Qxc7, 6.Qxd8 and 6.Qxe8. A Black win from this position could join the [four other fourth-move proofs](../../../alternatives/share/).

## Replay and resume

On Linux with [the week binaries](../../../), Bash and zstd, use the following commands.

```bash
p=bench/deterministic/week/recovery/nd4/advance
w=$PWD/build/cluster-bin
t=$(mktemp -d)
bash "$p/finish.sh" "$w" "$t/tally"
bash "$p/prepare.sh" "$w" "$t/lane" "$rank"
```

The first command returns OPEN on the included material. It accepts additional single-row gzip certificates by absolute path for nodes of the 2.d4 strategy. It looks up identical positions and retries each exact history. It only writes `root.tsv.gz` when the complete 2.d4 verdict passes both checks. Use a new directory each time.

Ranks 0 and 3 cover 7.cxb5 and the shared position after 8.cxb5 respectively. Rank 2 searches 4.Bxg5. Rank 1 searches the 5...Nxe2 alternative in 2.Qc2. To run them with each worker's GPU service and a Unix deadline, use

```bash
MAX_CYCLES=480 MIN_FREE_KB=192000000 MIN_RAM_KB=46000000 SLICE_SECONDS=44 \
  bash "$p/../../campaign.sh" "$w" "$owner" "$t/lane" "$rank" "$end"
```

The CPU logs [d4.csv](d4.csv) and [nd4.csv](nd4.csv) contain the history, expansions, occupied slots, extracted subtrees, missing continuations and search seconds. The 122M and 86M searches used profile 16, scale 4 and extraction depths 8 and 6. Subsequent 82M and 69M tests used profiles 14 and 13, scales 6 and 10 and depths 8 and 4. All sought Black wins. Two CUDA runs on the 2.d4 continuations covered [13 of 22](first.tsv) and [287 of 967](second.tsv) histories. These include counterproofs. The checked archives retain one witness per history. No failed budget, provisional score or unchecked table exit contributes a sign.
