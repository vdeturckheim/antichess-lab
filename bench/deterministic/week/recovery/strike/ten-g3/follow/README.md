# A White win against 17...Rf8

The [10.g3 study](../README.md) left two Black replies after 17.Nh3. This certificate rules out **17...Rf8** as a winning defense. Together with the fourteen earlier White wins, this leaves **17...Ne7** as the only unverified Black reply to 17.Nh3. The parent position and 1.c4 remain open.

The [manifest](manifest) gives the full UCI history. Starting from 10.g3, the continuation to the certificate is

```text
10...Qxd2 11.Kxd2 Kc6 12.Ra2 Kb6 13.Bh3 Kb5
14.cxb5 e5 15.Bxc8 Rxc8 16.b6 axb6 17.Nh3 Rf8
```

White wins with **18.Ng1 Rxf2 19.e4**. The proof covers both 19...Rxh2 and 19...Rxd2, including all ten Black replies to 20.Rxd2. Capturing the king is legal here. White wins by shedding all pieces or having no legal move on White's turn.

## How two move orders meet

A difficult branch was

```text
19...Rxd2 20.Rxd2 c5 21.Nh3 b5 22.a4 bxa4 23.Ng5 c4
24.Nxh7 Rxh7 25.Ba3 Rxh2 26.Rxh2 Ne7 27.Bxe7 g5 28.Bxg5
```

The last two advanced black pawns can move in either order. White uses a rook move to reach the same board in both cases.

| First advance | Continuation |
|---|---|
| 28...c3 | 29.g4 cxd2 30.Bxd2 a3 31.Re2 a2 32.Rf2 |
| 28...a3 | 29.Be3 c3 30.g4 cxd2 31.Bxd2 a2 32.Rf2 |

After 28...a3 29.Be3 the other advance 29...a2 is covered by 30.Rxa2 c3 31.Bd4 exd4. After either 32.Rf2, the strategy covers all five promotions, including the king. The shared square f2 avoids building separate endgame proofs for the two orders. The verifier checks the actual histories and draw clocks.

## Evidence

The [certificate](1.zst) stores 802,317 White choices. The [two checkers](../../../pawn/nh4/build.sh) agree on 1,266,022 distinct positions, a longest continuation of 168 plies and 40,464,573,420,147,799,254 nodes if expanded as a tree. That last figure counts repeated subtrees and exceeds an unsigned 64-bit integer. It does not measure search effort.

The [recorded trials](search.tsv) cover three rounds of CPU proof-number search with shared positions and a pool of previously checked White subproofs. The initial 111-million-slot trial after 17...Rf8 emitted sixteen trees and four gaps. Subsequent rounds split the gaps. Tablebase-guided search then proposed routes into smaller endings, and explicit legal strategies replaced every table lookup. The [public giveaway tables](https://tablebase.lichess.ovh/tables/antichess/) supplied hints during discovery. No table data are included here. Search times are per process under load and exclude endgame synthesis, merging, exploratory trials and verification. Replay reproduces the result independently of the discovery cache.

## Replay

From the repository root, build the White DAG tools and run both verifiers. The final step checks the nine [example lines](lines.uci) against the winning moves in the certificate.

```sh
week=bench/deterministic/week
tmp=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$tmp/bin"
bash "$week/recovery/pawn/nh4/build.sh" "$tmp/bin" "$tmp/white"
bash "$week/recovery/strike/ten-g3/follow/replay.sh" "$tmp/white"
```
