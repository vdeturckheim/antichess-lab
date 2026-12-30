# An antichess strategy with one open position

After **1.c4 b5 2.cxb5 d6 3.b6 axb6** we have a candidate strategy for White. The following is the only path still open within it.

```
4.Qc2 Rxa2 5.Qxc7 Qxc7 6.Rxa2 Qxc1 7.Ra5 bxa5
8.g4 Bxg4 9.Kd1 Qxd2 10.Kxd2 Bxe2 11.Bxe2 Nc6
12.Na3 a4 13.Nf3 g5 14.Nxg5 h6 15.Nxf7 Kxf7 16.Ra1 d5
```

Every other legal Black reply along this line has a complete White winning tree. The 105 trees in `siblings.tsv.gz` contain 795,445 nodes in total. The position in `open.txt` has White to play at ply 32.

```
5bnr/4pk2/2n4p/3p4/p7/N7/1P1KBP1P/R7 w - - 0 17
```

A verified White win here would establish a White win against **3...axb6**. A draw or loss here would defeat this particular strategy. It would leave earlier White alternatives open. There is no result here for 3.b6 or 1.c4. One open position may dominate the entire cost of the search.

## Ruling out 17th moves

We verified Black wins against **17 of the 34 legal White moves** from the open position. The 5,973 nodes in `refuted.tsv.gz` include a 5,563-node proof beginning 17.Ra2 e5. Each key ends just after White's proposed move, with Black to play. These positive signs therefore mean wins for Black. The remaining candidates have no assigned outcome here. Two of them, 17.b3 and 17.b4, can transpose after 17...axb3, with the second capture en passant.

A [four-worker countersearch](duel/) tested 288 legal reply positions for the other 17 White candidates. Two apparently different remaining gaps after the b-pawn pushes reach the [same board](twin/), where 20 of 32 White moves now have checked Black wins.

## Audit and resume

Run from the repository root on Linux with Bash, gzip, awk and a C++23 compiler.

```sh
d=bench/deterministic/week/b6
bash "$d/verify.sh"
```

The script independently replays every certificate from the full opening history with the [square verifier](../../check.cpp) and a separate [bitboard parser](../shortcut/bits.cpp). The replays check forced captures, non-royal kings, all five promotions, en passant, legal coverage and conservative draw conditions. It then enumerates legal replies at all 13 Black turns from move 4 through move 16 and requires an exact match for every alternative to the open line.

Given a new one-row proof file under the exact key in `open.txt`, the optional form checks the new proof, joins the closed branches and verifies the complete strategy before writing a certificate for 3...axb6 to stdout.

```sh
bash "$d/verify.sh" gap-proof.tsv > complete.tsv
```

## Reproduce the selected searches

```sh
bash "$d/rerun.sh" build-b6
```

Use a fresh directory, about 3 GiB RAM and at least 1 GiB free disk. This regenerates the partial strategy locally with the [split solver](../shortcut/), checks its pieces, assembles the completed branches and compares the result byte for byte with the stored evidence.

The 97 jobs in `targets.tsv` record the full UCI history, slot cap, search profile and scale. In the measured run on a shared ARM host, two concurrent processes completed 876,595,369 expansions. The sum of individual search and extraction times in `attempts.csv` was 109.04 seconds. The script runs sequentially to bound memory. This figure excludes exploration, failed strategies, compilation, composition and final proof checks.

The separate 28 searches in `refutations.tsv` target Black. The script rebuilds their winning certificates and checks byte identity with the refutations book. Their cost is excluded from the White search measurements.

## Why the strategy changed

An earlier 13.Kc2 line left four deep obligations. The 13.Nf3 alternative initially looked expensive because 13...Nd4 also resisted direct search. After 14.Nxd4 e6 15.Nxe6 fxe6 16.b4 axb3 en passant 17.Rc1 e5, the engine preferred 18.Kd3. Testing every Black reply separately turned up 18.Ke3, with all 15 replies solvable at a cap of 4.85 million slots each. This closed 13...Nd4 and left 13...g5 as the only remaining reply along the selected strategy. The complete reply trees are the evidence for this choice. A high ratio of solved replies alone can still hide one decisive refutation.
