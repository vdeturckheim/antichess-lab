# Repetitions before the search root

Two branches of the [5.Nf3 experiment](../) produced three new Black wins. **5.Nf3 remains unresolved**. The [three winning streams](wins) include two moves in target 8 and a [pair of transposed histories](a3) in target 9. Target numbers refer to the earlier [list of 16](../targets).

Both targets start with the same line.

```text
1.c4 b5 2.cxb5 d6 3.Qc2 Bb7 4.Qxh7 Rxh7 5.Nf3 Rxh2 6.Rxh2 Bxf3
7.gxf3 Nc6 8.bxc6 e6 9.Rh6 Nxh6 10.Na3 Qc8 11.Nb5 Qa6 12.Nxc7 Qxc6
13.Nxa8 Qxf3 14.exf3 Kd8 15.Nc7 Kxc7

Target 8 after 18.Bg2      Target 9 after 22.a3
8 . . k . . b . .          8 . . . . . . . .
7 p . . . . p p .          7 . . k . b . p .
6 . . . p p . . n          6 P . . p . . . n
5 . . . . . . . .          5 . . . . p . . .
4 . . . . . . . .          4 . . . . . . . .
3 . . . . . P . .          3 P . . . P P . .
2 P P . P . P B .          2 . . . P . . . .
1 R . B . K . . .          1 R . B . . B . .
  a b c d e f g h            a b c d e f g h
```

## Target 8 and the rejected return

After **16.Bg2 Kb7 17.Bf1 Kc8 18.Bg2**, the original search chose 18...Kb7. This returns to the position after 16...Kb7 with the same side to move. The solver's repetition test covered positions below the starting node. It missed this earlier board. The existing checker caught the repetition when extracting a proof, leaving no verified branches in the control run.

The [isolated change](prior.inc) retains the earlier quiet positions from this full history. If a descendant matches one, the search marks the continuation ineligible. It assigns no game outcome to a repetition. Replaying with the same 21.1 million slots, profile 13, scale 5 and six-ply split selected **18...a6** instead.

| Search | Expanded | Seconds | Checked Black trees | Pending paths |
|---|---:|---:|---:|---:|
| Original | 20,758,633 | 2.41 | 0 | 68 |
| Including earlier boards | 20,851,245 | 2.69 | 150 | 16 |

The two strategies differ, so the [pending counts](comparison.tsv) cannot be interpreted as a reduction in the total proof size. Both checkers accepted the 150 trees with 10,899 nodes. Reassembling them establishes Black wins against **7 of 14** replies to 18...a6. The remaining [16 paths](a6.pending) occur below the other seven replies.

The [build](build.sh) adds a search filter to a private copy of the generated profile and splitter. The filter compares side to move, both color bitboards, every piece-type bitboard and the raw en passant square. The clock is excluded, and an uncapturable double step's marker is still distinct from no marker. The older in-search test and full-history verifiers retain their own conventions. In particular the array checker's conservative prefix rule compares piece placement and turn regardless of the marker. A candidate may therefore still be rejected at replay. Earlier boards are skipped once a capture or pawn move makes returning impossible. The [test](test.cpp) covers the return, changing turn, a pawn reset, a live en passant right and an uncapturable marker.

The other discoveries in target 8 are [18.Ke2](u8-1.zst) and [18.Bh3](u8-3.zst), both Black wins after 16.Bg2 Kb7 17.Bf1 Kc8. Together with [24 sibling trees](u8.zst), both checks now accept **15 of 17** responses to 17...Kc8. The open choices are 18.Bc4 and 18.Bg2. One move earlier **11 of 14** replies to 16...Kb7 have checked Black wins. That leaves 17.a3, 17.f4 and 17.Bf1.

## Target 9 in two move orders

After 16.b4 f5 these two continuations reach the same board.

```text
17.b5  f4 18.Ke2 a6 19.bxa6 e5 20.Ke3 fxe3 21.fxe3 Be7 22.a3
17.Ke2 f4 18.b5  a6 19.bxa6 e5 20.Ke3 fxe3 21.fxe3 Be7 22.a3
```

Black captures the non-royal White king on move 20. The game continues. **22...e4 wins** against each history. White must play 23.fxe4, reaching the [third new proof](pd23-9.zst). Each replay from 22.a3 covers 1,569,066 states and 969,849 Black moves with a maximum remaining depth of 166 plies. The two move orders reuse the same stream, so their state counts should not be added. This closes one of the twelve [previous gaps](../f5.gaps) from target 9. The two move-17 branches still have unresolved replies.

## Replay

Run from the repository root on Linux with the [same dependencies](../) as before. The last command also runs the previous checks in the new output directory. It neither modifies the installed search tools nor needs tablebases.

```bash
w=bench/deterministic/week
d=$w/routes/merge
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/tools"
bash "$d/build.sh" "$t/bin"
bash "$d/nf3/next/replay.sh" "$t/tools" "$t/bin" "$t/out"
```

The [wrapper](replay.sh) checks both search variants, then replays stored and joined certificates with independent array and bitboard rules. It records verified move-17, 18 and 19 branches in `accepted17`, `accepted18` and `accepted19`. The two complete 22.a3 histories are in `pair.sign`. The eleven outstanding histories are in `remaining`.

The [pilot trials](pilot.tsv) used native Black search with four-piece provisional exits and six-piece WDL pruning. Only the `rmore` probes used the new history filter in the pilot. The three winning streams were found with the ordinary pilot, then completed with reset depth 14 and checked twice. See [completion costs](finish.tsv) for the guide budgets, elapsed seconds and peak KiB. A probe without a proposed path is inconclusive. The [replay](replay.log) took [62.99 s](replay.time) with the week and merge tools prebuilt. The timing row lists elapsed and user seconds, peak KiB and exit status.
