# Extracting finite Black strategies

## Verification

From this directory run `bash verify.sh` to check the whole set. This needs Bash, xz and a C++23 compiler supporting unsigned 128-bit integers. No search engine, tables or network connection are needed. The rows in positions.tsv are ordered by Black bishop square c6, d7, a4, c4, e2 and f1. Each root has Black to move at clock zero after White promoted to a king.

Each compressed file contains a depth-first UCI stream. A new nonterminal Black state consumes one move. A White state explores every legal reply sorted by UCI. A repeated complete position consumes no moves. The replay identifies positions by the complete square array, side and en passant square, rejects cycles and checks for repetition after en passant expires. It requires mandatory captures, implements en passant and all five promotions, treats kings as ordinary pieces, forbids castling and awards victory to a side with no pieces or no legal move. It rejects 100 consecutive quiet plies, even on a terminal path. The replay recomputes all statistics, including the node count if shared subtrees were expanded separately on every visit.

## Candidate generation

The supplied strategies are the reproducible proof artifacts. To search from scratch, use Cargo with Rust 1.95 or newer and the locked dependencies. Place the files in tables.sha256 together in a directory called tables. Get them from the Lichess antichess archives for [pawnless material](https://tablebase.lichess.ovh/tables/antichess/2-3-4-5-pawnless/), [two through five pieces with pawns](https://tablebase.lichess.ovh/tables/antichess/2-3-4-5-giveaway/) and [six pieces with pawns](https://tablebase.lichess.ovh/tables/antichess/6-giveaway/). Pawnless names end in .stbw or .stbz. For .gtbw and .gtbz count pieces on both sides of v to select the archive. No tables are redistributed.

```bash
set -euo pipefail
(cd tables && sha256sum -c ../tables.sha256)
cargo build --release --locked
c++ -std=c++23 -O3 reduce.cpp -o reduce
c++ -std=c++23 -O3 check.cpp -o replay
while IFS=$'\t' read -r id fen; do
  target/release/king-extract "$fen" >"$id.raw"
done <positions.tsv
./reduce height --group <positions.tsv
while IFS=$'\t' read -r id fen; do
  test -s "$id.reduced" || continue
  move=$(sed -n "${id}p" <<< $'b5c6\nb5d7\nb5a4\nb5c4\nb5e2\nb5f1')
  ./replay "$move" <"$id.reduced"
  xz -T2 -5 -c "$id.reduced" >"$id.new.dag.xz"
done <positions.tsv
```

The Rust traversal tries Black captures and pawn moves leading to completed transpositions, then table-backed moves that force White captures or reset the clock. It uses DTZ for other choices. A Shakmaty WDL probe is move-ordering guidance only. In particular, the candidate may contain cycles. Do not accept the output before independent replay.

The C++ reducer reconstructs every legal edge between visited states. It starts from terminal Black victories and works backward. A Black node needs one winning choice. A White node needs every legal child to be a Black win. A quiet edge adds one to the child's initial quiet run. A capture or pawn move resets that value to zero. Edges with quiet runs reaching 100 are excluded. The height queue considers shorter continuations first. The alternative size and quiet queues prioritize expanded cost or initial quiet run. These heuristics keep only one continuation per state and can fail to find an existing strategy.

During the initial extraction new promotion tables were loaded on demand. The standalone tool instead reads local files and stops on a missing required dependency. Differences in which optional moves can be probed can change the candidate and its size. The table manifest records files opened during the subsequent fixed-table search. Search is not guaranteed to regenerate a byte-identical stream. The final certificates and replay are independent of these differences. No minimality claim is made.

## Reduction measurements

The first four entries in before.csv are the replayed strategies from the initial pass. Pooling all six initial candidate graphs produced 12,887,454 distinct states. The two graphs with the bishop on e2 and f1 both contained cycles. Their states could still supply useful edges to the pool. A position entered the final proof only when backward propagation reached its root from verified terminals and a separate replay succeeded. The first four results in results.csv come from the combined height queue. Each compressed certificate is independent and may be verified alone.

A second pass started with a preloaded table directory. For individual extraction use `./reduce height "$fen" <candidate.raw >candidate.dag` in a clean working directory. Keep each round separate and avoid overwriting supplied artifacts when testing generation.


Row 5 in before.csv records the number of states and choices generated before reduction. Its candidate had a cycle and was rejected. There is no finite expanded count or path bound for that candidate. Rebuilding all legal edges between the same states and propagating from verified terminals found a different strategy which passed independent replay. Row 6 gives the complete strategy from the second pass before reduction. All six final streams were replayed after xz compression.

For roots 5 and 6 we used a second group reduction. We retained candidates 1–4 from the initial pass and replaced candidates 5 and 6 with their second-pass versions. We reran the same height queue over all six and verified roots 5 and 6 independently. Root 5 is an example where a cyclic raw traversal still discovers enough states to construct a finite winning strategy.

## Incomplete searches

Run `bash test-prefix.sh` to exercise recovery from a truncated stream. Use a fresh working directory and replace `--group` with `--prefix-group` to include interrupted traversals. Only newline-terminated choices are read. An absent position supplies no evidence of a win. Missing White replies keep a parent unresolved. A Black move can be selected only when it reaches an already established win. No file is emitted for an unresolved root. Run the independent checker on each output before using it.
