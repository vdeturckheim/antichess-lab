# Split, deduplicate and join

A direct search missed a short Black strategy at a difficult branch of
the 1.b4 regression. Try the second row of [paired.tsv](paired.tsv).
The FEN is `r4b2/1p1pkp1p/7n/p7/8/3P1P1P/P3P3/R4BNR b - - 4 16`.
Black wins with **16...f5**. We checked all 13 White replies and
replayed the [23,967-node tree](results/paired-second.json.gz)
from the original clock.

~~~sh
TAG=trial ROUNDS=1 WORKERS=3 bash bench/frontier/adaptive.sh bench/frontier/paired.tsv
gzip -dc bench/frontier/results/paired-second.json.gz >build/trial.json
build/replay "$(sed -n '2p' bench/frontier/paired.tsv | cut -f2)" build/trial.json
~~~

The two roots gave 596 distinct two-ply FENs. With 4.5 million slots
per FEN, 408 proofs went into the pool. The closure pass visited 259,414
distinct boards including intermediate positions. It left the first root
unresolved. [Trials](results/paired.csv) use the index in first-occurrence
order in build/frontier/trial/1.tsv. This is a coverage experiment, with
many more aggregate slots than a single direct attempt.

## How it works

Each round splits unresolved Black moves into all legal White responses.
The worker searches each distinct Black-to-move FEN once and separately
replays every solution. [Propagation](propagate.cpp) inserts intermediate
positions on legal paths, including paths that end in an unanswered
search. An unproven endpoint can match a board inside another solution.
The pool keeps the player to move and en passant in the key. Its closure
starts at actual terminal states and selects the least expanded cost it
can derive using already settled children. Missing defenses block a proof.
Sharing across clocks and histories is provisional. The expanded output
must pass separate replay from the root. Trees above ten million expanded
nodes are skipped by this driver.

A second pass proposes another frontier. It prefers plans with fewer
unresolved leaves, charges one unit for internal positions and 100 for
an unexpanded Black position, and rejects cycles in the proposed plan.
These scores never establish an outcome. Set ROUNDS to extend the search
and choose a fresh TAG for new parameters. The search supports curated
opening paths of at least 20 plies for this heuristic. As always, proof
replay is authoritative.

Two optional search builds were also tested on difficult subproblems.
BAN_CYCLE excludes a repeat on the active path. Reusing that exclusion
may hide a strategy from a different history. TRANSFER allows reuse of
already completed target wins across search depths after a full state
comparison. It cannot reuse an exclusion as a win. Neither option is
needed to replay the certificates. An inconclusive direct search should
also trigger a search for the other color. On one candidate plan, the
following Black-to-move position was a White win in a six-node tree.

~~~sh
c++ -std=c++23 -O3 -DWIDE_DFPN bench/frontier/dag.cpp -o build/wide
fen='2b2r2/7p/8/3p3P/8/p2P4/P5P1/5R2 b - - 1 21'
TARGET_COLOR=white BLACK_DEPTH=80 build/wide 3200000 21 6 0 build/refute.json <<<"$fen"
build/replay "$fen" build/refute.json
~~~
