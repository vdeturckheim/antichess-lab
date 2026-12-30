# Both h-pawn moves lose after 21.Bxd2

White wins against **21...h6** and **21...h5** in the [17.g4 line](../). The [earlier trees](../counters.tsv) cover thirteen other Black replies, and [21...Nh8](../nh8/) accounts for one more. This leaves **21...Ne7 and 21...Nf4** outside those sixteen White wins. The parent at 21.Bxd2 remains open in this experiment.

## Why one strategy works twice

In antichess the next three captures are compulsory in both lines.

| Black starts with | White's first capture | Forced continuation |
|---|---|---|
| 21...h6 | 22.gxh6 | 22...gxh6 23.Bxh6 |
| 21...h5 | 22.gxh6 en passant | 22...gxh6 23.Bxh6 |

After White's first capture the positions agree, including the halfmove clock. The difference matters on the very first move. A generator that omits en passant would miss the only legal reply to 21...h5.

One difficult continuation is **23...Nf4 24.Bxf4 exf4 25.Kc5 Rf8**. Early searches preferred 26.Nf3 and ran into a line with a Black king promotion. Switching to **26.Kd6** let White give up the king and then a pawn by **26...cxd6 27.c5 dxc5**. Now 28.Nf3 enters the winning plan. The king has no royal status.

## Certificate

The [strategy](strategy.zst) contains 3,229,589 White decisions over 5,094,186 distinct states. Its longest continuation is 202 plies. Counting every occurrence of a transposition gives 2,400,863,493,348,636,336,879,868 tree visits. That large number counts the same continuations repeatedly.

The [six prefixes](manifest) combine the two h-pawn moves with three ways of reaching 19.g5 Ng6 20.e4 Rd2 21.Bxd2. Each replay starts from 1.c4, including the different histories before the positions coincide. The array and bitboard checkers must agree on [every result](sign.tsv). The archive contains explicit moves and requires no tablebase to replay.

From a Linux checkout with the [week tools](../../../../../../build.sh), Bash and Zstandard, run

```sh
week=bench/deterministic/week
d=$week/recovery/strike/ten-g3/e5/ka5/next
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$week/recovery/pawn/nh4/build.sh" "$t/bin" "$t/white"
bash "$d/replay.sh" "$t/white"
```

## Search and regeneration

The [32 CPU searches](trials.tsv) expanded 594,104,192 nodes in seven rounds. They reused candidate continuations from an earlier search. The count includes repeated work across positions and excludes the earlier exploration and subsequent endgame completion. Each round ran native depth-first proof-number search with up to two CPU workers. Only independently replayed streams establish outcomes.

The search retained useful subtrees from incomplete trials, merged common positions and selected a strategy favoring exits with fewer pieces. The [selected plan](plan.zst) prescribes 4,242 White moves. Its remaining 671 positions consist of 74 three-piece and 597 four-piece endings. The last search in the log starts after 27...dxc5 and reached its provisional result after 17,088,674 expansions.

The first completion attempt exhausted its 68 million guide steps. Adding local distance-to-zeroing tables for two to four pieces let the [pilot](../../../pilot/) complete the same plan in 17,524,497 guide steps. Distance estimates only suggest moves. The generated continuation must still survive independent replay, including cycle and draw checks. See [measurements](measurements.tsv) for elapsed times and peak resident memory. The generator increments its step counter before checking the budget, so the failed row reports one step beyond the cap. A fresh run using only the listed files regenerated the complete stream byte for byte.

To reproduce the conversion from the selected plan into the archived stream, supply local antichess [WDL and DTZ files](https://tablebase.lichess.ovh/tables/antichess/) matching [the file list](tables.sha256). This is the inventory used for the reproduction test. It may include unused tables. The tables themselves stay outside the repository.

```sh
export WDL=/path/to/local/tables
PILOT_CACHE=1 bash "$week/recovery/strike/ten-g3/pilot/build.sh" "$t/pilot"
bash "$d/regenerate.sh" "$t/pilot"
```
