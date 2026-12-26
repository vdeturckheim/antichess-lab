# Swiss split after 5.Qc2 Qxd2

The earlier [opening search](../openhunt/) left one White reply under
`1.c4 b5 2.cxb5 e6 3.Nc3 d5 4.Nxd5 Qxd5` with no Black proof.
Here we investigate **5.Qc2 Qxd2**, in particular 6.Kxd2.

**White wins after 6.Kxd2 Nc6 7.Qxc6**, with 468,587 expanded nodes
in an independently replayed certificate covering all 24 Black replies.
The two hardest moves were 7...Ke7, met by 8.Qxc7, and 7...Ne7,
met by 8.Qxe8. The last gap under 7...Ke7 closed after
8...a6 9.bxa6 Rxa6 10.Qxe7. All three Black captures there lose,
including 10...Nxe7, where the proof has 315,256 nodes.

Combined with the previous search, this gives a White strategy against
**27 of 28 Black responses after 6.Kxd2**. The remaining move is 6...Ne7.
After 7.Qxc7, Black has 23 legal replies and only 7...Nd7 remains uncovered.
See [the exact outstanding line](results/frontier.txt), marked with a question
mark alongside the available certificates from both waves. The position after
6.Kxd2 and the value of 5.Qc2 are unresolved by this study.

Separately, we tried 6.Bxd2 g5 with 7...Nf6 after either 7.Qxc7 or 7.Bxg5.
After 8.Bxg5 and 8.Qxc7 respectively, the resulting positions agree.
Both move orders have Black proofs against the other eighth moves.
The shared position resisted deeper attempts with 8...Nc6, 8...Bd7 and 8...Kd7.
A White proof after 6.Kxd2 would refute the entire 5...Qxd2 strategy
regardless of progress against 6.Bxd2.

## Replay

Run these from repository root with a Linux C++23 toolchain and Bash.

```sh
bench/openhunt/replay.sh bench/openhunt/results0 bench/qxd2/results
bench/qxd2/frontier.sh |diff bench/qxd2/results/frontier.txt -
```

The archive includes nc6.json (the composed proof after 7.Qxc6).
All 528 certificates passed independent replay, including 347 White and 181
Black strategies. These include overlapping subproblems and the composed proof.
The 854 CPU trials explored 783 unique UCI prefixes and expanded
17,613,251,304 search nodes in 7,880.29 summed worker seconds. Peak single
search RSS was 9,735,680 KiB. The 327 unknown trials include retries and
indicate no draw conclusion. Raw records are in results/trials.csv.gz.
The manifest records the winner, expanded proof size and UCI path after the
member name. See the [opening search notes](../openhunt/) for status codes
and measurement conventions.

## Repeat search and assembly

Use a clean build/hunt directory. See the opening search notes for platform
requirements. The original DGX Spark run overlapped independent tactical waves
on disjoint cores. For a sequential schedule with four workers per wave use

```sh
bench/openhunt/build.sh
CORES='0 1 2 3' bench/qxd2/run.sh
bench/qxd2/pack.sh
bench/qxd2/frontier.sh build/hunt/qxd2 >build/hunt/qxd2/frontier.txt
```

The assembly script builds the two difficult child proofs before incorporating
all 24 children. It reverses the AND/OR roles of the JSON writer for a White
strategy. The unchanged independent verifier checks the composed proof.
