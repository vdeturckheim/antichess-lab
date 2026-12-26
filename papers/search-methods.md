# Which proof jobs should we run next?

**Methods note, 25 December 2026.** In antichess, two promotions can produce different pieces and still require exactly the same search one ply later. A forced capture removes the difference. This gives us a cheap, testable way to reduce work on the [1.c4 frontier](c4-campaign.md) while preserving all five promotion choices. The harder scheduling problem is deciding which unresolved branches can change the opening result.

## Evidence for scheduling by proof obligations

A win for the chosen color needs one legal winning move at each OR node and a winning continuation against **every** move at each AND node. Workers should therefore report which parents a verified continuation completes. Counting tasks gives a different answer.

* In the [1.e4 width sweep](../bench/results/profile/latency.csv), the 4,096-lane implementation expanded 173,847 states against 10,092 for CPU DFPN. Its roughly twofold throughput advantage left it 8.55 times slower on latency. In the [446-child experiment](architectures.md), weighted CPU search with the GPU assignment omitted retained all 143 successes. Any routing experiment needs this control.
* The [1.c4 campaign](c4-campaign.md) has multiple kinds of unfinished work. A verified White strategy against 11...g5 can advance the 5...Qxd2 line. Expanding a known six-man table entry to a terminal strategy reduces reliance on table data, even if it changes no opening verdict. Report these in separate columns.
* [Watkins (2016)](https://magma.maths.usyd.edu.au/~watkins/LOSING_CHESS/ICGA2016.pdf) describes using selected six-piece classes to guide a difficult branch and finding a win via a low-ranked move. In [our promotion study](../proving-c4/rc1/promotions/), a strategy for all four usual promotions would still have missed the king promotion. Quiet alternatives and promotions deserve a separate search budget.

## What transfers from the literature?

| Primary work | Mechanism | Testable adaptation |
|---|---|---|
| [Kishimoto, AAAI 2010](https://ojs.aaai.org/index.php/AAAI/article/download/7534/7395) | Cycles, underestimated costs and double counting in DFPN on graphs require distinct treatments. | Change sibling costs for scheduling only. Establish the proposition by replay, with an explicit cycle check. |
| [Kaneko, AAAI 2010](https://ojs.aaai.org/index.php/AAAI/article/download/7551/7412) and [Pawlewicz & Hayward, 2014](https://doi.org/10.1007/978-3-319-09165-5_12) | Virtual proof numbers steer threads away from contention. Shared-memory scheduling can use proof and disproof thresholds even under table pressure. | Compare short exclusive leases against virtual costs for workers descending from one root. Never let a lease update a solved flag. |
| [Game Solving with Online Fine-Tuning, NeurIPS 2023, §3.3](https://proceedings.neurips.cc/paper_files/paper/2023/file/b663eb1512ce6c268e3e56f34c6d2959-Paper-Conference.pdf) | A manager expands OR decisions and can send selected AND jobs to workers. The policy learned from play may undersample defenses a proof requires. | Test the assignment rule without training first. Allocate one queue to the last missing defense of promising strategies and another to attempts to refute them. |
| [Lin et al., 2025](https://arxiv.org/abs/2510.00689) | Repeatedly reducing the region required by a Killall-Go strategy improves its opportunities for reuse. | Use similar-looking positions to propose moves only. A distant antichess piece can supply a mandatory capture and invalidate an otherwise identical local line. Replay from the full board. |
| [Čížek, Balko & Schmid, AAAI 2026, pp. 5–6](https://arxiv.org/pdf/2511.10339) | Two levels of search, asynchronous jobs, updates to the manager and sharing solved positions yielded 332.9× on 1,024 CPU cores in Sprouts. | Keep a small opening graph on a coordinator and share completed strategies across local DFPN workers. Sprouts' impartial-game decomposition and measured scaling provide no quantitative forecast for antichess or GPUs. |

## A controlled test on six-piece obligations

We used the first 64 [frontier FENs](../bench/c4gpu/leaves/sample.txt), a sorted convenience sample from the same 5,792 obligations as the [CUDA experiment](../bench/c4gpu/leaves/). All tasks ask for a Black win, including those where White moves first. A successful run requires a separately invoked [array-board replay](../bench/hard-search/check-dag.cpp). It checks legal moves, all White defenses, terminal conditions, clocks and cycles. No imported strategy, table probe or wall-clock timeout was used.

The [native search](../bench/hard-search/discount.cpp) uses the largest sibling cost plus the remaining sum divided by *k* and rounded up. For *k* = 1 this is the ordinary sum. Each of three move orders ran with *k* = 1, 2 and 4, rotating their execution order within each block. We gave each process 1.5 million node slots and the same depth limits. The experiment used one low-priority CPU thread on a GB10 alongside ongoing work. Slot consumption and verified coverage are interpretable here. Wall time and energy comparisons would require isolated hardware.

### Result 1. Changing the discount left coverage unchanged

All nine configurations proved the same **49 of 64**. The 15 unresolved IDs were 16, 17, 19, 20, 23, 42, 44, 46, 48, 50, 58, 59, 60, 61 and 62. The 35 archived GPU successes all fall within the 49. That is set containment on this sample. The resource limits and execution conditions differed, so the comparison cannot establish relative speed.

| *k* | Verified trials | Slots used | Expansions | Slots in redundant jobs |
|---:|---:|---:|---:|---:|
| 1 | 147/192 | 84,846,463 | 53,419,584 | 30,407,272 |
| 2 | 147/192 | 89,838,074 | 55,926,092 | 33,951,400 |
| 4 | 147/192 | 87,581,980 | 54,651,627 | 30,800,776 |

Each row sums three move orders. Reporting the 576 trials as independent samples would overstate the evidence. Even the 64 FENs contain closely related promotion families.

### Result 2. Combine the budgets of provably identical jobs

For every input, follow the only legal move while it is a capture onto an occupied square. Stop at the first choice, quiet move, en passant or terminal. Group by exact resulting piece array, side and en passant state. Each traversed edge removes a piece and resets the halfmove counter. Here every input has a fresh counter. Save the original path so every successful representative can be checked from **each original FEN**. The same transformation does not justify ignoring quiet histories.

On all 5,792 inputs, this leaves **5,675 distinct jobs**. There are 5,600 singletons, 53 pairs, 11 triples, two groups of four and nine groups of five. Just 117 jobs disappear (2.02%). In the 64-position sample, three groups of five eliminate twelve copies. Those copies account for 35–38% of slots at the tested limits. All 108 matched duplicate runs had the same slot use and expansion count as their corresponding representative. The 72 successes had byte-identical choice streams, all independently replayed against the sibling FEN. The other 36 reached the budget without proof.

```mermaid
flowchart LR
 B["Bishop on g8"] --> R["Black must play d8g8"]
 K["King on g8"] --> R
 N["Knight on g8"] --> R
 Q["Queen on g8"] --> R
 T["Rook on g8"] --> R
 R --> P["One position after capture"]
 P --> V["Replay from each of five roots"]
```

*The five promotions differ for one ply. The compulsory capture removes the promoted piece and resets the clock.*

Consider IDs 42, 44, 46, 48 and 50. Their White piece on g8 can be a bishop, king, knight, queen or rook. Black must play **d8g8** in all five. Each separate attempt exhausted 1.5 million slots. We then gave the representative ID 42 the same aggregate allowance of 7.5 million slots in one process. This follow-up was chosen after inspecting the failures.

| Move order | Slots to proof, *k* = 1 | *k* = 2 | *k* = 4 |
|---:|---:|---:|---:|
| 58 | 4,274,598 | 3,519,899 | 4,175,715 |
| 89 | 2,497,541 | 6,180,325 | 3,702,581 |
| 120 | 3,384,875 | 3,117,067 | 3,483,274 |

All nine searches succeeded. All **45 replays** from the five original roots passed. With move order 89 and *k* = 1, one strategy had 778 choices over 1,310 states, representing 653,375 tree nodes. The proof reached 54 plies with a maximum quiet span of 39. The same budget shift raises coverage to **54/64**. These five wins were also found elsewhere in the ongoing campaign. We make no novelty claim.

Under a policy that keeps one search per group, gives ID 42 the larger budget and leaves other representatives at their original limit, recombining these measured runs gives 60,096,205, 64,203,965 and 63,642,774 slots respectively. That is 27–29% fewer slots than the baseline across the same three move orders, with five more wins per order. This accounting excludes grouping, replay and queue overhead. Peak slot allowance per worker increased fivefold, so a memory-limited coordinator must reduce concurrency. The result supports trying grouped jobs when resources permit. The sample contains far more duplication than the full frontier.

## Next experiments, in priority order

1. **Reallocate before launching.** Register distinct successor boards with a list of parents. Compare equal independent caps, a larger cap on one representative and the same aggregate cap split across randomized searches on that representative. Include a larger-cap control without grouping. Match peak memory, total hardware and elapsed deadline. Stratify results by promotion family. Hold out the other 5,728 FENs and avoid mixing the same successor family across development and evaluation. Expect smaller gains in the full queue.
2. **Schedule the last defense and seek a counterexample concurrently.** At 11...g5, maintain one proof graph per candidate White strategy. Send the least explored Black defense to a countersearch worker while other workers prove the remaining continuations. A verified refutation retires the candidate. A timeout only expires the lease. Compare a FIFO queue, exclusive leases and virtual proof numbers using the same initial proofs and fixed seeds. Measure verified parent closures, duplicate expansions, abandoned work and time to the first independently replayed parent.
3. **Measure the marginal value of CUDA.** Freeze the seed archive, remove any strategy that already includes an evaluation root and record its digest. Run CPU alone, CPU with a fixed subset withheld, the identical withheld subset on CUDA alone, and both simultaneously. Separately toggle GPU memo reuse and narrowing. Record the union and both set differences, then rerun the parent verifier. Report elapsed time through replay, peak unified memory and integrated power under the same workload. A GPU that accelerates removal of table dependencies may be useful even if it never finds a unique opening proof.

Keep terminal proofs, proofs conditional on trusted table entries, and heuristic results separate. Never reuse a position merely by material signature, omit an opponent reply or convert a timeout into a draw.

## Reproduction

Run the following Bash commands at the repository root. These regenerate the ordered task list, whose SHA-256 is `d715085bc4b15213c28c77cb4832b2ed309e222c3b91e78a38d7981bfde5dc9a`.

```bash
awk -F'\t' '$1=="mustwin"&&!seen[$2]++{print ++n,$2}' \
  proving-c4/rc1/{e5/ba4,h5/rc8,h4}/frontier.tsv >tasks
head -64 tasks | cmp - bench/c4gpu/leaves/sample.txt
```

For the grouping audit, save this as `collapse.cpp`, compile with `c++ -I. -O2 -std=c++23 collapse.cpp -o collapse` and run `./collapse <tasks >classes`. Each record gives the input ID, first equivalent ID, number of forced plies and Black prefix. The sample's representatives are 42, 43 and 52 for the three repeated families.

```cpp
#include "src/fen.hpp"
#include <iostream>
#include <map>
using namespace anti;
int main() {
  static_assert(sizeof(Position)==66);
  std::map<std::string, int> leader;
  int id;
  std::string fen;
  while (std::cin >> id && std::getline(std::cin,fen)) {
    auto p=parse(fen);
    int n=0;
    std::string prefix;
    for (;;) {
      auto moves=legal(p);
      if (moves.count!=1) break;
      auto m=moves.items[0];
      if (!p.squares[m.to]) break;
      if (p.side) {
        prefix+=char('a'+m.from%8);
        prefix+=char('1'+m.from/8);
        prefix+=char('a'+m.to%8);
        prefix+=char('1'+m.to/8);
        if(m.promotion)prefix+=" pnbrqk"[m.promotion];
        prefix+=',';
      }
      p=play(p,m);
      ++n;
    }
    std::string key(reinterpret_cast<const char*>(&p),sizeof p);
    auto [i, fresh]=leader.emplace(key,id);
    std::cout<<id<<' '<<i->second<<' '<<n<<' '<<prefix<<'\n';
  }
}
```

The following reproduces the controlled search and the pooled follow-up with GCC 13.3 on Linux ARM64. The first five fields of the result file are ID, order, discount, cap and external replay success. Expansions and slots follow in fields 8 and 9. The internal CSV may say `rejected` when the DAG-only mode suppresses JSON tree output. Only a matching verdict from the separate checker counts.

```bash
set -euo pipefail
p=bench/c4gpu/leaves/sample.txt
w=$(mktemp -d)
echo "Trials in $w"
c++ -O3 -std=c++23 -mcpu=native -DHARD_CLOSED -DHARD_SEED -DHARD_FREEZE \
  bench/hard-search/discount.cpp -o "$w/discount"
c++ -O3 -std=c++23 bench/hard-search/check-dag.cpp -o "$w/check"
export RESET_LAYER=1 REPACK=1 DAG_ONLY=1 CLOSED_BITS=19 TARGET_COLOR=black BLACK_DEPTH=24
unset POOL
trial() {
  local id=$1 seed=$2 k=$3 slots=$4 f="$w/$1.$2.$3.$4"
  local fen ok=0 v
  fen=$(awk -v id="$id" '$1==id{sub(/^[0-9]+ /,"");print;exit}' "$p")
  MOVE_ORDER="$seed" DISCOUNT="$k" DAG_OUT="$f.dag" \
    "$w/discount" "$slots" 21 6 2 "$f.json" <<<"$fen" >"$f.csv" 2>"$f.log"
  if [[ -f "$f.dag" ]] && v=$("$w/check" "$fen" "$f.dag");then
    [[ "$fen" == *' b '* && "$v" == win,* || "$fen" == *' w '* && "$v" == loss,* ]]
    ok=1
  fi
  echo "$id,$seed,$k,$slots,$ok,$(cat "$f.csv")" >>"$w/results"
}
for id in {1..64};do
  for seed in 58 89 120;do
    for j in 0 1 2;do
      trial "$id" "$seed" "$((1 << ((id + seed + j) % 3)))" 1500000
    done
  done
done
for seed in 58 89 120;do
  for k in 1 2 4;do
    trial 42 "$seed" "$k" 7500000
    for id in 42 44 46 48 50;do
      fen=$(awk -v id="$id" '$1==id{sub(/^[0-9]+ /,"");print;exit}' "$p")
      "$w/check" "$fen" "$w/42.$seed.$k.7500000.dag"
    done
  done
done
```
