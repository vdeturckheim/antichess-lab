# Testing all six continuations after 12.Kxd2

In the [queen sacrifice line](../README.md), **1.c4 b5 2.cxb5 d6 3.g4 Bxg4 4.Qc2 Bxe2 5.Kxe2 Nd7 6.Qxc7 Qxc7 7.a4 Qxc1 8.b6 Qxb2 9.bxa7 Rxa7 10.Ra2 Rxa4 11.Rxa4 Qxd2 12.Kxd2**, eleven Black moves have checked White wins. This experiment studies the other six. **All six remain undecided at move 12.** The results below rule out three White plans, verify a shared strategy in two move orders and narrow the search after 12...e5.

## A counterexample to counting favorable replies

After **12...Kd8 13.Nf3** we can prove White wins against **18 of 19** Black moves. Black wins by playing **13...g5**. White must play 14.Nxg5. The certificate continues 14...h5 15.Nxf7 d5 16.Nxd8 e6 and handles every subsequent legal White choice. The [19 checked results](counters/all.tsv) include both signs. The ...Nb8 win for White was borrowed from 12...Nb8 13.Nf3 Kd8 and replayed from the initial board in the new order.

Two other 13.Nf3 attempts fail. After **12...e5**, 13...e4 wins for Black. After **12...g5**, each of 13...h5, 13...Kd8 and 13...Bg7 wins for Black. The five strategies are checked separately, then composed into [three wins for Black](counters/f3.tsv) at the White move. A different White move is still allowed in each position.

## Searching all White moves for Black counters

We expanded every White move and every legal Black response after 12...e5, ...Kd8 and ...g5. The [1,969 native CPU runs](counters/search.zst) used 212,000 slots each, profile 16, scale 4, White objective. The screen produced 757 White wins and 95 Black wins with independently replayed trees. The other 1,117 histories carry no verdict from this run. These outcomes overlap the 13.Nf3 examples above.

| Black move | White moves | White moves refuted by the screen | Additional Black wins | White moves still to check for a Black win |
|---|---:|---:|---:|---:|
| 12...e5 | 38 | 28 | 1 | 9 |
| 12...Kd8 | 38 | 13 | 0 | 25 |
| 12...g5 | 38 | 12 | 0 | 26 |

The [additional win](counters/rh4.tsv) is **12...e5 13.Rh4 Ndf6**. A table-guided search proposed a line in 111,172 slots, profile 14, scale 4, with a 15.2 million slot limit. Completing the strategy took 3,706,499 calls. After composition at 13.Rh4, both DAG checkers report 1,898,716 states and 234,692,695,906,600 visits if expanded as a tree. Neither replay reads tablebases.

The first nine keys in [bypass](counters/bypass) give the remaining choices after ...e5. Eight are rook moves (Ra1, Ra2, Ra3, Ra7, Rd4, Re4, Rf4, Rg4) and the ninth is f4. Only three require a single immediate Black reply, namely 13.Rd4 exd4, 13.Rf4 exf4 and 13.f4 exf4. Resolving all nine in Black's favor would refute the choice 12.Kxd2. Finding one White win would settle the ...e5 reply for White.

## Three live White plans

These counts refer to legal replies at each indicated position. The rows are nested. Separate choices by White cannot pool their coverage.

| Chosen continuation | White wins | Remaining Black replies |
|---|---:|---|
| 12...Nb8 13.Nf3 | 15/16 | g5 |
| 13...g5 14.Nxg5 | 15/16 | h6 |
| 14...h6 15.Nxf7 Kxf7 16.Rg1 | 9/15 | Na6, Nd7, d5, e5, Bg7, Rh7 |
| 12...e6 13.Nf3 | 18/19 | g5 |
| 13...g5 14.Nxg5 | 18/19 | h6 |
| 14...h6 15.Nxe6 fxe6 16.Nc3 | 13/16 | Nb8, Ke7, e5 |
| 14...h6 15.Nxf7 Kxf7 16.Rg1 | 12/18 | Nb6, Nc5, Ndf6, e5, Bg7, Rh7 |
| 12...g6 13.Be2 | 17/18 | g5 |
| 12...g6 13.Nf3 | 17/18 | g5 |
| 13...g5 14.Nxg5 | 14/17 | Nb6, Nc5, h6 |

The [verified reply counts](coverage.tsv) and [missing histories](open) use the full prefix for each position. Against 12...Nb8 13.Nf3 the new victories cover ...Na6, ...Kd7 and ...Kd8, adding three to the [previous twelve](../follow.tsv). After either king move, the hard line went **14.Rg1 g6 15.Rxg6 fxg6 16.h4 g5 17.hxg5 Nf6 18.gxf6 exf6 19.Ng5 fxg5**.

The last ...Nb8 line and the ...e6 line with 15.Nxf7 share a verified continuation. After **12...Nb8 13.Nf3 g5 14.Nxg5 h6 15.Nxf7 Kxf7 16.Rg1 e6**, the same board can arise by swapping ...Nb8 and ...e6. Their halfmove clocks are different. Both histories pass both verifiers. A further reuse occurs after **17.Rxg8 Kxg8 18.Nc3 e5 19.Bxa6 Nxa6 20.Rxa6 Bg7 21.Rxd6 Bf6 22.Rxf6**. Both 22...Kg7 23.Rxh6 Kxh6 and 22...Kh7 23.Rxh6 Kxh6 admit the same 60,654-state White strategy. The [assembled result](results.tsv) above 17.Rxg8 covers 69,217 states and 22,668,894,315 expanded visits.

## Reproduce on Linux

Run from the repository root with Bash, zstd and the [week build dependencies](../../../../../../../build.sh).

```bash
week=bench/deterministic/week
d=$week/calibration-comparison/deep/extension/remaining/queen/king/next
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$d/replay.sh" "$t/bin" "$t/audit"
bash "$d/regenerate.sh" "$t/bin" "$t/selected"
bash "$d/counters/regenerate.sh" "$t/bin" "$t/screen"
```

Replay verifies all published certificates, reconstructs both shared DAGs, checks the black counter after 13.Rh4 and enumerates the denominators. The two optional regeneration scripts rerun 154 selected successful CPU searches for [base](base.tsv) and the full 1,969-position screen. Both matched the stored trees byte for byte. The screen consumed 237,722,177 expansions and 45.65 summed search seconds on a shared worker. These timings exclude verification and do not measure CPU versus GPU performance.

The [other trees](extra.tsv) and [assembly inputs](sibs.tsv) are replay fixtures. The 13.Nf3 pilot used the resident CUDA scout with counter128 and 2.2 million slots, then CPU retries at 11.9 million slots and one 86.5 million slot cap for 13...Ne5 after ...Kd8. See [GPU records](counters/gpu.tsv), [CPU retries](counters/cpu) and [last retry](counters/retry). These are discovery records. Only a certificate that replays in both engines contributes a sign. The [White](pilot.tsv) and [Black](counters/pilot.tsv) policy logs record the proposal stages. Those searches used guidance through five pieces. No downloaded tables are included. The optional CPU regeneration scripts do not repeat the GPU and table-guided searches.
