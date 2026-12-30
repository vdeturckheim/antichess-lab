# Running the remaining knight and queen lines

**[17.Kd1 is a verified Black win](kd1/) by 17...Rf3.** This raises the count after 16...Kxe7 to 9/11. A [second extractor](../prefix/) also verified the difficult 24.Kc2 subproof. The proposed line through 8.c5 still needs **[17.d3](d3/)** and **17.f3 Rxf3 18.gxf3**. Under 17.f3, White [beats ...Kf6](alternate/) and [can hold against ...Kd6](f3/d4/) in both move orders. One [four-piece ending](f3/) has exactly one drawing promotion, to a king. These results apply only to their own lines. The following replay joins the new certificate to the earlier 8.c5 work and checks both remaining histories.

```sh
p=bench/deterministic/week/recovery
bash "$p/strike/remaining.sh" build/cluster-bin build/remaining-c5
```

## Initial assignments

The four workers use separate books and search disjoint lists of proposals. This round supplements the [twelve assignments after 6.Nc3](../king6/). The new jobs concern three different second moves after 1.c4 Nc6. None is a verified second-move result.

| Rank | Jobs | Starting histories |
|---|---:|---|
| 0 | 3 | [6.Na3](../knight6/) through 8.c5, then 17.d3, 17.Kd1 or 17.f3 Rxf3 18.gxf3 |
| 1 | 5 | [2.Qb3](../forcing/qb3/deeper/) with 8...g5 |
| 2 | 8 | [2.Qa4](../queenside/) in the QBN order |
| 3 | 2 | [6.Na3](../knight6/) through 8.Ra1 Bxa3 9.bxa3 Qg5, then 10.e4 or 10.g3 |

## The two rooks

The original search after 16...Kxe7 17.Kd1 considered two ways to offer the rooks on h3.

- 17...Rbh3 18.gxh3 Rxh3
- 17...Rhh3 18.gxh3 Rxh3

Both have the same full FEN and White has exactly two captures. **19.Bxh3 loses**. Black plays **19...e5 20.Bxc8 Kd7 21.Bxd7 c6 22.Bxc6 e4 23.Bxe4** and wins by having no pieces left. The nine-node proof replays independently in both orders. The alternative 19.Nxh3 was missing from that strategy. The successful proof offers the first rook on f3 instead. This example uses the antichess rule allowing a king to be captured.

## Reproduce

Build the [Linux tools](../../) and configure the [resident worker](../) as before. The first command checks both rook orders on one worker. Run the last two commands once per rank with separate directories, existing leaf settings and the campaign deadline. Resume with the last command using the same checkpoint.

```sh
p=bench/deterministic/week/recovery
w=$PWD/build/cluster-bin
bash "$p/strike/two-rooks.sh" "$w" build/rook-orders
out=$PWD/build/strike
bash "$p/strike/prepare.sh" "$w" "$out" "$rank"
MIN_RAM_KB=45500000 SLICE_SECONDS=40 \
    bash "$p/campaign.sh" "$w" "$owner" "$out" "$rank" "$end"
```

Rank 0 rechecks the [initial search](rooks.zst) and [rook follow-up](extra.zst), totaling 12,621 histories. Rank 3 rechecks 1,266 entries under its assigned prefixes. Ranks 1 and 2 start with the exact missing keys. Each result still requires replay and propagation through its own parents.

The [GPU batches](batches/) follow the [cluster format](../king6/#measurements). On 10,245 targets descending from the three rank 0 positions, CUDA verified 6,296 at two million slots. A second pass under a CPU-selected strategy verified 5,413 of 13,682 targets at 1.38 million slots. The 210-position rook follow-up verified 76 at 19.6 million slots. None of the three starting positions closed in those runs. The CPU logs use the same two-row format as the cluster notes.

| Shared DFPN run | Target side | Slots | Profile | Scale | Extraction depth |
|---|---|---:|---:|---:|---:|
| [hit3](hit3.log) | Black | 112,000,000 | 16 | 0 | 7 |
| [rook7](rook7.log) | Black | 22,900,000 | 13 | 10 | 7 |
| [h2black](h2black.log) | Black | 58,000,000 | 13 | 10 | 6 |
| [h2white](h2white.log) | White | 58,000,000 | 14 | 6 | 6 |
