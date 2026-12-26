# Three ways to test a White win after 11...Kd8

**1.c4 campaign · 26 December 2026** • [Proof index](../proving-c4/) • [Previous checkpoint](c4-campaign.md)

In the same antichess position, we obtained three different answers. After **12.Kc2**, Black can force a win. After **12.e4**, Black can at least draw. After **12.Kd1**, White has strategies against 20 of 22 replies in the campaign. The other two replies remain open. The first result uses terminal play throughout. The second and parts of the third depend on the specified public endgame tables.

## 1. Where the question arises

Follow 1.c4 b5 2.cxb5 e6 3.Nc3 d5 4.Nxd5 Qxd5 5.Qc2 Qxd2 6.Kxd2 Ne7 7.Qxc7 Nbd7 8.Qxa7 Rxa7 9.b4 Rxa2 10.Rxa2 Ba6 11.bxa6.

At this point Black chooses. White has covered 19 of 20 replies in the [campaign](../proving-c4/). Three illustrate how different the work behind a single tick can be.

| Black move | White strategy | What was checked |
|---|---|---|
| 11...g5 | [12.e4](../proving-c4/e4win/) | All 21 defenses, four using table values. |
| 11...g6 | [12.e4](../proving-c4/g6/) | All 20 defenses. A separate [move-order shortcut](../proving-c4/shortcuts/) only covers one response to 12.e3. |
| 11...f5 | [12.a7](../proving-c4/f5/) | All 19 defenses. After 12...f4 13.a8=K all 20 further replies are covered. |

The outstanding defense is **11...Kd8**. A king can move into attack, be offered for capture and be created by promotion. The usual check and checkmate tests would invalidate this experiment.

## 2. A win, a lower bound and an open strategy

**12.Kc2 g5** gives Black a [finite winning strategy](../proving-c4/kd8/kc2/) with 2,688 distinct states and a maximum depth of 24 plies. The checker starts with two quiet plies on the clock. No table probes are needed.

**12.e4 Nc5** gives Black a [nonloss certificate](../proving-c4/kd8/e4/). The key reduction is 13.bxc5 Nf5 14.exf5 Bxc5 15.fxe6 Bxf2 16.exf7 Bxg1 17.Rxg1 Rg8. Each White move through 17.Rxg1 is forced. At move 18 White may capture on g8 with any of five promotions. A single attractive variation through that choice would be insufficient. The verifier checks all five, including 18.fxg8=N Ke7 19.Nxe7 h5 and all 31 White replies there.

The proof visits 2,539,099 states. At the table boundary, 124,484 positions are wins for Black and 121,428 are draws. Those counts carry no probabilities. The strategy guarantees Black at least a draw. A separate White guarantee would be necessary to establish an exact draw.

**12.Kd1** leaves Black 22 moves. A small change in move order can make branches share an entire continuation.

```mermaid
flowchart LR
  W["12.Kd1"] --> A["12...Nc5 13.bxc5"]
  W --> B["12...g5 13.Bxg5"]
  A --> C["13...g5 14.Bxg5"]
  B --> D["13...Nc5 14.bxc5"]
  C --> E["14...Bg7"]
  D --> E
  E --> F["15.Bxe7 Kxe7"]
  A --> G["13...Kd7 • White win"]
  W --> H["12...Kc7 13.Bg5 • White win"]
  classDef won fill:#d9f4e6,stroke:#18785a,color:#163849
  class G,H won
```

*Selected branches.* Both routes to 14...Bg7 end with the same board, turn and clock. The preceding White capture reset the clock in both lines. The [shared target](../bench/fairy/gaps.txt) occurs in rows 2 and 9. It remains unresolved. Other moves, suppressed in the diagram, still count. The [13...Kd7 certificate](../proving-c4/kd8/conditional/) alone needs 380,077 states.

## 3. Closing 12...Kc7

![After 13.Bg5 the White bishop stands on g5, the White king on d1 and the Black king on c7.](figures/kd1.svg)

The [13.Bg5 strategy](../proving-c4/kd8/kc7/) accounts for every Black reply. Its 419,260 stored White choices form part of a graph with 905,383 distinct states. Repeating shared continuations at every occurrence gives 40,525,568,848 tree nodes. That number describes the unfolded strategy up to the table boundary. It measures neither search work nor the distance to victory.

The independent move comparison examined 6,513,510 legal move entries. The longest path to a terminal or table was 142 plies, with at most 48 consecutive quiet plies. Each of 16,740 distinct table entries was probed at clock zero and had to be a strict White win. [Replay counts](../proving-c4/kd8/kc7/results.csv) and [file checksums](../proving-c4/kd8/kc7/SHA256SUMS) accompany the certificate.

## 4. What remains

After 12.Kd1 the two unresolved defenses are **12...Nc5 and 12...g5**. There is no reliable conversion from the fraction of replies covered into time remaining. Even a full win after 11...Kd8 would cover just one defense inside the longer line. At the root, [four of twenty](../bench/c4root/plus/) Black replies to 1.c4 have White wins in this project. We make no claim of historical priority.

Run from the repository root. The first two checks need no tables. The remaining scripts accept an absolute directory of cached tables via `ANTICHESS_TABLES`. Without it they download large temporary datasets. Consult each manifest first.

```bash
bash proving-c4/kd8/kc2/verify.sh
bash proving-c4/kd8/kc7/cross-check.sh
for branch in e4 conditional kc7; do
  bash "proving-c4/kd8/$branch/verify.sh"
done
```
