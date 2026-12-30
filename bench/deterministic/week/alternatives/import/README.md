# Which opening proofs survive a different history?

**Twenty-three White wins transfer into two early 1.c4 branches.** The
fixed-budget cold search reproduced 20 of them. Both parents remain open in
this experiment. We make no claim that a position was previously unknown.

| History | White wins from imports | Cold wins on those same targets | Uncovered by imports |
|---|---:|---:|---:|
| 1.c4 g6 2.g4 | 12/21 | 10/12 | 9 |
| 1.c4 Nh6 2.g3 | 11/20 | 10/11 | 9 |

The denominators come from generating every legal Black reply. The three
additional wins are **2...b6 and 2...f5** in the first row and **2...f5**
in the second. Their strategies have 193,605, 105,765 and 186,378 expanded
nodes, respectively. The [18 outstanding replies](open) are obligations for
these particular White choices. One Black win among those replies would
defeat that choice.

## What transferred

The [manifest](archive.files) selects 23 already published trees from
[frontier/results](../../../../frontier/results) under 1.g4 g6 2.c4 and
1.g3 Nh6 2.c4. The other three donors are positive controls from
[1.e3](../control) and [1.h3](../../calibration-comparison/deep/extension/responses).
They reproduce Black wins after 1.c4 Nc6 2.e3, 1.c4 g5 2.e3 and 1.c4 Nh6 2.h3,
all covered by earlier 1.c4 runs.

The first pass enumerates 1.c4 histories at plies 2–5, skipping 1...b5 and
1...Nc6 2.b4. It checks 526,973 nodes across the 26 donors and identifies
99 destination histories, including overlapping ancestors and descendants.
Several moves can commute. White may play c4 second in the donor and first
in the destination. Sometimes Black can exchange its two moves as well.
Eleven destinations have a different halfmove clock.

The [ledger](ledger.tsv) is sorted by destination. Its tab-separated fields
are destination, donor root, exact donor subtree history, destination
halfmove clock, donor clock, side-to-move sign and expanded nodes. Signs
are +1 for a win and −1 for a loss. The 99 rows total 1,860,932 expanded
nodes with duplication.

## Spending an extra tempo

For the second pass we index only the 18 uncovered replies and their next
three plies. Four more [subtrees](tempo.tsv) survive this longer history.
For example, the strategy after 1.g3 Nh6 2.c4 f5 3.e4 works after
**1.c4 Nh6 2.g3 f6 3.e3 f5 4.e4**. Each player split a double push into
single moves. The en passant field can change. Both checkers independently
accept the actual destination. Composing the White move 4.e4 gives a
186,378-node proof after 3...f5. Black has 20 other legal replies to 3.e3.

A second cold search covered all 81 legal Black replies across the four
White third moves. The imported 3...f5 result improves the last row by one.
The other three transfers duplicate a cold win.

| After 1.c4 | Cold wins | With imports | Legal replies |
|---|---:|---:|---:|
| g6 2.g4 a6 3.b3 | 10 | 10 | 20 |
| Nh6 2.g3 a6 3.b3 | 9 | 9 | 19 |
| Nh6 2.g3 c6 3.b3 | 9 | 9 | 21 |
| Nh6 2.g3 f6 3.e3 | 7 | 8 | 21 |

## Reproduce on Linux

From the repository root, use C++23, GNU tar, Bash, gzip and zstd.
The first two commands after the build replay every import, recompose four
parents, and replay the 35 archived cold witnesses and mixed set. The last
two rerun the searches from scratch.

```bash
week=bench/deterministic/week
p=$week/alternatives/import
tmp=$(mktemp -d)
CERT_NODES=2000000 bash "$week/shortcut/build.sh" "$tmp/tools"
bash "$p/replay.sh" "$tmp/tools" "$tmp/import"
bash "$p/tempo.sh" "$tmp/tools" "$tmp/import" "$tmp/siblings"
bash "$p/cold.sh" "$tmp/tools" "$tmp/import" "$tmp/cold"
RESEARCH=1 bash "$p/tempo.sh" "$tmp/tools" "$tmp/import" "$tmp/fresh"
```

[Cold](cold.csv) uses 5,250,000 slots, profile 14, scale 0 for each of
the 23 importable Black second replies. [Tempo](tempo.csv) uses 5,320,000
slots, profile 13, scale 4 on the 81 Black third replies. Both target White
in a fresh CPU process, split height 8. CSV columns are exact key,
expansions, slots used, retained trees, pending tasks and solver seconds.
Timings on one shared GB10 are diagnostic. We measure extra coverage at a
fixed search budget. This selection favors imports and excludes the cost
of discovering the donors. It cannot establish a general speedup.
Only a dual-checked proof rooted at the requested key counts.

## Use the importer on another cut

```bash
"$tmp/import/scan" "$tmp/import/open" 3 <"$tmp/import/sources" >hits.tsv
cut -f1,6 hits.tsv >proofs.tsv
"$tmp/tools/check" <proofs.tsv >checked.tsv
"$tmp/tools/bits" <proofs.tsv |cmp - checked.tsv
```

The C++ scanner takes key and JSON strategy rows, tab separated. By default
it uses the shallow cut above. For a custom cut pass one exact 1.c4 history
per line and an additional depth from 0 to 4. Non-c4 donors are required. Only donor nodes through ply
11 are considered. The shortest accepted JSON per destination is kept.
The output fields match the first five ledger fields followed by JSON.

Piece placement and turn identify candidates only. The scanner replays
the full donor and then the same strategy under the **destination history**.
It rebuilds mandatory captures, en passant, clocks and repetition state.
The replay script also requires agreement between the mailbox and bitboard
checkers on each donor, distinct source subtree, transferred tree and
composed parent. A malformed final donor must leave no partial output.
A missing donor or move, exhausted search or failed replay leaves the history open.
