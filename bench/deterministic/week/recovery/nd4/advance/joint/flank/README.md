# Resuming the seven new positions on four workers

The [strategy switch](../switch/) introduced seven targets per move order. This trial searches one representative of each while keeping the earlier strategy alive. Two start without a checked continuation. The other five use 146 verified sibling trees distributed as 41, 0, 61 and 44 by rank. Each target starts with one unresolved descendant. Three descendants are White to move. Search from the original Black decision allows choosing a new plan.

Follow the [switch replay](../switch/) through the deeper run. Set `rank` to 0 through 3 on separate workers and point `owner` at a [resident CUDA service](../../../../../gpu/). Set `end` to an absolute Unix deadline in seconds.

```bash
week=bench/deterministic/week
p=$week/recovery/nd4/advance/joint
bash "$p/flank/seed.sh" "$t/bin" "$t/deeper" "$t/lane" "$rank"
ROTATE_EPOCH=switch1 SHARED_BOOK=1 TRACK_FILE="$t/lane/tracks" \
  SLICE_SECONDS=23 STEPS=11 RECOVER=1 MIN_FREE_KB=178000000 MIN_RAM_KB=48500000 \
  bash "$week/alternatives/supervise.sh" "$t/bin" "$owner" "$t/lane" "$rank" "$end"
```

The seed checks all imported proof trees twice and reconstructs each initial gap without search. A new verdict applies to the history on which it was verified. Replay on the second capture order and recheck the complete strategy before crediting that order. A supervisor round may replace a single gap with a deeper set of unclassified positions. The size of this working set does not measure proof completion.
