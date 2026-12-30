# Ten White choices after 1.c4 b5 2.cxb5 d6

The reply 1...b5 is still open. Replaying the [earlier shelf](../../final/)
verifies Black wins on 12 of 22 legal third moves in this variation.
This snapshot freezes the other ten. It includes 115 independently checked
White wins after Black replies and 479 Black wins one ply further down.
The two sets cover 1,975,743 and 5,751,983 expanded proof nodes.

| White | Legal Black replies | White wins | Open Black replies | Open 4th moves | One gap | Of which forced |
|---|---:|---:|---:|---:|---:|---:|
| 3.a3 | 27 | 13 | 14 | 120 | 4 | 3 |
| 3.a4 | 27 | 22 | 5 | 28 | 3 | 2 |
| 3.Na3 | 27 | 11 | 16 | 148 | 4 | 4 |
| 3.b3 | 27 | 12 | 15 | 117 | 4 | 4 |
| 3.b4 | 27 | 18 | 9 | 94 | 1 | 1 |
| 3.b6 | 2 | 0 | 2 | 29 | 0 | 0 |
| 3.Qa4 | 27 | 11 | 16 | 19 | 13 | 11 |
| 3.Qc2 | 27 | 13 | 14 | 25 | 4 | 2 |
| 3.f4 | 27 | 15 | 12 | 83 | 4 | 4 |
| 3.g4 | 1 | 0 | 1 | 13 | 0 | 0 |
| **Total** | **219** | **115** | **104** | **676** | **37** | **31** |

Black needs one winning response to eliminate a White choice. White needs
all replies covered to prove a win on that choice. The 104 open responses
have 1,155 legal White continuations in total. A single unproved fourth
move is common because captures are mandatory. Only six responses have
reached one gap by proving other legal moves lose.

| Third moves | White continuation still needed by Black |
|---|---|
| 3.a3 Bh3 | 4.gxh3 |
| 3.a4 Bh3 | 4.Nxh3 |
| 3.Qa4 Nc6 | 4.bxc6 |
| 3.Qa4 Bg4 | 4.Qxa7 |
| 3.Qc2 Nc6 | 4.Qxc6 |
| 3.Qc2 Bb7 | 4.Qxh7 |

There are 660 distinct placement, turn, castling and en passant tuples
among 676 open histories. For example, after 3.Na3 the line 3...a5
4.bxa6 en passant meets 3...a6 4.bxa6. Reuse can propose a strategy
but each history still needs its own replay with draw checks.

## A scheduling test

The measured repair log on one worker has 3,415 rows. Of those,
1,493 concerned 3.Na3, 1,061 concerned 3.a4, 829 concerned 3.b6
and 32 concerned 3.g4. This measures attempts on that stream alone.
The progress samples in `timeline` cover 12 h 28 min 7 s. Observed White
wins went from 112 to 115, then stayed at 115 over the last 6 h 53 min 58 s.
There was no new Black win at that cut. Neither a probability of success
nor a finish date follows from the size of the cut.

3.Qa4 is an attractive additional target by the count above. But the
obvious 3...Nc6 4.bxc6 Ba6 5.Qxa6 Qb8 6.Qxa7 Qxa7 produced
143 unresolved descendants under a 7.6M-slot Black search. The raw
`qa4.csv` fields are history, expansions, slots used, subproofs retained,
unresolved descendants and seconds. Repeat with
`"$t/bin/jobs/split" "$(cut -d, -f1 "$week/armsprint/census/qa4.csv")" black 7600000 16 5 8 "$t/open"`.
Another route uses [a deeper cut after 3.a4 Nc6](../nh6/).

## Replay

From the repository root on Linux with C++23, SQLite, zstd and the
dependencies of the week tools, run

```sh
week=bench/deterministic/week
t=$(mktemp -d)
bash "$week/build.sh" "$t/bin"
bash "$week/armsprint/census/replay.sh" "$t/bin" "$t/decoded"
```

The decoder builds a tree from each full UCI history. For a winner with
multiple legal moves the archive stores a two-digit hexadecimal rank
in sorted UCI order. For a forced move or the opponent's exhaustive
choices it stores no move. Both the array and bitboard verifiers must
agree on every proof. Rebuilding the book from scratch then regenerates
the snapshot and transposition candidates. The time file records elapsed
seconds, user seconds and peak RSS in KiB for replay with prebuilt week
tools. The two earlier search logs are observations. Replay recomputes the
attempt counts and verifies the proofs independently of those logs.

- `roots.tsv` gives history, outcome for side to move, number of replies,
  White wins, Black wins and unresolved replies. Zero denotes unknown.
- `status.tsv` gives history, outcome for side to move and expanded nodes.
- `gates.zst` gives remaining fourth moves for that reply, legal count,
  third and fourth move histories and the resulting FEN.
- `single` and `pairs` list the single remaining fourth moves and repeated
  board keys as full histories.
- `timeline` gives Unix seconds, White wins, Black wins, open replies and
  open third moves. `history.zst` retains the raw repair rows. `effort.tsv`
  gives White move, total attempts, White-directed, Black-directed and
  attempts at ply six.
