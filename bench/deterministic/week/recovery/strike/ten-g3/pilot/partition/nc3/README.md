# A second split proves 16.Nc3 loses

Black wins after the following antichess line. **16...bxc3** is the first move of the proof.

```text
1.c4 Nc6 2.b4 Nxb4 3.Qa4 Nxa2 4.Qxa7 Rxa7 5.Rxa2 Rxa2
6.Bb2 Rxb2 7.e3 Rxd2 8.Kxd2 c5 9.Kc3 Qc7 10.Kb4 Qxh2
11.Rxh2 cxb4 12.Rxh7 Rxh7 13.c5 b6 14.cxb6 Ba6 15.Bxa6 Rh5
16.Nc3
```

The [replayed strategy](result.tsv) has **351,942 states**, 191,347 Black choices and up to 116 further plies. Capturing the White king at move eleven is legal. Other choices at move sixteen remain separate questions. This result does not settle 9.Kc3.

## How the expensive branch closed

The [five-piece proposal](knight.zst) contains 6,540 paths. The first attempt at completion stopped at guide line 156. We [split the proposal](../) with a limit of 450 lines and assigned 113 jobs to four GB10s. One job resisted every profile. The slowest first-round worker took 138.06 s. The other workers finished in 17.63, 25.60 and 123.36 s.

* [Job 1](ksearch/rank0/cost) reached the completion stage only on its fourth try, then failed there. At a limit of 38 lines the same 437 paths produced [68 jobs](sub1). All succeeded with the first profile. The slowest worker took 4.06 s. The assembled subtree has 12,848 states.
* [Job 42](ksearch/rank3/cost) was still open when we started the second round. Splitting it into [11 jobs](sub42) gave a 9,780-state strategy with a slowest worker time of 8.89 s. The original job eventually succeeded on its fourth profile too. We verify both. Only the split result enters the parent here.

These figures include worker checks. Work overlapped across rounds. They exclude earlier exploration, compilation, transfers and [final replay](replay.time). The two expensive jobs were selected after seeing initial failures. They motivate splitting stragglers earlier in future runs.

Run the [offline commands](../#reproduce-on-linux) or use `bash "$d/nc3/replay.sh" "$t/tools" "$t/nc3-test"`. This reconstructs all three partitions, verifies each contributor, checks the two intermediate [parents](children.tsv) and reproduces [the final move stream](win.zst) byte for byte. For fresh search use the same worker script with side `black` and inputs `kjobs`, `sub1` and `sub42`. Each trial directory contains the per-rank records and compressed move streams in index order.
