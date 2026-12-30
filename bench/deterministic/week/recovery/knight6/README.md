# Two knight defenses after 4...Nb4

**1.c4 Nc6 2.Qc2 f5 3.Qxf5 b5 4.Qxb5 Nb4 5.Qxd7 remains open in this
archive.** [The baseline](../FINISH.md) has Black wins for 17 of 19
replies to 5...Kxd7. Here are smaller verified targets inside the two
remaining knight defenses, plus a comparison to an alternate Black plan.

**Update.** [17.Kd1 Rf3](../strike/kd1/) now covers a ninth White move after 16...Kxe7. [The combined replay](../strike/remaining.sh) leaves 17.d3 and 17.f3 in the 8.c5 line. The table below records the earlier snapshot so its counts can be reproduced.

## Earlier coverage after 5...Kxd7

After **6.Nc3 Nxa2**, 7.Rxa2 is a verified Black win with a 21,217-node
tree. It is the first record in `evidence.zst`. The other capture,
[7.Nxa2](../king6/), still needs a certificate.

After **6.Na3 Nxa2 7.Rxa2 e6**, Black wins against **18 of 20** moves.
This includes 8.b4 Bxb4. The reconstructed proof for 8.b4 has 92,820
tree nodes. The two remaining moves lead to distinct tactical problems.

| White to move after | Black wins verified / legal White moves | Missing here |
|---|---:|---|
| 8.Ra1 Bxa3 9.bxa3 Qg5 | 16/18 | 10.e4, 10.g3 |
| 8.c5 Bxc5 | 19/20 | 9.b3 |
| 9.b3 Bxa3 10.Rxa3 Qh4 11.Rxa7 Rxa7 | 14/15 | 12.Ba3 |
| 12.Ba3 Qxh2 13.Rxh2 Rxa3 14.Rxh7 Rxb3 15.Rxg7 Ne7 16.Rxe7 Kxe7 | 8/11 | 17.d3, 17.Kd1, 17.f3 |

The last three rows form one line. For 17.f3 the missing history
extends through 17...Rxf3 18.gxf3. The 8.Ra1 strategy has 51 other
missing histories. In the 10.e4 line two paths through the knight moves
`e2d4` and `e2f4` can reach the same board after ...Kd8, Nxe6 and
...Bxe6. Replay retains the full opening history for each certificate.

## Why switch from 5...Nxa2?

In a frozen lookup after 5...Nxa2 6.Rxa2, the three captures on d7
lead to 7.Rxa7. Following 7...Rxa7, the snapshot has verified Black
wins for 7 of 18 replies after 6...Bxd7, 3 of 18 after 6...Qxd7 and
5 of 18 after 6...Kxd7. The other 7...Qxd2 in the queen line lets
White win with 8.Bxd2 (80 nodes from the position after 7...Qxd2).
That only rules out this specific choice. Missing archive entries give
no outcome.

## Replay on Linux from the repository root

Use the [week tools](../../build.sh), Bash, GNU coreutils and zstd.
Choose fresh output directories. The first replay reads only this archive.

```bash
week=bench/deterministic/week
p=$week/recovery
tmp=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$tmp/w"
bash "$p/knight6/replay.sh" "$tmp/w" "$tmp/result"
cat "$tmp/result/e6.open"
bash "$p/finish.sh" "$tmp/w" "$tmp/base"
```

The two independent CPU checkers replay all 108 records in
`snapshot.zst`, 1,369 records in `evidence.zst` and six recomposed
ancestors. Each compressed file contains one history and a JSON proof
per line, separated by a tab. The sign files give history, outcome for
the side to move (+1 win, −1 loss), and replayed tree size. The script
compares signed results and counts legal children at each checkpoint.
It then joins the 6.Na3 line with the move hints in `choices` and
requires the same 54 missing histories in `gaps.tsv`. These are
search targets. The script fails if the join emits a complete proof.

## Reproduce selected searches

`trials.tsv` records 347 CPU search calls, totaling 7,914,079,488
reported expansions including repeated work on the same lines.
The counts include failed searches. Only selected verified strategies
are archived. To rerun data rows 5, 10 and 63, compare the recorded
counters and verify any returned trees, continue in the same shell.

```bash
bash "$p/pawn/nh4/build.sh" "$tmp/w" "$tmp/white"
bash "$p/knight6/retry.sh" "$tmp/white" "$tmp/w" "$tmp/retry" 5 10 63
```

The trial number is one-based after the header. Timing is machine
dependent. No draw, novelty or hardware speedup follows from this run.
