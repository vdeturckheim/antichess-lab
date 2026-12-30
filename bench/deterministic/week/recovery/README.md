# What survives an incomplete CUDA proof search?

[GPU alternatives now reach the CPU graph](variants/). Replaying older results supplied 672 missing parent witnesses to running databases. No second move closed in that pass.

**[12...Rh3 is a draw after 2.g4](forcing/g4/rh3/) in two capture orders.** The [pilot](strike/ten-g3/pilot/) now handles either winner, either side to move and larger boards. A [reordering test in 2.Qc2](commute/) narrows 8.d3 after both queen and bishop recaptures. In the [15...Ka5 study](strike/ten-g3/e5/ka5/), one more Black win could resolve the proposed response to 17.g4. The [8...h5 and 8...Nf6 investigation](strike/b7c7/g5/follow/) replays 284 finite strategies across 630 histories.

**After 2.Qb3, [8...g5 loses to 9.Rxh7](strike/b7c7/g5/) on the 6.Qxa8 route.** The strategy includes all 21 replies after 10.Qxe8. A [separate study](strike/b7c7/rh2/next/bxe2/) shows that choosing the knight instead of the bishop at move 14 can be essential. The opening count is unchanged.

The [13...e5 study](strike/ten-g3/e5/) leaves 15.e3 as White’s only candidate on that line. The [endgame pilot](strike/ten-g3/pilot/) reproduces eleven difficult White wins. After 2.Qb3, an [opposite-bishop argument](strike/b7c7/rh2/next/material/) rules out a forced White win through 11.Qxe7 in the 10...Rh2 variation.

In 2.Qc2, [13...Kb5 loses](strike/ten-g3/ne7/) to 14.cxb5 on the 10.g3 line. White has wins against 21 of 22 replies to 13.Bh3. In a different branch, [19...Kd8 cannot force a win](strike/nxh3/kd8/). In 2.Qb3, [17...g4 refutes 17.d4](strike/b7c7/rh2/) after 16...Rxg1.

[Two strategies against 10.e4](ten4/) each leave one missing Black decision. The [10.g3 investigation](strike/ten-g3/) rules out 20...Nc8 and isolates 13.Bh3 in an alternative line. [Five replies after 19.Nxh3](strike/nxh3/) now have verified White wins or safety policies. All three investigations concern 2.Qc2.

**After 16...Kxe7 in the 6.Na3 strategy, [17.Kd1 Rf3 wins for Black](strike/kd1/).** The proof leaves [two gaps](strike/) under 8.c5. A separate [promotion study](strike/f3/) certifies a position where Black must promote to a king to avoid defeat. The other knight defense now has [14 of 18 replies covered](king6/ninth/) after 8...Bxc5. A [repair queue fix](deep/) exposed 98 hidden gaps after 10.e4. The [four-worker exchange](relay/) replays positions inside earlier proofs and checks them against active move histories.

[The latest assignments](strike/) cover three White second moves and include a nine-node ending with two interchangeable rook offers. [Two knight defenses](knight6/) remain on the 5...Kxd7 route to 2.Qc2. A [comparison of plans after 7.Nxa2](king6/) shows how to discard refuted continuations. The [2.Qb3 follow-up](forcing/qb3/deeper/) reduces seven open boards to five. Other tests cover [six capture orders in 2.Qa4](queenside/) and [en passant in 2.c5](cfive/).

After 7.Qxe8, [7...Qxa2](pawn/qxa2/) and [7...Qxd2](pawn/kd2/) both lose for Black. The [remaining 7...Qxg2 investigation](pawn/last/) assembles these proofs at their common parent. [Pooling outstanding histories](pool/) describes the asynchronous GPU worker, its two pilots and independent replay.

[Counting quiet moves](forcing/) gives separate partial strategies after [2.g4](forcing/g4/) and [2.Qb3](forcing/qb3/). The [three-piece retrograde experiment](pawn/xf8/) supplies 13 winning strategies that the bounded DFPN runs missed.

**1.c4 remains open.** We recovered 23 independently checked subtrees from seven unfinished CUDA searches. Adding those subtrees to a fixed set of follow-up proofs allowed the assembler to verify 283 ancestors, up from 257. The gain includes a new copy of a known line after 2.Qa4. No new White second move was settled. The [opening count](../alternatives/) remains 15 of 22 after 1...Nc6.

The [2.Qc2 collector](FINISH.md) spells out which gaps matter. After 1.c4 Nc6 2.Qc2 f5 3.Qxf5 b5, Black beats four of five White captures. After the remaining 4.Qxb5, White can beat 4...a5, ...a6, ...Rb8, ...Nb8, ...e5, ...e6 and ...h5. This leaves 14 of 21 Black moves unclassified in that test. **A single Black win would suffice** at this decision. We prioritize two routes with a single missing certificate, alongside three alternative routes. A missing certificate can represent a large search.

The [5...d5 study](pawn/) follows those routes to two White captures on move seven. It includes a complete refutation of 8...Bd7 and a replayable trial of job selection by missing replies.

## Search and verification

[cut.cu](cut.cu) uses the same counter128 CUDA search and two export kernels on the same device tree. The ordinary exporter returns a complete strategy or nothing. The second exporter walks a partial strategy by breadth. At an unresolved choice of the target player it takes a child with favorable opponent proof and disproof numbers. At an opponent node it keeps all available replies. A solved subtree runs to the terminal positions even beyond the depth limit. An unresolved exit supplies a new job. The depth limit never changes a sign.

The exporter refuses oversized outputs, checks the ordinary and extended root results for agreement and replays every candidate from the initial position. Two independent CPU programs then reconstruct each full history and check the strategy, including compulsory captures, terminal positions, promotions and draw safety. Repeated or clock-unsafe histories cannot certify a win. A missing reply prevents an all-replies loss proof. The parent assembler reconstructs legal choices from the rules and checks its output again. All signs are relative to the side to move.

### One GB10, no resident leaf index

| Inputs | Slots each | Cut depth | Roots | Checked parts | Proof nodes | Open exits | CUDA search s | Extra export ms |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Seven open second moves | 32M | 8 | 0 | 23 | 2,355 | 450 | 46.244 | 2.318 |
| 178 hard histories | 4.1M | 10 | 0 | 10,811 | 185,203 | 137,052 | 14.742 | 13.899 |
| Same 178 | 3.5M | 6 | 0 | 5,277 | 126,176 | 28,331 | 6.608 | 1.734 |

These are CUDA event times. They exclude startup, transfers, CPU verification and collection. Whole-process times through export were 46.56, 15.39 and 7.07 seconds. The deeper 178-job trial also rejected 24 candidates. No run overflowed its export buffer. The two 178-job trials changed both depth and slots. The launch uses one block per history, at most 128 blocks and at most 90 million search slots in total. At 32 million slots per job that permits only **two blocks per launch**. This is a limitation of this implementation and gives no upper bound on achievable GPU performance.

[Splitting the frontier](split/) raised the measured rate from 3.42 to 5.22 checked parents per second on 114 mixed histories. Direct search covered 32 distinct histories, wide search 25. None of the split approaches contributed a parent that direct search missed.

### Which results advanced a parent?

* On the 450 exits, a four-worker CPU and resident GPU follow-up supplied 282 checked results. We replayed the assembler twice, withholding and restoring the 23 recovered subtrees. The extra 26 ancestors include a 2,609-node Black strategy after 1.c4 Nc6 2.Qa4 b5 3.cxb5. This measures contribution given identical other proofs. It gives no wall-time speedup estimate.
* The shallow trial had 60 jobs with some proved parts, no rejections and at most 20 remaining exits. We checked 171 of 491 exits, then five of 27 selected harder cases. **Zero of the 60 original jobs** were completed by the combined evidence.
* On nine selected histories under 4.Qxb5, the four-worker recovery command retained 36 certificates and returned 1,751 frontier histories. The continuation verified 1,066 including those 36. It assembled 892 intermediate strategies. All nine target histories remained open. This workload differs from the nine campaign targets below.
* On another 1,928 histories, 1,031 results replayed successfully, including 15 White wins. Four fixed proposals went from 1,928 open tasks to 914 after propagation. Subsequent searches changed the proposals and produced 2,529 tasks. See [paired reports](data/propagation) and [subsequent reports](data/after). Queue length cannot measure distance to a proof.

## Limiting speculative work

On each worker [prepare.sh](prepare.sh) builds a checked local library from the public proofs and creates the Black proposals. [campaign.sh](campaign.sh) rotates CPU and resident GPU policies, tries the opposite color every fifth wave and enables an extra CUDA pass every third wave when memory and disk permit. It probes up to 64 missing histories with 512,000 slots each, a depth limit of four and an export limit of 32,768. Every checked exit is retained even if its proposed continuation is dropped.

We ran one step on the same nine targets with three policies. Each trial used the same 236 probes across the four ranks. The five solved probe roots and 273 solved descendants were byte-identical across trials. A solved probe sits below a target.

| Proposal rule | After CPU | After resident GPU | After recovery | Campaign targets closed |
|---|---:|---:|---:|---:|
| All proposed exits | 697 | 462 | 7,547 | 0/9 |
| Only supported cuts with at most four gaps | 697 | 462 | 457 | 0/9 |
| Try full, then short, then library only | 697 | 462 | 285 | 0/9 |

The last rule is the default. It compares rebuilt proposals to the previous number of pending tasks on each target and declines an increase. An actual verified root always takes priority. The first rule had useful drops from 95 to 39 and 122 to one, but also grew one job from 201 to 6,053. The new rule preserved both drops. This safeguard applies at the recovery step. The ordinary search can still choose a wider strategy. The comparisons measure task counts and give no evidence that 1.c4 will finish in a week.

### Hardware observations

We sampled the four occupied GB10 hosts during the campaign and pilot tests for 122–123 seconds. Each row contains 61 samples. CPU activity is the busy fraction from the change in Linux CPU counters with I/O wait counted as idle. GPU values are the mean reported utilization and the count of samples below 10%. Available memory is the minimum Linux MemAvailable observed on each host.

| Worker | CPU busy | GPU mean | GPU below 10% | Min available GiB |
|---|---:|---:|---:|---:|
| A | 48.64% | 43.82% | 19 | 49.13 |
| B | 41.90% | 31.26% | 30 | 59.32 |
| C | 49.77% | 48.67% | 15 | 43.91 |
| D | 44.21% | 43.82% | 29 | 59.87 |

Other processes and waiting for proof propagation affect these numbers. They cannot determine kernel occupancy, memory bandwidth, useful compute per joule or the incremental benefit from more concurrent searches. The four machines each have their own unified memory. The controller moves compressed proof records over SSH. The [prior matched trials](../bridge/CLUSTER.md) compare CPU process counts and concurrent GPU work.

## Reproduce on Linux

Use the [week toolchain](../README.md) and the [cluster setup](../bridge/CLUSTER.md). All commands start at repository root. The offline replay and parent collector require only CPU tools and the checked-in data.

```sh
p=bench/deterministic/week/recovery
w=$PWD/build/cluster-bin
CERT_NODES=2000000 bash "$p/../build.sh" "$w"
bash "$p/replay.sh" "$w"
bash "$p/finish.sh" "$w" "$PWD/build/qc2-report"
bash "$p/load.sh"

# CUDA, standalone. Use fresh output directories.
bash "$p/build.sh" "$w"
bash "$p/test.sh" "$w"
cat "$p"/../bridge/match/*/keys.tsv | cut -f1 | LC_ALL=C sort >match.keys
"$w/cut" 32000000 8 black 500000 hard <"$p/data/hard/keys"
"$w/cut" 4100000 10 black 500000 sample <match.keys
"$w/cut" 3500000 6 black 500000 shallow <match.keys
```

For the cluster, [runs](runs) lists the name, objective, engine, slots, CPU processes and full root for each run. Use the private worker configuration described in the cluster guide. The following reruns the search workloads. Exact timings and discovery can vary with cache contents and concurrent clients. The original cut450 run started with the 23 recovered strategies already checked into the coordinator library. The scoopfollow run continued from scoop9 with 36 hits. The full21 run had three hits. Offline replay fixes the actual inputs to proof propagation.

```sh
while read -r run side engine slots threads root; do
    gzip -dc "$p/data/$run/keys.gz" >jobs
    ./proof --run "trial-$run" --targets jobs --engine "$engine" \
        --slots "$slots" --threads "$threads" "$side" "$root"
done <"$p/runs"
```

To repeat one pilot on each of four workers, set rank to 0 through 3, owner to the resident service directory and dest to a fresh directory. Set LEAF_INDEX and LEAF_SHARDS as in the week deployment. Choose raw, short or bounded for RECOVERY_POLICY. The default campaign runs until its deadline or a STOP file appears in the work directory. Resume by preserving the directory and using the same rank after clearing that file.

```sh
bash "$p/prepare.sh" "$w" "$dest" "$rank"
RECOVERY_POLICY=bounded MAX_CYCLES=1 STEPS=1 SLICE_SECONDS=12 \
    bash "$p/campaign.sh" "$w" "$owner" "$dest" "$rank" "$(($(date +%s)+200))"
bash "$p/sample.sh" >samples
```

The [trial files](pilot3/) include probe histories, per-probe traces, gzip-compressed proofs and a tally per target. The first four fields are the target and counts after CPU, resident GPU and recovery. The remaining fields use the cut summary format. In [data](data/), each cut summary records jobs, expansions, complete roots, certified descendants, pending paths, rejections, buffer overflows, proof nodes and three GPU times in microseconds for search, ordinary export and extended export. Time files hold elapsed, user and system seconds and maximum host RSS in KiB. Cluster metrics record rank, uncached targets, CPU solves and milliseconds, GPU solves and milliseconds and worker wall milliseconds. The archived resident GPU times stop after the client’s own two replays. The current driver also times the controller-side worker recheck. The cluster wall columns exclude transport and final composition.
