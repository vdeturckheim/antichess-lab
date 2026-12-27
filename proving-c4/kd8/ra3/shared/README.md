# A shared rook decision after the two bishop defenses

Follow the [16.Ra3 approach](../). Black can send the bishop to a1 or c3. White must take it with the rook. For 17 of Black's 18 next moves, White can bring the rook back to a3 or across to c1 from either starting square. The two routes give identical pieces, side, en passant rights and quiet clock. On 17...Kd6 White must capture the king instead, as checked in the [earlier study](../).

There are **34 shared decisions** after White's 18th move. The two ways to reach 14...Bg7 and the two bishop moves give four histories for each. The verifier regenerates these intersections from the initial board. It passes each history to the array checker separately.

## The square changes the result

| Black move | White move | Black's only legal capture | Forced winner |
|---|---|---|---|
| 17...Ra8 | 18.Rc1 | 18...Rxa6 | White |
| 17...Rc8 | 18.Ra3 | 18...Rxc5 | White |
| 17...Rc8 | 18.Rc1 | 18...Rxc5 | Black |
| 17...Rd8 | 18.Ra3 | 18...Rxd1 | White |
| 17...Rd8 | 18.Rc1 | 18...Rxd1 | Black |

On c1 the rook must recapture after ...Rxc5 or ...Rxd1. On a3 White has a winning alternative, respectively 19.Rc3 and 19.h4. The Black rook can capture a king on d1 because the king is nonroyal. A loss on c1 only refutes that rook choice.

The [counts](counts.csv) cover 446 legal reply edges. The [certificate archive](proofs.tsv.gz) proves 138 White wins and two Black wins after those replies. The remaining 306 are unknown in this sample. The count includes transpositions. Only the five rows above settle a shared decision, and neither bishop defense is settled. The wins overlap previously covered Black moves. We make no historical priority claim.

## Reproduce

```bash
set -eo pipefail
d=proving-c4/kd8/ra3/shared
mkdir -p build
g++ -std=c++20 -O3 -I. "$d/verify.cpp" -o build/verify-shared
gzip -dc "$d/proofs.tsv.gz" | build/verify-shared | diff - "$d/counts.csv"
```

Each record contains Black's UCI move, the White rook destination, Black's UCI reply, a tab and the JSON proof. Replay visits 62,240 nodes counting all four histories. Duplicate keys, illegal moves and repeated boards are rejected. No archive index, GPU or tablebase is required.

## Search notes

Intersecting active queues first found 26 of the 34 positions. Enumerating the full legal sets recovered eight more. For the 26, expanding two plies produced 9,168 path records with 6,595 distinct full FENs including roots. Replay from the shared index supplied 1,133 strategies. After propagation, a four-way CUDA sweep of 3,742 active positions at 2.2M slots each returned 293 additional strategies at mixed depths. They did not close additional shared roots in that subset. A deeper material256 run on 232 distinct remaining reply positions at 30M slots each produced no additional certificates. We separately tested the extra eight positions and their replies. The public archive includes only proofs audited at the reply level. See [worker measurements](../../../../bench/cluster/critical/) for the cache experiment.
