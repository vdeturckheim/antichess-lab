# A rook move leaves White one candidate on move 15

**Later result.** [17...Be6 completes the entire 9.Ne2 strategy](be6/). This report describes the earlier incomplete stage.

This is a candidate Black route after [9.Ne2 Qc7 10.f4](../../../alternatives/bc6/pawn/qc7/). Black wins against 11.Nxf4. The question here is whether Black can also beat **11.exf4**. We investigated

> 1.c4 Nc6 2.b4 Nxb4 3.Qa4 Nxa2 4.Qxa7 Rxa7 5.Rxa2 Rxa2 6.Bb2 Rxb2
> 7.e3 Rxd2 8.Kxd2 c5 9.Ne2 Qc7 10.f4 Qxf4 11.exf4 e5
> 12.fxe5 Bd6 13.exd6 Ne7 14.dxe7 Kxe7

```text
2b4r/1p1pkppp/8/2p5/2P5/8/3KN1PP/1N3B1R w - - 0 15
```

Black has a checked win against **19 of 20** legal White moves. Only **15.Nd4** remains. After the compulsory **15...cxd4**, Black beats **17 of 18** replies, leaving **16.Ke2**. Neither position has a proven result here. These are nested counts in one proposed line after 9.Ne2.

## What changed

The [rank 2 screen](../rank2/rounds.tsv) produced twelve Black strategies at move 15. We gave the eight outstanding choices separate batches. Six closed. The other two needed a closer look.

* **15.Kc2 Rg8** had 17 checked Black wins against 21 replies. The unresolved four were all king moves. Searching each separately found **16...d5** against Kb2, Kc1, Kd1 and Kd2. The four [extra runs](rank1/times.tsv) took 18.79 seconds in total excluding composition. The [combined strategy](rank1/d2c2.sign) has 7,346 states and a maximum length of 32 plies.
* **15.Nd4** was the other unresolved move. Seventeen of the [29 compact trees](rank2/sign) cover its continuations after the forced capture. The remaining twelve are the earlier move-15 results. A win against 16.Ke2 would still have to be composed and checked through the intervening moves.

| White move | Reply | States | Longest line in plies |
|---|---|---:|---:|
| 15.Kc1 | d5 | 5,601 | 32 |
| 15.Kc2 | Rg8 | 7,346 | 32 |
| 15.Kd1 | d5 | 4,862 | 32 |
| 15.Ke1 | d5 | 3,529 | 32 |
| 15.Ke3 | Rg8 | 4,759 | 32 |
| 15.g4 | Rg8 | 3,393 | 30 |
| 15.h3 | g5 | 2,327 | 26 |

## What would close 9.Ne2?

We joined the above results with the [9...Qc7 certificates](../../../alternatives/bc6/pawn/qc7/) and tested a single line after 16.Ke2. Black tries **16...d5**, forcing **17.cxd5**. There is exactly **one missing position** in this proposed strategy from 9.Ne2. This does not bound the search needed below it. A loss there would require another choice earlier in the strategy.

```text
2b4r/1p2kppp/8/3P4/3p4/8/4K1PP/1N3B1R b - - 0 17
```

The first command below checks the incomplete join and emits its missing history. The second takes a proposed Black strategy for that exact history. It accepts a result only if both external verifiers agree on the completed graph from 9.Ne2. A move stream borrowed from an unrelated sibling failed the legal move check.

```bash
n=bench/deterministic/week/gpu/narrow
bash "$n/exchange/connect.sh" "$w" build/open-ne2
# Once a candidate is available
bash "$n/exchange/connect.sh" "$w" build/candidate-ne2 "$candidate_dag"
```

## Replay and discovery

From the checkout root, using the [week executables](../#reproduce-on-linux) in `w`, replay the 29 trees and seven move streams with independent array and bitboard implementations. The script generates legal lists for both positions, checks the forced capture and compares the full histories to the archive.

```bash
n=bench/deterministic/week/gpu/narrow
bash "$n/exchange/replay.sh" "$w" build/exchange-audit
```

For discovery, use the [resident worker](../../) and a compiled copy of choose.cpp. Each rank's `timing.tsv` contains the full input history, elapsed seconds, process peak KiB excluding the GPU service, exit status and whether the initial batch closed the position. Each `rounds.tsv` starts with history and wave, followed by the scout counters. Run each history once with a fresh directory. The second command targets the four king replies in [rank1](rank1/extra.tsv). These costs cover different positions, so they cannot be compared as a speed benchmark.

```bash
key=$(awk 'NR==2{print $1}' "$n/exchange/rank1/timing.tsv")
BUDGETS=310000,1230000,6480000 bash "$n/run.sh" "$w" "$OWNER" build/choose "$key" 5 13 build/kc2
while read -r key rest; do
    BUDGETS=210000,900000,3470000 bash "$n/run.sh" "$w" "$OWNER" build/choose "$key" 5 10 "build/king-${key: -4}"
done <"$n/exchange/rank1/times.tsv"
```
