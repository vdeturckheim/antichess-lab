# Five choices survive the first test after 28...Kg6

On the [28.Rxh3 line](../../../../../../../alternatives/bc6/overlap/ne7/king/h5/), **28...Kg6** is the last of ten Black moves without a verified White win. From the literal 8...b5 history, Black can force a win against 18 of White's 23 choices. The five unclassified moves are [29.e4](../) and four rook sacrifices. Every rook offer compels a single capture. We searched all fifteen White moves after each of the four captures.

| White move | Forced Black capture | White moves refuted next | Unresolved in this test |
|---|---|---:|---:|
| 29.Rh4 | gxh4 | 13 | 2 |
| 29.Rh5 | Kxh5 | 3 | 12 |
| 29.Rh6 | Kxh6 | 4 | 11 |
| 29.Rh7 | Kxh7 | 4 | 11 |

After **29.Rh4 gxh4** only **30.Ne2** and **30.Nh3** still need investigation. The [42 Black wins](sign.tsv) sum to 298 expanded nodes. Those short forced wins say little about the difficulty of the remaining lines. The counts include only complete strategies that pass both verifiers. The [seven-piece safety experiment](../../../../../../../alternatives/bc6/overlap/ne7/king/h5/kg6/locked/) has a separate dependence on six-piece table results.

## Replay and regenerate

Use the [standard Linux setup](../../#reproduce-on-linux). Offline replay checks every legal choice and the exact set of verified histories without consulting tables. Each of the four rank directories contains compressed trees, the full per-position search scores, aggregate round measurements and GNU time results for both move numbers.

```bash
here=$d/e4/offers
bash "$here/replay.sh" "$t/tools" "$t/offers"
```

For fresh discovery, use an existing [CUDA resident service](../../../../../../../gpu/) and set OWNER to its client directory. Repeat for ranks 0 through 3. The script compares freshly searched proof trees with the archive.

```bash
rank=1
bash "$here/search.sh" "$t/tools" "$OWNER" "$rank" "$t/search-offers-$rank"
```
