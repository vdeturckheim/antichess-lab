# Two White continuations after 19.Rxb1

For the remaining 17...Rxb1 18.Bxe7 Kxe7 19.Rxb1 line in the [parent study](../), White wins after **19...Ke6 20.e4**. A second checked strategy wins after **19...Kf8 20.Rd1 a6**. The latter conclusion applies only to this reply to Rd1. Both strategies are replayed on the 14.Ke3 and 14.Ke1 histories.

| White win starting at | Distinct states | Decisions | Maximum plies |
|---|---:|---:|---:|
| 19...Ke6 | 7,285,615 | 4,489,566 | 196 |
| 19...Kf8 20.Rd1 a6 | 5,096,714 | 3,156,231 | 182 |

Both searches used four-piece exits, six-piece pruning, profile 13 and scale 4. The Ke6 pilot started after 20.e4 with 146 million slots and expanded 82,748,588 positions. The other pilot ran in the order 19...a6 20.Rd1 Kf8 with 175 million slots and expanded 51,744,735 positions. One deferred decision at depth 18 was settled on resuming at 99. The resulting stream was verified again in the 19...Kf8 move order. See [timings](times.tsv). Further searches targeting 20...Kg7 and 20...Kg8 hit their limits at 148 and 138 million slots respectively, leaving these branches open.

With the tools in the [parent instructions](../), run

```bash
bash "$d/extra/replay.sh" "$t/white" "$t/extra"
bash "$d/assemble.sh" "$t/white" "$t/checked" "$t/with-extra" \
    "$t/extra/manifest" "$t/extra/streams"
```

Only the first command checks these four signatures. The second attempts to propagate them along with the parent strategies. A nonzero gap count means the assembled strategy is incomplete.
