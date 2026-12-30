# Testing the two shortest routes to a 2.Qc2 certificate

**Neither route has a verdict.** In the most advanced line, Black can beat four of White’s five captures on move six. Two of White’s four captures on move seven still need an answer. We ruled out both [7...Qxa2](qxa2/) and [7...Qxd2](kd2/) after **7.Qxe8**. [7...Qxg2](last/) remains open. The seven unresolved second moves after 1...Nc6 are unchanged.

These tests extend the [two single-target plans](../FINISH.md). Start at **1.c4 Nc6 2.Qc2 f5 3.Qxf5 b5 4.Qxb5**. We generated legal continuations from the initial position. Every certificate must replay at its full history. Counts below apply to this set of certificates. They are lower bounds on what may be provable.

## The pawn on d6

**4...d6** forces 5.Qxc6. White has verified replies to 11 of the 22 legal Black moves. We explored **5...d5**, which offers the pawn to either the queen or the c-pawn.

| White decision | Black wins checked | Remaining White moves |
|---|---:|---|
| After 5...d5 | 4/5 | 6.cxd5 |
| After 6.cxd5 Qxd5 | 2/4 | 7.Qxc7, 7.Qxe8 |
| After 7.Qxc7 Qxa2 | 3/4 | 8.Rxa2 |
| After 7.Qxc7 Qxd2 | 5/6 | 8.Bxd2 |
| After 7.Qxc7 Qxg2 | 3/4 | 8.Qxc8 |
| After 7.Qxe8 Qxa2 | 3/4 | 8.Rxa2 |
| After 7.Qxe8 Qxd2 | 4/6 | 8.Nxd2, 8.Kxd2 |
| After 7.Qxe8 Qxg2 | 1/4 | 8.Bxg2, 8.Qxf8, 8.Qxc8 |

In particular, the 53,397-node certificate after **6.Qxd5** wins for Black. Black has to play 6...Qxd5, then White must take with the pawn. In the parallel line starting with **6.cxd5**, the queen is still on c6, so White can capture in four ways after 6...Qxd5. The two decisions on move seven both matter. For each of them, just one of Black’s three replies needs to work. After 7.Qxe8 two replies have been ruled out.

### A tempting line fails

After **7.Qxe8 Qxa2 8.Rxa2**, White beats **all 20 Black moves**. Our first follow-up covered 19 replies. For the last one, **8...Bh3**, [18.Nc3](nc3/) replaced the earlier plan and allowed us to assemble a verified strategy. The [first tests on 7...Qxd2 and 7...Qxg2](other/) left both open. The later [8.Kxd2 proof](kd2/) covers all 20 Black responses after 7...Qxd2. In particular 8...e5 loses to **9.Qxe5**, a checked [86,266-node strategy](later/e5.gz). The [8...g5 refutation](later/g5.gz) has 472,943 nodes. Both [the e5 search](e5/regenerate.sh) and [the g5 search](g5/regenerate.sh) reproduced the exact certificates in new runs. The first pass had only ten White wins including the bishop refutation. After 7.Qxe8 Qxd2 8.Kxd2 we verified White wins against 13 of 20 replies. The alternate 7.Qxc7 Qxa2 8.Rxa2 leaves a different board, where the same archive covers eight of 21 choices.

The [next experiment after 7.Qxc7 Qxa2 8.Rxa2](last/#parallel-test-on-the-other-seventh-move) raised White's coverage from eight to ten of the 21 Black replies. It added wins against 8...Kd7 and 8...Be6.

The move **8...Bd7** looked promising with four Black wins in five replies. **9.Qxe7 wins for White.** Taking the White queen with the bishop loses in a 28-node tree. Taking with the knight leads to 10.Rxa7 Rxa7 11.g4 Bxg4 12.Na3. The two capture orders 12...Bxe2 13.Nxe2 Rxa3 14.bxa3 and 12...Rxa3 13.bxa3 Bxe2 14.Nxe2 reach the same board. The [8,828-node tree](bd7.gz) covers both orders. [bishop.sh](bishop.sh) reproduces it byte for byte with shared CPU DFPN and legal composition.

### The other route

After **4...Nb4 5.Qxd7 Nxa2 6.Rxa2**, the three legal Black moves capture the queen with the bishop, king or queen. None has a complete strategy in this archive. Each forces 7.Rxa7. The search includes both the pawn and knight routes so that a change in priority can reuse the same book.

## What the four workers achieved

The [12 original batches](data/) contain 11,082 target requests including repeated histories and book hits. Together they supplied 5,789 checked trees. With the separate bishop refutation, assembly produced **5,806 distinct histories and 2,831,864 tree nodes**. There are 16 additional histories from composition. Counting every successful composition would include many already present in the inputs. The final direct retry used 92 million slots per engine on 13 selected positions and solved none.

The first three batches expand the two roots, remove subtrees with checked ancestors and deepen the gaps nearest to a parent. The fourth searches the continuations of the two missing White captures. The fifth through tenth follow groups of unresolved siblings, including one deliberately wider comparison. The last two test alternative Black moves. All searches use concurrent CPU and GPU on four occupied GB10 systems. Batch 12 targets White. The rest target Black. Either outcome counts only with a checked certificate.

Each numbered directory holds gzip-compressed requested histories, Zstandard-compressed proof rows, the slots and CPU threads per machine in `args`, and rank, uncached jobs, CPU proofs, CPU milliseconds, GPU proofs, GPU milliseconds and local worker milliseconds in `metrics`. Controller transfer and final composition are outside the worker clocks. Across runs we reused verified proofs. The hardware is shared with ongoing searches, so timings are descriptive.

### Following a White refutation attempt

After **7.Qxc7 Qxa2 8.Rxa2 Rb8 9.Qxa7 Rxb2 10.Rxb2 Bh3 11.gxh3**, White beats nine of 11 legal replies. Two remain, 11...Kd8 and 11...g6. The 96 checked strategies in [moves.gz](later/moves.gz) support this attempted line. Three [deeper targets](later/holes) lack verdicts. The zeros in this job file only mean missing evidence.

We searched 234 histories near the two gaps after ...Kd8 and 1,439 histories across both lines. That supplied 194 and 700 certificates respectively. Retrying ten specific positions at 80 million slots per engine solved none. All three deeper targets remained open. For those three trials use the key files in [later](later/) with `./proof`, the same root as below and the White objective. The names, slots and threads were kd8front (6,800,000 and five), deeperKd (3,800,000 and six) and kd10 (80,000,000 and three). [follow.sh](follow.sh) replays the full follow-up including those certificates, checking **6,808 distinct histories with 4,645,896 tree nodes** in total. Outcomes are relative to the mover and include strategies for both colors.

## Reproduction

Run on Linux from the repository root following the [week build](../../README.md). The offline tests require no GPU. Each new directory must be unused. For independent search, also configure the [cluster command](../../bridge/CLUSTER.md).

```sh
p=bench/deterministic/week/recovery/pawn
w=$PWD/build/cluster-bin
bash "$p/test.sh" "$w"
bash "$p/bishop.sh" "$w" "$PWD/build/bishop-test"
bash "$p/merge.sh" "$w" "$PWD/build/initial"
bash "$p/follow.sh" "$w" "$PWD/build/later"
cat build/later/coverage
```

The follow-up files include the additional White wins and a retry of 61 selected histories from the original campaigns with five CPU processes per machine and 39 million slots. That retry produced two certificates, one for each color. The [replay](merge.sh) also accepts additional gzip files of complete proof rows under the same two targets. Both CPU checkers must agree on every input before any duplicates are removed. The report exposes every legal child in `detail`. The question mark means unknown. If either target is proved, pass its generated history-named gzip file to [finish.sh](../finish.sh). Missing targets stay open.

```sh
q=xc2c4b8c6d1c2f7f5c2f5b7b5f5b5
for i in {1..12}; do
    side=black
    if [[ $i == 12 ]]; then side=white; fi
    read -r slots threads <"$p/data/$i/args"
    gzip -dc "$p/data/$i/keys.gz" >jobs
    ./proof --run "pawn-$i" --targets jobs --threads "$threads" \
        --slots "$slots" "$side" "$q"
done
```

For a new wave, pass a list of White-to-move histories to [advance.sh](advance.sh). It regenerates every legal child, skips decided parents, rejects a Black strategy if any White choice already refutes it and selects groups with at most the specified number of open replies. It expands those pivots two plies for the next worker batch. In the baseline example below the limit of one yields three pivots and 14 jobs. The scheduler is a heuristic. Proof composition always checks the full legal move set.

```sh
base=${q}d7d6b5c6d6d5c4d5d8d5
printf '%s\n' "$base"{c6e8,c6c7}d5a2a1a2 | "$w/check" --positions |
    "$w/expand" | cut -f1 | bash "$p/advance.sh" "$w" build/initial 1 build/plan
./proof --targets build/plan/jobs --run next-pawn black "$q"
```

[share.sh](share.sh) checks the report manifest and both replays before adding its rows to an existing local SQLite book. Pass the binary directory, the report directory and one or more absolute book paths. It checks database integrity before and after each transaction. The four running workers received the baseline independently. Book entries always need a fresh replay before use at a different history.

### Deploy focused searches

Use a separate work directory on each rank with the resident and CPU leaf services described in the [campaign guide](../README.md). Run the offline follow-up first. Set rank to 0 through 3, owner to the resident directory and end to the chosen Unix deadline. Each worker verifies a complete copy of the results in its own book. The new directory belongs to the local worker.

```sh
bash "$p/focus.sh" "$w" build/later "$dest" "$rank"
MIN_RAM_KB=44500000 MIN_FREE_KB=182000000 \
    bash "$p/../campaign.sh" "$w" "$owner" "$dest" "$rank" "$end"
```

Ranks A and C started on the last two replies after 7.Qxe8 Qxa2 8.Rxa2. Rank B first replays 8...e5 from the book as a control, then takes the missing bishop capture after 7.Qxc7 Qxd2. Rank D rotates three Black moves after 7.Qxc7 Qxa2 8.Rxa2. The live trial started with the 6,806-history snapshot and subsequently imported 8...e5 and 8...g5 on all four workers. The control hit on B needed zero additional DFPN steps. A STOP file in the work directory pauses the supervisor at an attempt boundary. Preserve that directory and resume with the same rank. Additional campaign verdicts may be appended to the input list for `merge.sh` after the same follow-up files.

## Earlier attempt with 18.Rg1

Starting from **7.Qxe8 Qxa2**, replay 8.Rxa2 and the 19 complete answers above. On 8...Bh3 the [additional 38 trees](nonh5.gz) and a [compact proof after 18...Nh4](nh4/) cover the side branches of one proposed White strategy. The latter stores 824 White choices, enough to regenerate 16,667,631 visits. Its remaining gap is **18...h5**. The [complete proof](qxa2/) below uses a different move on turn 18. This is a statement about a particular choice of White moves. It gives no estimate for the time left to solve the opening.

```sh
bin=$PWD/build/white-dag
bash "$p/nh4/build.sh" "$w" "$bin"
bash "$p/nh4/test.sh" "$bin"
bash "$p/connect.sh" "$w" "$bin" build/later build/connected
cat build/connected/status build/connected/open
```

[connect.sh](connect.sh) checks each source independently, constructs the graph and lists missing histories. The baseline reports a single gap among 143,879 graph states. An open graph produces no final certificate. To supply new evidence append one or more pairs of manifest and DAG directory paths. Each manifest must contain full histories under the gap with a second field of 1. Use `--strict` before the binary paths to require a complete result. The incomplete baseline exits 3 in this mode. Only a final replay with both implementations can produce `WHITE_WIN`. This test is retained for research into the discarded line.
