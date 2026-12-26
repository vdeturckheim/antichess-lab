# Swiss continuation after 10...Ba6

This report describes independently verified results from this campaign. No priority claim. The objective is a White win on the Swiss path

    1.c4 b5 2.cxb5 e6 3.Nc3 d5 4.Nxd5 Qxd5 5.Qc2 Qxd2
    6.Kxd2 Ne7 7.Qxc7 Nd7 8.Qxa7 Rxa7 9.b4 Rxa2 10.Rxa2 Ba6 11.bxa6

The individual positions below inherit that full move history for locating the board. Standalone replays start at their own FEN with its halfmove clock. Parent composition requires a fresh replay.

The [archive](ba6/) contains **18,401 independently replayed path certificates**, 17,987 for White and 414 for Black, through cGraph116 and cBlack17. The associated measurements cover 4,229 harvest trials and 645 ordinary trials. Their reported search expansions sum to 133,465,971,236. Concurrent worker durations add to about 20.18 worker-hours, with largest recorded process RSS 9,313,216 KiB. That sum includes overlapping work, and the RSS measures a single process. Pool construction, scheduling between trials and final bundle replay are outside this measurement. These CPU trials provide no CPU versus CUDA speed comparison.

The [opposite-bishop result](OPPOSITE.md) extends the two one-sided checks below to families of positions. It has a standalone checker with no external data dependency.

## First continuation

The earlier proof against 11...f6 uses 12.Kc3. A new composite wins after 11...Rg8 with 12.Kc2. Its 86 source strategies merge to 401,081 distinct states with 166,085 White choices, height 120 and at most 53 consecutive reversible plies. The unrolled strategy has 1,057,662,117 nodes. Child strategies can shrink during composition. Against 12...Nc5 alone the standalone construction had 1,081,473,409 expanded nodes. The other critical route after 12...Rh8 13.Bxh6 gxh6 14.Nh3 was 14...f5 15.e4 fxe4. Harvest wave H34 solved that continuation.

## Search

Native DFPN retained solved grandchildren from capped searches. A missing parent does not invalidate a successfully replayed child. Independently verified White strategies from earlier trials produced an immutable indexed pool. Its 2,309 input streams covered 1,299,208 distinct states. Indexing retained 1,017,625 occupied hash slots, with full board comparisons. Reusing a fragment does not dispense with checking for repetition, clocks or legality when joining.

A controlled ablation paired H18 rows 9 and 16 with H26 rows 1 and 2 at 212M slots, 22 bits, order 593, discount 1 and slack 1. With reuse, the first solved at 15,180,020 slots. Without reuse it remained incomplete at 212M slots. Both runs closed the second position. These two nested positions were selected after seeing reuse succeed. They show that reuse can help in this case, with strong selection bias. They cannot estimate general speedup. Total times cover search, serializing and checking retained certificates and worker shell work but exclude pool construction. Concurrent work varied.

Two 5v2 probes to the [antichess tablebase](https://tablebase.lichess.ovh/antichess) returned unknown. No tablebase value was used to accept a certificate.

## A one-sided result

After 11...Rg8 12.Kd1 Nc5 13.bxc5 Kd7 14.Bxh6 gxh6 15.Rb2, **White cannot force a win**. Black chooses 15...Rxg2 16.Bxg2 Nd5 17.Bxd5 Bxc5 18.Bxe6 Bxf2. White can choose 19.Bxf7 Bxg1 20.Rxg1 h5, which has a six-node Black win, or 19.Bxd7 Bxg1 20.Rxg1 f5. This bound allows either a draw or a Black win. The witness is a small game-specific decision procedure in `lock.cpp`.

    8/3B3p/P6p/5p2/8/8/1R2P2P/3K2R1 w - f6 0 21

The code uses the independent array move generator. White tries every legal move. Black can select a reply. At promotion Black prefers a bishop on g1 or a rook when capturing on f1. After 20...f5 the 10-ply prefix includes 1,385 interior nodes. Two leaves replay a 129-node Black win after rook promotion. Another 1,202 leaves admit the following obstruction.

* Black has only a dark-squared bishop. White has a light-squared bishop and at most six units in total. Any remaining White pawns are on separate files from a, e, h.
* Capturing Black's last piece gives Black the win. Until then White pawns stay on their own files or promote. Black can never capture the light bishop. Thus a White win would require stalemate.
* For White to have no legal moves, every adjacent diagonal from the light bishop must hold another White piece. Recursively fill each required square with an overapproximation of possible blockers. A knight requires its jumps occupied, a bishop its adjacent diagonals occupied and a rook its adjacent orthogonal squares occupied. The rook constraints also suffice as necessary conditions for a king or queen. A pawn must have its step blocked by a White piece or the lone dark bishop. Ignoring pawn captures and the second step only enlarges this set of candidate locks.
* Enumerating all 32 light-bishop squares and these forced occupancies visits 357 partial configurations and finds zero candidates. Additional pieces outside the closure cannot free a required neighbor. The material and file conditions are checked at every obstruction leaf. The invariant also covers later promotions. Repetitions and move limits only introduce further ways to draw.

### Another obstruction on the 11...g5 branch

After 11...g5 12.f4 gxf4 13.e3 fxe3 14.Kxe3 e5 15.Kd2 e4 16.Rc2 Nc5 17.bxc5 Bg7 18.Rc3 Bxc3 19.Kxc3 e3 20.Bxe3 h6 21.Bxh6 Rxh6 22.a7 Rxh2 23.Rxh2 Ng8 24.Nh3 Ke7 25.Kd4 f5 26.g4 fxg4, **White cannot force a win**. All 31 White moves here have been covered. Black wins against 29 through the short strategies in cBlack11. The last two moves, 27.Ng5 and 27.Ng1, both allow 27...Nh6 28.Rxh6 Kf6 29.Rxf6 g3, with both White captures forced. With the knight on g5 the resulting position is

    8/P7/5R2/2P3N1/3K4/6p1/8/5B2 w - - 0 30

This was cGraph84 row 4. A 240M-slot White search left three continuations open. Testing all 39 White moves left five unanswered by Black proof search. These were 30.Be2, 30.Bd3, 30.Bc4, 30.Bb5 and 30.Ba6. In each case Black plays 30...g2, threatening bishop promotion on g1. Returning to f1 lets the pawn take on f1 and forces White to take the promoted piece.

The two checks after 29...g3 in `lock.cpp` use no external proof stream. For the knight on g5 the checker tests all 39 choices and up to five further plies against promotion policy as above. The same stalemate test, now with White pawns on a and c, visits 449 partial configurations and finds zero candidates. The search below the 39 choices visits 309 interior nodes and 199 obstruction leaves. With the knight on g1 it tests 36 choices and visits 124 interior nodes and 34 obstruction leaves. These are visit counts and can include transpositions. Neither this result nor the earlier obstruction classifies its position as drawn.

At move 26 this leaves **26.Ke4 as the only possible winning move**. The cBlack12 streams refute the 23 moves other than 26.g4 and 26.Ke4. This is a necessary condition. [Follow-up search](ke4/) independently verified that 26.Ke4 does win, establishing uniqueness. The starting FEN for this exclusion is

    6n1/P3k3/8/2P2p2/3K4/7N/6PR/5B2 w - f6 0 26

## Replay

On Linux, run from the repository root with the [first checkpoint's toolchain](README.md#replay). This example checks the small certificates used for the one-sided bounds and enumerates their geometric obstructions. The full checker command below then replays all path certificates.

```bash
sample=build/knight/sample
mkdir -p "$sample"
c++ -std=c++23 -O3 bench/knight/lock.cpp -o "$sample/lock"
tar -xzf bench/knight/ba6/proofs.tar.gz -C "$sample" \
    bBlack4/1.dag bBlack5/1.dag cBlack11/{1..14}.dag \
    cBlack11/{16,17}.dag cBlack11/{19..31}.dag \
    cBlack12/{1..6}.dag cBlack12/{8..12}.dag cBlack12/{14..25}.dag
"$sample/lock" "$sample/bBlack4/1.dag" "$sample/bBlack5/1.dag" "$sample/cBlack11" "$sample/cBlack12"

# Full replay
bench/openhunt/build.sh
bench/knight/white-dag.sh
bench/knight/replay.sh bench/knight/ba6
```

The archive retains the smallest observed expanded-node count among the candidate streams offered to the packer for each exact UCI path. A single board may appear on distinct paths.

The `remaining` field counts missing children in retained plans. A zero there with zero verified children is inconclusive. A timeout never establishes a draw.

## Second continuation

The main follow-up was 11...g5 12.f4 gxf4 13.e3 fxe3 14.Kxe3. This is a candidate strategy. A complete White proof here still requires all Black moves. In particular the difficult branches 14...e5 and 14...Bg7 remain open in this search. No conclusion about the opening follows from these experiments.

* 14...f6 was independently replayed as a White win with 24,812,310 expanded nodes and 48,927 distinct positions, height 92 and longest quiet run 43.
* 14...Kd8 was independently replayed as a White win with 2,347,321,603 expanded nodes and 191,004 positions, height 106 and longest quiet run 53. A useful tactic arose after 15.a7 Nb8 16.axb8=N Kd7 17.Nxd7 Rg8 18.Nxf8 Rxg2 19.Nxh7 Rxg1 20.Rxg1 f6 21.Nxf6 Nd5 22.Nxd5 exd5. White has two bishops facing one black pawn. The hand-selected line 23.Bc4 dxc4 24.Ra7 c3 25.Bb2 cxb2 removes both bishops before 26.Rg3. The promotion is compulsory, and the verified strategy covers all five promotion pieces.
* 14...Ne5 was independently replayed as a White win with 15,060,632,075 expanded nodes and 36,849 positions, height 122 and longest quiet run 48. A separate subproof after 24.Bf8 Kxf8 had 3,266,515,333 expanded nodes. Direct DFPN started before any probe and expanded 98,814,861 nodes of search. A subsequent [Lichess antichess probe](https://tablebase.lichess.ovh/antichess?fen=5k2%2F8%2FP3p3%2F1P6%2F8%2F8%2FR7%2F6N1%20w%20-%20-%200%2025) reported White win, DTZ 1, for that six-man FEN. I used the reported 25.b6 and 25.a7 as additional test plans in cGraph54. All six replies to 25.a7 were independently verified at the chosen limit. The archive includes that direct cGraph52 proof. The final 14...Ne5 composition uses an alternative plan and includes no imported value.

After 14...e5 15.Kd2, the reply 15...Nc5 was independently closed in 1,470,421,506 expanded nodes, 42,340 distinct positions, height 112, and longest quiet run 48.

The first shallow sweep (cBlack1) tried all 78 move choices over the three positions after 11...g5, g6 and Kd8. It found 13, 11 and 12 Black wins respectively. A second pool of 3,997 previously verified strategies, frozen before processing these three cases in depth, supplied 1,685,336 occupied slots after indexing 2,146,094 distinct states. The search treated aliases as suggestions only. It independently replayed final compositions. The alias generator groups equal-depth prefixes with identical board, side and en passant field while disregarding the clock. This never certifies a win on its own.

Some Black trials were initially marked rejected because the wrapper required a nonempty file. An empty stream can be complete if Black never has to choose. All 34 such cases in cBlack5 passed the independent checker, each with either two or three nodes, zero Black choices, and one ply to terminal. The same wrapper rejected cBlack10 row 1, where 30.Bg2 blocks the lone pawn. Replay confirmed an immediate one-node Black stalemate win. Their original raw statuses remain unchanged. A failed attempt to prove White does not itself imply Black wins.

A separate rejected candidate, cBlack14 row 11, had no usable stream. It is excluded. Repeating that position at a different order, slack and capacity in cBlack16 produced a Black win, independently replayed with 1,916,388 expanded nodes, 42,197 distinct states, 20,349 choices, height 75 and longest quiet run 43. This was 26.Ke4 fxe4 27.g4 Kd7 28.c6 Kxc6 29.Bd3 exd3 along the line above.

## A controlled second pool comparison

After cGraph81, 15,608 previously verified input streams produced a third index with 4,436,066 distinct states and 3,485,300 occupied slots. On five positions after 14...Bg7 15.Ne2, the same 218M slots, 22 bits, order 9, discount 1 and slack 0 were run with the earlier pool (cGraph75) and this larger pool (cGraph87). Each paired row has identical starting moves. Neither run proved a parent. The total completed child proofs increased from 49 to 55 and remaining replies fell from 59 to 53. These are retained plan counts. This comparison measures the usefulness of information accumulated in related searches. Reuse included work done on these same problems between runs. It gives no unbiased estimate of search speed or opening difficulty.

On the alternative 12.e4 Nf5 13.exf5 Bxb4 14.fxe6 Bxd2, cBlack13 replayed Black wins against 15.Bxd2, 15.exd7 and 15.exf7. The only remaining chance for a White proof there is 15.Rxd2. None of those three results settles 12.e4.

## Fresh search

Follow [the initial search](README.md#fresh-search) through generating the first checkpoint with all earlier trial files. Use a clean tree for a fresh run, as workers resume from completed rows. These scripts require Bash, GCC with C++23 support, taskset and GNU time. The example uses four CPU workers. Allow 11 GiB per worker plus headroom for the OS and shared tables.

```bash
export CORES='0 1 2 3'
bench/knight/harvest-build.sh
bench/knight/ba6.sh
bench/knight/second.sh
bench/knight/share.sh 116
SECOND=1 bench/knight/checkpoint.sh
```

The output in `build/knight/second-checkpoint` includes both continuations. The initial 1,641 certificates remain in the separate [first checkpoint](results/). Overlapping trees and transpositions mean the counts cannot be added as independent research discoveries.
