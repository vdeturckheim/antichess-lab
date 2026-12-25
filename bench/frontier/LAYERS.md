# Live transpositions in opening proof search

The [first split](README.md#deeper-searches) covered 80 of 95 replies.
A second search with a shared graph reached 82 at 45 million slots.
Increasing the graph budget to 120 million on one difficult reply
raised combined coverage to **83**. The resulting [archive](results/layered/)
contains 248,429 expanded nodes across the 83 strategies.

## A complete continuation

After **1.e3 b5 2.Bxb5 Bb7 3.Bxd7 Bxg2 4.Bxe8 Bxh1 5.Bxf7 Qxd2 6.Nxd2
Bd5**, White wins with **7.Bxg8**. The difficult defense was 7...Bxa2.
We combined a proof against it with the two other replies, 7...Bxg8
and 7...Rxg8. Complete replay takes 113,165 expanded nodes. The
combined strategy visits 26,796 distinct positions under the merger's
board, turn and en passant key. The [public solution view](https://antichess.onrender.com/)
already reports a White win following 6.Nxd2. We classify this continuation
as an independent reproduction. It leaves 6...Bf3 and 6...Be4 to certify
in our own search.

~~~sh
f=bench/frontier
d=build/frontier
mkdir -p "$d"
bash "$f/replay.sh" layered
gzip -dc "$f/results/thirteen/proof.json.gz" >"$d/thirteen.json"
build/replay "$(cut -f2 "$f/results/thirteen/root")" "$d/thirteen.json"
~~~

## Why share open searches?

The compact tree only reuses completed strategies. In [dag.cpp](dag.cpp)
two approaches to a position at the same ply can instead update a common
vertex while both searches still have work to do. The lookup checks
the entire board and layer. Eviction only prevents future sharing. Cached
vertices can change between visits, so the parent recomputes its sum and
two smallest values when it resumes. Each edge increases depth. The search
can use proof numbers as estimates even when shared descendants contribute
to several branches. Their sums do not measure unique work.

A depth cutoff excludes that branch for the designated attacker. It cannot
supply an opposing proof. Search in layers can still waste time on repeated
boards. The first successful search against 7...Bxa2 encountered that
problem. During extraction we traverse in postorder and reuse the first
completed strategy at each exact state. Outgoing references therefore lead
to states completed earlier. A separate square-array verifier checks the
expanded strategy under the original clock and path before accepting it.
We additionally replay the serialized certificate, then minimize within
the union of strategy graphs and replay again.

A second schedule sets RESET_LAYER=1. A pawn move or capture restarts
at layer one. Acyclicity follows lexicographically from remaining material,
number of pawns, summed pawn distance to promotion and remaining quiet
allowance. An overall recursion guard can still terminate search as unknown.

## Reproduce

Start with the [frontier build](README.md) and the earlier branches
run. These experiments target White and allocate up to one vertex and
one edge per slot plus a direct-mapped table with 2²¹ entries.
The timed 95-position screen preceded the postorder optimization.
The raw measurements include its in-memory replay and exclude the
subsequent offline pooling. Search trials on the Mac shared resources
with other experiments.

~~~sh
d=build/frontier
f=bench/frontier
c++ -O3 -std=c++23 "$f/dag.cpp" -o "$d/dag"
export TARGET_COLOR=white BLACK_DEPTH=72 COMPACT="$d/dag"
bash "$f/deep.sh" dagb 45000000 6 6 0 "$f/branches.tsv"
sed -n '3p' "$f/resolve.tsv" >"$d/test3.tsv"
bash "$f/deep.sh" fold3 120000000 1 6 0 "$d/test3.tsv"
"$d/collect" layered dagb fold3 branches
bash "$f/lift.sh" 13 f7g8 thirteen layered
~~~
