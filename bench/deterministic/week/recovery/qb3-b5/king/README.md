# Two routes to 4...Kxd7

After **1.c4 Nc6 2.Qb3 b5 3.Qxb5 Nb4 4.Qxd7 Kxd7**, Black has
checked wins against **17 of 19** fifth moves. The same certificates pass
from **2.Qa4** with the corresponding queen capture on b5. The two
remaining fifth moves are **5.a4** and **5.Nc3**. These are local counts
for this specific Black defense. Neither opening is resolved by this package.

## Reproduce without GPU, pool or tablebases

From the repository root on Linux with the week build dependencies and zstd installed, run

```bash
w=bench/deterministic/week
d=$w/recovery/qb3-b5/king
t=$(mktemp -d)
(cd "$d" && sha256sum -c SHA256SUMS)
CERT_NODES=2000000 bash "$w/build.sh" "$t/bin"
bash "$d/replay.sh" "$t/bin" "$t/check"
```

Each opening is replayed from the initial board. The array and bitboard
checkers must agree on the JSON trees, table-exit DAGs and assembled 5.Na3
strategy. The two final DAG streams must also match byte for byte. For each
opening, use `fast.tsv` and `made/{manifest,1.dag}` under the corresponding
`b3` or `a4` output directory for further joins. The script checks the union
of proven and open moves against independent legal expansion.

## 5.Na3 Nxa2 6.Rxa2 e6

The first CPU sweep (`quick` in [cpu.tsv](cpu.tsv)) covered 16 fifth moves
with 7,985 tree nodes. The initial locked GPU scout then covered 15 of 20
seventh moves after 6...e6. Profile 16 CPU splits resolved three more.
7.b4 and 7.c5 left six deeper obligations. Profile 14 with scale zero
resolved five of those six. The last continued through
7.c5 Bxc5 8.Nc2 Bxf2 9.Rxa7 Bxe1 10.Nxe1 Rxa7.
The 11.e3 Qh4 continuation ultimately needed two endgame plans.

The retained 149 JSON support trees have 235,317 nodes in total.
The two exits listed in [end2](end2) have 182,500 and 38,992 states after
explicit completion. The reassembled proof of 5.Na3 has **382,616 states,
205,381 stored moves and longest path 148 plies**. Counts refer to one
history. Intermediate support can share states or contain redundant paths.

## Limits on Black's other choices

The 64 White winning strategies in `ws.zst` prove that the listed Black
moves are the only candidates left in this screen. Each recorded White
move wins against all legal replies. The script checks that removing
that move from its key and adding the unrefuted candidates recovers
the full set of legal Black moves exactly.

| Position | Black options refuted | Remaining Black candidates |
|---|---:|---|
| 5.a4 | 25/28 | Na2, Nd3, Nd5 |
| 5.Nc3 Nxa2 6.Rxa2 | 20/22 | Rb8, Ba6 |
| 5.Nc3 Nxa2 6.Rxa2 Ba6 7.Rxa6 | 19/22 | Rb8, Rc8, Qb8 |

The 18 Black wins in `bs.zst` narrow two other plans.
5.Nc3 Nxa2 6.Nxa2 e6 leaves 7.Nb4 and 7.c5 among 19 moves.
5.Nc3 Nxa2 6.Rxa2 Rb8 7.Rxa7 Rxb2 covers 8.Bxb2 and leaves 8.Rxc7.

## Two plans each missing one certificate after 5.a4

- [5...Nd3](d3.key) 6.exd3 Nf6 7.Nc3 Nd5 8.Nxd5 Bb7 9.Nxc7 Bxg2 10.Nxa8 Qxa8 11.Bxg2.
- [5...Nd5](d5.key) 6.cxd5 Kc6 7.dxc6 Qxd2 8.Kxd2 Bb7 9.cxb7 e5 10.bxa8=B.
  Black wins against the other four promotions, including king.

The script joins each partial strategy at 5.a4 and demands precisely the
indicated missing key. A single open obligation can be arbitrarily hard.
Neither the search limits nor the join reports establish a draw.

Continuing the first line with 11...Qxg2, Black has verified wins after
16 of 18 replies. [12.Kf1 and 12.Ne2](q12.keys) remain. The partial
trees in `qplus.zst` reduce these to [three deeper obligations](qplus.keys)
under 12.Kf1 Qxf1 13.Ne2 Qxe2 and 12.Ne2 Qxh2 13.Rxh2 f5.
The replay checks this frontier separately from `d3.key`.

## Search records

[cpu.tsv](cpu.tsv) covers 74 Black split searches including failed lines,
1,105,104,501 expansions across overlapping runs and 322.44 summed wall
seconds. These totals exclude pilot, GPU and verification. The worker ran
one low-priority CPU search at a time. Profiles, scales and node budgets
are recorded per history. For an individual row, the equivalent search
using the [pilot build](../../strike/ten-g3/pilot/) is

```bash
WDL_PIECES=0 "$pilot/white/shared/split" "$key" black "$slots" "$profile" "$scale" "$depth" gaps >trees.tsv
```

The CUDA logs (`gpu`, `gate`, `forks.cuda`, `bish.cuda`, `queen11.cuda`,
`q12.cuda`) include per-round measurements and compressed headerless scout
scores. The initial 1,382 histories included 5.a4 plus the three sixth-move
positions after 5.Nc3 or 5.Na3 and ...Nxa2. Later rounds selected subsets.
The queue was shared. Service time excludes waiting and cannot be used
as end-to-end proof time. These runs used different inputs and budgets
from the CPU splits, so no CPU versus GPU speedup follows from them.

[pilot.log](pilot.log) records the two 5.Na3 endgame searches in key order.
Each block contains the engine summary, plan summary, search and completion
timings (elapsed seconds, peak KiB, exit code), and the agreed verifier
record. To attempt regeneration with your local WDL tables, use the
pilot harness once per `end2` key with a fresh output directory.

```bash
PILOT_SIDE=black PILOT_SIGN=1 WDL_PIECES=6 PILOT_PRUNE=6 \
    bash "$w/recovery/strike/ten-g3/pilot/run.sh" "$pilot" "$key" "$new_dir" 4 39500000 40000000 14 4
```

Table coverage and search order can affect regeneration. Replay of the
supplied certificates is deterministic and uses no table claims.
