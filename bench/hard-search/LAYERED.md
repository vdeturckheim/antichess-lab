# Solving the fourth move 4.g4

After 1.b4 c5 2.bxc5 a5 3.c6 Nxc6, we now have standalone Black wins
against **17 of 20** White fourth moves. The latest success is
[4.g4](proofs/b4-g4-min.json.gz), with 1,842,931 nodes in a replayable
expanded tree. This is another reproduction of a [known Black
win](https://antichess.onrender.com/#pgn=b4_c5_bxc5_a5_c6_Nxc6_g4).
The others include [4.Nh3](proofs/b4-nh3-min.json.gz), now down to 18,974
nodes. At this stage 4.Ba3, 4.d3 and 4.g3 are still incomplete.

## Which search reached a proof?

[Sixteen positions](contest.lines) selected from prior work received
200M slots each under four configurations. DAG slots contain an edge
and space for a vertex. Tree slots contain a single node. All runs used
a local cache of 2^23 entries. The [raw data](contest.csv) record one
run per configuration and position. The last column includes startup,
writing any certificate, and a second standalone replay. The seconds
below sum those per-process intervals, including time spent on unknowns.
Workers ran concurrently on eight CPU cores of one DGX Spark with
varying contention. Compare coverage and inspect individual successful
times. Summing these times does not give batch wall time.

| Search | Scale | Slack divisor | Proofs | Total seconds | Highest solver RSS, KiB |
|---|---:|---:|---:|---:|---:|
| [Implicit sibling tree](compact.cpp) | 6 | 0 | 1 | 756.4 | 4,628,480 |
| Same tree, heavier material weights | 9 | 2 | 2 | 358.8 | 4,628,480 |
| [DAG by ply](../frontier/dag.cpp) | 6 | 0 | 4 | 920.5 | 5,987,840 |
| DAG with layer resets | 6 | 2 | 3 | 477.3 | 5,934,080 |

The last method uses a horizon of 28 and resets the layer at captures and
pawn moves. All others use 100. A zero slack divisor disables threshold
slack. Changes to several parameters at once limit causal attribution.
A matching scale and slack are available in rows one and three. The
DAG can share live partial information at equal layers. This costs
memory, changes move selection and helped coverage here. All 16 cases
are selected challenges. The table does not estimate average playing
strength or throughput over arbitrary openings.

## How the 4.g4 proof came together

The [first direct trial](choice.csv) after 4...Qb6 5.Nc3 Qxf2 6.Kxf2
Ra7 7.Na4 f5 8.gxf5 b6 9.Nxb6 remained open after 302,850,205 expansions.
The DAG with layer resets found 226,553 proof nodes in 36,958,700
expansions. The ordinary DAG found 11,347 nodes in 14,617,359 expansions.
Both passed independent replay from that position.

In the other difficult line 5.Na3 Qxf2 6.Kxf2 b5 7.Nxb5 Ra7 8.Nxa7
Nxa7, the public explorer suggested [9.c3 Nc6](https://antichess.onrender.com/#pgn=b4_c5_bxc5_a5_c6_Nxc6_g4_Qb6_Na3_Qxf2_Kxf2_b5_Nxb5_Ra7_Nxa7_Nxa7_c3)
and [9.Kg2 g6](https://antichess.onrender.com/#pgn=b4_c5_bxc5_a5_c6_Nxc6_g4_Qb6_Na3_Qxf2_Kxf2_b5_Nxb5_Ra7_Nxa7_Nxa7_Kg2).
The former took 4,296,863 expansions in the tree. The latter remained
unknown after 413,349,744 expansions. Splitting on every White reply
after 9...g6 with the reset DAG gave the following [five rounds](king.csv).

| Round | Replies tried | Black wins | Unresolved |
|---|---:|---:|---:|
| [First](king.lines) | 21 | 19 | 2 |
| [Second](king2.lines) | 24 | 22 | 2 |
| [Third](king3.lines) | 24 | 23 | 1 |
| [Fourth](king4.lines) | 19 | 18 | 1 |
| [Fifth](king5.lines) | 2 | 2 | 0 |

For the remaining branches we used opening hints along
[10.Qe1 a4 11.Qh4 Kd8 12.Qxh7 Rxh7 13.a3 Rxh2](https://antichess.onrender.com/#pgn=b4_c5_bxc5_a5_c6_Nxc6_g4_Qb6_Na3_Qxf2_Kxf2_b5_Nxb5_Ra7_Nxa7_Nxa7_Kg2_g6_Qe1_a4_Qh4_Kd8_Qxh7_Rxh7_a3)
and [10.c3 h5 11.gxh5 Rxh5](https://antichess.onrender.com/#pgn=b4_c5_bxc5_a5_c6_Nxc6_g4_Qb6_Na3_Qxf2_Kxf2_b5_Nxb5_Ra7_Nxa7_Nxa7_Kg2_g6_c3_h5_gxh5).
Only moves were supplied. The solver had to find every continuation
from the resulting positions. [Joining](assemble-g4.sh) 153 fragments
including completed siblings gave 2,115,901 nodes. Using the ordinary
DAG's 9.Nxb6 result gave 1,900,695 nodes. Both passed standalone replay.
[Pooling](minimize-b4.sh) the two strategies led to 1,842,931 nodes,
again verified. Pooling the three [4.Nh3](README.md) strategies reduced
the smallest by four nodes. Neither calculation establishes minimality.

## Reproduce

From the repository root, after the ordinary build, the two published
strategies can be checked immediately.

```sh
s=bench/hard-search
for pair in "g2g4 g4" "g1h3 nh3";do
  set -- $pair
  fen=$(build/paths fen "$(sed -n 5p tests/harder.fen)" c7c5 b4c5 a7a5 c5c6 b8c6 "$1")
  gzip -dc "$s/proofs/b4-$2-min.json.gz" >"build/check-$2.json"
  build/replay "$fen" "build/check-$2.json"
done
```

To rediscover the fragments on Linux, complete the experiments in
[the main report](README.md) through compare9.sh, including the 4.Nh3
shortcut run. The following use GNU time, taskset and xargs. Keep
around 60 GB available at the default worker count. The first three
rows in choice.csv correspond to the Black alternatives on move nine
after 4.Nh3. The last three contain full prefixes for 4.g4 starting
with Black's first move.

```sh
CORES="0 1 2 3 6 7 8 9" "$s/contest.sh"
CORES="4 5 10" "$s/layers.sh"
"$s/layers-records.sh" king king2 king3 king4 king5
```
