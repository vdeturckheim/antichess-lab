# When the queen takes on c7 or h7

After **1.c4 b5 2.cxb5 d6 3.g4 Bxg4 4.Qc2 Bxe2** we tested Black counterplay to two queen moves. We also tried to finish White's remaining replies after [5.Kxe2](../).

```text
8   r n . q k b n r
7   p . p . p p p p
6   . . . p . . . .
5   . P . . . . . .
4   . . . . . . . .
3   . . . . . . . .
2   P P Q P b P . P
1   R N B . K B N R
    a b c d e f g h    White to move
```

After **5.Qxc7 Bxb5**, Black wins against **6.Qxd6**, **6.Qxd8** and **6.Qxe7**. Both move generators independently checked the three complete strategies. They have 116, 53 and 110 expanded nodes respectively. Three White options remain here, **6.Qxa7**, **6.Qxb8** and **6.Bxb5**. After **5.Qxh7 Rxh7**, all three recaptures on e2 remain unclassified by this test. These results refute individual moves only.

## Why we changed tactics

We used four Linux GB10 machines. Each rank got its own set of roots, with no cross-rank database or imported opening evaluations. We split the possible refutations after the queen moves to depth eight at 33.3 million slots (profile 16, scale 4). For White after 5.Kxe2 we split to depth ten at 48.3 million slots (profile 14, scale 6). The 16 runs expanded **534,314,417 nodes** in 122.78 summed process wall seconds.

For the White jobs a CUDA pass then tried the exposed boundaries at 160k, 960k and 4.4M. Across 19 batch rounds the scouts reported 184 verified hits in 38,232,786 expansions. Hits can share positions. No new opening outcomes are credited for this intermediate work.

The unresolved roots received three further rounds with position reuse, increasing the slots to 7.3M, 14.6M and 21.9M per search. Across **698 repair steps** and 1,620.93 summed process wall seconds, **none of the 13 pending roots closed**. There were 21,594 recorded gaps across the last 13 reports, including positions under alternative strategies. Adding expansion budget proved expensive here. We started pursuing different White continuations against 5...Nbd7 and 5...a6. This checkpoint only describes the original split and repair experiment.

The four rank folders retain the replayable successes and raw counters.

* `split.tsv` lists history, expansions, slots, saved strategies, open leaves, internal seconds, process seconds, peak KiB and exit.
* `repairs.tsv` lists history, wave, target color, steps, root sign, proof size, gaps, graph size, database hits, insertions, process seconds, peak KiB and exit. A zero root sign means unresolved.
* `cuda.tsv` prefixes the [GPU round records](../../../../../../gpu/) with the parent history. Only the three complete Black proofs are distributed here.

## Replay on Linux

Use the [week build](../../../../../../build.sh). The audit reconstructs all nine sixth moves and the seven holes after 5.Kxe2, checks the distribution over workers, validates the recorded failures and replays the three successes.

```bash
week=bench/deterministic/week
q=$week/calibration-comparison/deep/extension/remaining/queen/continuations
t=$(mktemp -d)
bash "$week/build.sh" "$t/tools"
bash "$q/replay.sh" "$t/tools" "$t/audit"
```

For new measurements, run the following on each rank from 0 through 3 using a resident GPU service and its client directory. The script assembles the original commands. Timing limits, cache state and the resident service can affect the number of repair steps. If a new run closes a pending root, retain its win file separately. The replay script checks the published checkpoint.

```bash
rank=2
bash "$q/search.sh" "$t/tools" "$OWNER" "$rank" "$t/run-$rank"
```
