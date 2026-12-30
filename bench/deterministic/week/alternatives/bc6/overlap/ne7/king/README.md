# A shared king retreat and two rook sacrifices

From the [16...Ne7 branch](../), play **17.Bxf7 Kxf7 18.Ng1**.
After any of **18...Ke6, ...Ke8, ...Kf6, ...Kg6, ...Kg8**, the
continuation **19.a7 Kf7 20.Kc4** gives the same position. We tested
the following partial White strategy under all five move histories.

| Position | Verified White wins among Black replies | Remaining |
|---|---:|---|
| 20.Kc4 | 17/18 | 20...Nd5 |
| 20...Nd5 21.Kxd5 | 12/13 | 21...g5 |
| 21...g5 22.Kxe5 dxe5 23.Nc2 | 17/19 | 23...Bxa3, ...Bb4 |
| 23...Bxa3 24.Nxa3 | 18/19 | 24...Rb8 |
| 23...Bb4 24.Nxb4 | 18/19 | 24...Rb8 |

In both [remaining positions](open.tsv), White must take the rook on
b8 and promote. **Only 25.axb8=K and 25.axb8=N remain candidates.**
On both boards 25.axb8=B and 25.axb8=Q lose to ...g4, while
25.axb8=R loses to ...Kg8. The two boards differ only in the
location of one White knight. No outcome for either board is claimed.
The 17/18 count concerns replies to 20.Kc4. It gives no probability of
winning or estimate of remaining work.

## What changed

The earlier strategy lacked three replies to 20.Kc4. Two now have
complete White wins.

| Black move | White move | Verified states | White choices | Max plies |
|---|---|---:|---:|---:|
| 20...Ng6 | 21.g4 | 1,296,396 | 829,311 | 178 |
| 20...Ng8 | 21.Kb5 | 76,002 | 37,730 | 102 |

**20...Ng6 21.g4** needed a split. A DFPN run found 33 winning
subtrees with five holes. We reduced four holes to three-piece endgames
and finished each with a table-guided strategy. In the fifth,
**21...Rg8 22.g5 Ke6 23.a8=N**, a GPU scout gave twelve of the
sixteen needed wins. Three more had short three-piece plans.
**23...Kf6** required a four-piece exit, followed by 4,702,446
guide steps and a separate check of the resulting stream. That
component alone contains 1,175,296 states.

**20...Ng8 21.Kb5** needed one search to three-piece exits with
35.7 million slots, profile 14 and scale 6. After both wins were added,
we split **20...Nd5** around the knight sacrifice on c2. GPU scouting
settled 12 replies to 23.Nc2. Five CPU strategies in
[streams 3–7](nc2.tsv) closed ...Ke8, ...Ke7, ...Ke6, ...Kf6 and
...h6. Both bishop replies led to the same ...Rb8 resource. A partial
traversal starting at 20...Nd5 found 165,522 states and stopped only at
those two missing histories.

We also tested **22.Kxd6 Bxd6**. In either variation after move 22
there are sixteen White choices. In each, eight have a verified Black
win against them. They are Nb5, Nc4, Nf3, Nh3, h3, h4, a8=Q and a8=R.
The [Black witnesses](black.tsv) and [promotion witnesses](promotion.tsv)
use the 18...Kg8 prefix. Plus one is a win for the player about to move,
minus one a loss. For the other four histories we checked the partial
White strategy separately.

## Replay

Use Bash and zstd with the [week build](../../../../../build.sh)
dependencies. The checker requires neither table files nor a GPU.

```bash
w=bench/deterministic/week
d=$w/alternatives/bc6/overlap/ne7/king
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/bin"
bash "$d/replay.sh" "$t/bin" "$t/audit"
```

The recipe reads the fifteen earlier trees from the parent folder.
It checks [both new knight proofs](dags.tsv), [twelve sibling trees](nd5.tsv)
and the [23.Nc2 strategy](knight.tsv). It supplies each complete
history independently to both verifiers and requires identical
statistics. The partial join must stop on exactly the listed gaps.
A successful run also tests the tactical refutations on the canonical
18...Kg8 prefix. Set WHITE_DAG_BIN to reuse existing White DAG tools.

The [pilot settings](pilots.tsv) list the successful components with
six-piece WDL pruning and their subsequent guide counts.
The [DFPN rows](split.tsv) give the key, goal, slots, profile,
scale, split depth, expansions, slots used, tree count, gaps and seconds.
The [GPU rows](scout.tsv) use the counter128 policy. Runs nc2rep2,
nc2gpu and scbb tested 23.Nc2, 24.Nxa3 and 24.Nxb4 respectively.
Runs rb8sc and scbbsc screened all promotion replies, d6scb tested
22.Kxd6 Bxd6 and gr8 included 23.a8=N on the ...Ng6 route. The
archived strategy uses only selected witnesses from those runs.
These measurements describe search components, with unsuccessful
alternative profiles omitted. They cannot establish a hardware speedup.

On one shared GB10, replaying all five histories and the canonical
counterexamples took 68.82 seconds with 357,952 KiB peak RSS. This
excludes compilation.
