# From signed ranks to portable win and loss certificates

From the repository root, replay the [stored proofs](../proofs/) without
a GPU or rank files. This needs Bash, gzip and a C++20 compiler.

```sh
bash bench/seven/certs/replay.sh
```

The script joins each filename to a single row marked `unknown` in the
[public probe snapshot](../public.tsv). For example, `NK` means six
White knights against one Black king and `8-NN` means seven White knights
against one Black knight. A successful replay proves the outcome from
the given FEN with fresh repetition history. It does not prove optimal
distance or establish priority of discovery.

## Generate from raw tables

Place the raw little-endian `.i16` files for a pair in one directory.
Include every material layer from one White man through the desired
count. For example, `NNNNNNvN` needs `NvN.i16`, `NNvN.i16` and so on
through `NNNNNNvN.i16`. The exporter maps each file read-only. Use a
64-bit machine. Adjust `tables` below to point at the decompressed files.

```sh
d=build/certs7
mkdir -p "$d"
c++ -std=c++20 -O3 bench/seven/certs/export.cpp -o "$d/export"
c++ -std=c++20 -O3 bench/seven/certs/check.cpp -o "$d/check"
c++ -std=c++20 -O3 tests/replay.cpp -o "$d/replay"
tables=build/seven/data/NN
fen='6n1/8/8/8/8/8/8/NNNNNN2 w - - 0 1'
"$d/export" "$tables" "$fen" > "$d/NN.json"
"$d/replay" "$fen" "$d/NN.json"
"$d/export" "$tables" "$fen" dag > "$d/NN.dag"
"$d/check" "$fen" "$d/NN.dag"
```

[export.cpp](export.cpp) supports one to seven identical White non-pawns
against one Black non-pawn, either side to move. It rejects draw roots.
A winner picks a move to a loss of precisely one lower absolute rank.
A loser includes every legal move to wins of strictly smaller rank.

* The default is the expanded [JSON tree](../../../tests/replay.cpp).
  Dynamic programming with a size cutoff selects the smallest expanded
  tree among strategies constrained to play a locally fastest win at
  **every** winning node. It assumes the input ranks are correct. A
  numeric third argument changes the output limit of 5,000,000 nodes.
* `dag` skips the tree-size search. It prefers a previously visited
  successor, then the fewest immediate defenses among fastest wins.
  This local heuristic can choose a larger expanded tree.
* `mindag` encodes the tree-size search result in the DAG format.
  Minimizing expanded nodes and minimizing distinct states are separate
  objectives.

## How the DAG stream works

The first line is `win` or `loss` relative to the player on move.
Traverse positions depth first. Stop at a terminal. On the first visit
to a nonterminal position where the eventual winner moves, read exactly
one four-character UCI move on its own line. For the opponent, enumerate
all legal defenses ordered by numeric origin, then destination, with
a1 = 0, b1 = 1 and h8 = 63. A repeat visit reuses the completed proof
and consumes no input. Position identity includes both occupancy sets
and turn. Piece kinds are fixed by the FEN because there are no pawns
and each side has a single piece type.

[check.cpp](check.cpp) regenerates defenses with the bitboard engine,
independently of the exporter's square-array generator and rank index.
An edge to a position still under verification would form a cycle and
is rejected. For each completed position the checker computes the
longest quiet prefix over all branches. It checks every segment against
the repository's conservative rejection threshold of 99 quiet plies
and adds the FEN clock to the initial segment. Reusing a verified position
is safe across different incoming clocks because each caller must also
check its own quiet prefix. The output fields are result, expanded
nodes, distinct nonterminal positions, stored move lines and maximum
plies. A missing move, illegal choice, wrong winner or trailing record
fails verification.

A three-node example can be checked entirely offline. White offers the
knight with 1.Nd3 and Black is obliged to take it.

```sh
printf 'win\nc1d3\n' > build/certs7/tiny.dag
build/certs7/check '8/8/8/8/8/8/1n6/2N5 w - - 0 1' build/certs7/tiny.dag
# win,3,2,1,2
```
