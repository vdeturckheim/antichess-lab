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
board, turn and en passant key. A [control experiment](PUBLIC.md)
found conflicting evidence about the scope of a public win label. We
treat this as a potential coverage gap. It leaves 6...Bf3 and 6...Be4 to certify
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

## Deeper splits

The [next round](results/deeper/) reduced the Bxa2 subtree to 88,728 nodes
by combining multiple strategies. The full Bd5 certificate shrank from
113,165 to **88,781** nodes. One further win in the Nilatac Gambit came
after 6...Qxc2 7.Qxc2 Nb8.

For 6...Be4 7.Nxe4 c5 in the Knight Variation, direct budgets up to
1.05 billion implicit slots failed to deliver a verified win. We split
on 8.Nxc5, searched all 13 Black replies, and recursed down the
difficult defense 8...Na6. A key tactical sequence was 9.Nxa6 Rd8
10.Qxd8 e5 11.Bxg8 Rxg8 12.Qxf8 Rxf8 13.Nh3. An independent replay
of the assembled 8.Nxc5 strategy counted 10,913 nodes. Allowing other
legal edges among the known states brought the tree down to **10,827**.
This settles one more defense. Other choices can still prevent a proof
of the parent.

Run `bash bench/frontier/reconstruct.sh` after building build/replay.
This replays the strategies from the archives, lifts the c5 line
one pair of plies at a time and checks the smaller graph-based version.
[join.cpp](join.cpp) permits partially covered defense nodes but only
propagates a win against all replies once the last is accounted for.
The final replay always checks the full path and original halfmove clock.

[Settings](settings.txt) and the per-suite input and trial tables record
the campaigns below. The method name is a run id. Run, for example,
`bash bench/frontier/redo.sh black4` to regenerate one run. Use a fresh
build directory. The early daglarge screen preceded postorder reuse, so
a rerun can convert a rejected candidate into a checked proof. Node
and timing fields refer to the actual run recorded. Campaigns overlapped
other work and were designed for coverage. Different tables can contain
the same position. Counts are per suite.

| Suite | Inputs | Accepted | Scope |
|---|---:|---:|---|
| [deeper](results/deeper/) | 8 | 2 | New search schedules on the hard replies |
| [depth2](results/depth2/) | 141 | 116 | Additional two-ply splits |
| [deeper3](results/deeper3/) | 113 | 68 | Forced captures, alternatives and counterproofs |
| [rook](results/rook/) | 863 | 595 | Rook sacrifice and competing strategies |
| [minor](results/minor/) | 201 | 163 | Deeper knight and pawn branches |

The split strategy is speculative. It is possible to prove a large
number of favorable descendants along a losing plan. Only the lifted,
fully verified roots count as answers to the earlier questions.

## How far does a larger budget get us?

The [second sweep](results/residual2/) found **58 additional winning
children** among the 682 unresolved first-pass positions. This takes
that specific screen to 588 of 1,212. Counting full FENs prevents us
from adding a position twice. There are 4,755,306 expanded nodes in the
58 minimized certificates. The largest takes 523,871 nodes. The
[raw rows](results/residual2/raw.csv) distinguish 621 searches without
a candidate from three rejected candidates. Across the sweep the engine
reported 113,273,379,567 expansions and 48,754 aggregate process-seconds
of elapsed search and checking time. Competing work shared the machines.
These totals are neither unique state counts nor batch wall time.

Eight very expensive direct attempts on [these roots](resolve.tsv)
yielded no accepted strategies. [Raw rows](results/giant.csv) record
11,242,122,321 expansions. The third candidate failed the path check.
The c5 result earlier in this report shows why cut selection and reuse
can be more productive than increasing the root budget.

~~~sh
d=build/frontier
f=bench/frontier
mkdir -p "$d"
c++ -std=c++23 -O3 bench/hard-search/compact.cpp -o "$d/compact2"
export COMPACT="$d/compact2" TARGET_COLOR=mover
BLACK_DEPTH=112 REPACK=5 bash "$f/deep.sh" residual 150000000 11 6 0 "$f/residual.tsv"
BLACK_DEPTH=128 REPACK=8 bash "$f/deep.sh" giant 1050000000 2 6 0 "$f/resolve.tsv"
bash "$f/replay.sh" residual2
~~~

## The rook sacrifice leads to promotion

Under 6...Be4 7.Nxe4 h5 we followed 8.Qxh5 Rxh5 9.Bxg8 Rxh2
10.b4 Rxf2 11.Kxf2. A deeper [split](results/endnet/) produced
537 checked Black wins across 714 input paths near move 20. In 141
unresolved positions the last Black pawn was about to promote.
Testing a different objective on those [seeds](../fortress/seeds.tsv)
produced [183 certified draws](../fortress/README.md), including four
of the seeds themselves. A strategy relying on a win from any of these
drawn positions cannot work. The earlier opening question remains open
in our search. To repeat an individual screen use, for example,
`bash bench/frontier/redo.sh lastblack`. The wide build increases the
proof-number ceiling from one billion to 2^60.

A [second pass](results/highpromotion/) gave two more checked Black
wins on those 141 pre-promotion seeds at 150 million slots. Neither
shallow cutoffs nor a failed White search count as a Black win.
For a separate experiment with split selection and cross-branch reuse
see [adaptive search](ADAPTIVE.md).

## Third sweep

[Layered DFPN](results/third/) on the remaining 624 children found **six**
more mover wins after 49,710,791,670 expansions across the batch.
The largest input proof shrank from 14,743,940 to 342,112 nodes by
reusing strategies across transpositions. We replayed all six shorter
trees. There are now 594 verified child results and 618 unanswered.
Joining by FEN back to all 1,377 legal edges leaves at least one
unanswered edge at every named parent, including 36 parents with exactly
one such edge. Those include forced moves. None is a root solution.

Run `bash bench/frontier/redo.sh layer624` to search again or
`bash bench/frontier/replay.sh third` to check the published trees.
The GPU was occupied with retrograde work. Summed search and proof time
was about 15,605 CPU worker seconds across eight workers. This includes
contention with the table builder.

## One candidate left

A bigger search on the [36 last edges](results/almost/) still produced
**zero** proofs. We tried both colors independently with 210 million
slots per run, 13,156,038,549 expansions combined. Run
`bash bench/frontier/redo.sh closewhite` and repeat with `closeblack`.
A bounded failure carries no draw information. A mover win on the last
edge would resolve a parent loss, while a mover loss would supply a
winning move for that parent. In either case the whole parent strategy
would still need replay with its own clock and history.
