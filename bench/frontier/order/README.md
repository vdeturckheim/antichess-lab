# Search order inside 4.Ba3

Four late White defenses under 1.b4 were particularly costly. The
[inputs](roots.tsv) give a checkpoint ID, full UCI line and FEN. The
[21 cold searches](results.csv) produced one verified Black strategy
for row 7. The larger [opening experiment](../../hard-search/FOCUS.md)
also used shared strategies and eventually closed the whole opening.

In row 7, with the pawn on h4, Black forces a win in at most 98 plies.
The [proof](7-1-9-6-0.dag.gz) covers 35,179 states and 16,419 Black
choices. Expanding all transpositions would require 445,342,931 nodes.
The longest quiet run is 49 plies. The solver stored 219,138,780 search
nodes. A second run on a DGX Spark regenerated identical choices.

The file names give ID, sibling discount, move order seed, scale and
slack. The solver is compiled with frozen witnesses and uses a closed
position cache. No external strategy pool is loaded in these trials.
The JSON status is the raw solver output. DAG_ONLY suppresses JSON
by throwing the same exception as a failed tree extraction. Hence
the successful DAG trial has JSON status rejected. Only the
[standalone check](7-1-9-6-0.checked) gives the result. The other 20
trials are unknown. Timing excludes DAG replay and includes contention
among concurrent workers. These trials vary multiple parameters and
cannot isolate the causal effect of move order.

~~~sh
bash bench/frontier/order/run.sh
bash bench/frontier/order/run.sh 7 272000000 1 9 6 0
~~~

The first command verifies stored proofs. The second repeats the search
on ARM Linux. For other rows pass the first six CSV fields as arguments.
