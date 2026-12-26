# Why a 192-fold smaller proof took nearly as long to verify

**CPU verification study · 26 December 2026** · [Research index](README.md) · [Raw replay measurements](proof-economics.csv)

After **1.b4**, Black has a verified winning strategy. We compared three independently replayable certificates for that same position. Replacing the original strategy reduced its fully expanded tree from 107.43 trillion nodes to 558.85 billion. Yet the median time to verify it on one GB10 CPU thread went from **6.19 to 5.83 seconds**. The checker processes distinct positions and reuses completed subproofs. Their count fell by only 5.87%.

The largest change was concentrated in a single defense. More than 99.999% of the reduction in expanded nodes occurred under **4.Ba3**. That makes it a useful place to look for tree savings. It tells us much less about which code to optimize for verification speed.

![Two optimized 1.b4 strategies each retain under 1% of the expanded nodes but over 93% of distinct states and about 94% of median replay time.](proof-economics.svg)

## What the checker actually does

An antichess certificate needs a winning choice at each Black decision and a response to every legal White move. Its expanded size counts each occurrence separately, even when two paths enter the same state. At a terminal, the size is one. At Black's turn, it is one plus the size of the chosen continuation. At White's turn, it is one plus the sum over all legal continuations.

The [independent C++ checker](../bench/hard-search/check-dag.cpp) reads only Black moves. It generates the legal replies itself, including compulsory captures and all promotion choices. A state key includes the position, side to move and en passant square. On reaching a completed state again, the checker adds its stored subtree size. It need not enumerate all those nodes again. Encountering an unfinished ancestor instead rejects a cycle. The replay also checks repetition after loss of en passant rights and carries quiet-span bounds back to the original clock.

```mermaid
flowchart TD
    A[Visit a position] --> B{State already seen?}
    B -->|Completed| C[Return stored subtree size and bounds]
    B -->|Still on the path| D[Reject cycle]
    B -->|New| E{Terminal?}
    E -->|Yes| F[Check Black win and count one]
    E -->|No| G{Whose turn?}
    G -->|Black| H[Read and validate one decision]
    G -->|White| I[Generate every legal reply]
    H --> J[Visit each required child]
    I --> J
    J --> K[Add child sizes to one and check bounds]
    K --> L[Store completed state]
    F --> L
```

| Certificate | Expanded nodes | Distinct states | Black choices | Gzip bytes | Median replay |
|---|---:|---:|---:|---:|---:|
| [Original](../bench/hard-search/proofs/b4-whole.dag.gz) | 107,429,241,586,431 | 6,580,883 | 2,957,507 | 2,962,443 | 6.19 s |
| [Tree-focused](../bench/hard-search/proofs/b4-whole-tree.dag.gz) | 558,846,056,518 | 6,194,494 | 2,732,232 | 2,666,358 | 5.83 s |
| [Choice-focused](../bench/hard-search/proofs/b4-whole-choices.dag.gz) | 785,741,284,226 | 6,129,387 | 2,699,141 | 2,627,137 | 5.85 s |

Moving from the tree-focused to the choice-focused certificate saves 33,091 decisions and 39,221 compressed bytes while increasing expanded size by 40.6%. Both optimized certificates have a maximum line of 140 plies and a longest quiet span of 51. The original measured 156 and 79. All nine replays passed.

## How the strategies changed

The [original optimization study](../bench/hard-search/TRADEOFFS.md) provides two useful controls.

1. **Redirect existing choices.** [Mode 4](../bench/hard-search/prune.cpp) favors shared continuations inside the proof. Admissible edges must decrease the original height and respect quiet limits. Applied directly to the original graph, it saved 61,691 Black choices but increased the expanded size by a factor of 6.19. [Local trials](../bench/hard-search/prune.csv)
2. **Add missing positions before choosing moves.** The [extension pass](../bench/hard-search/bridge.cpp) tests a previously absent White position by checking every reply. The simplest rule requires each reply to reach a known Black win. Adding 268,631 positions this way reduced expanded size by 97.70% after [recomputing costs](../bench/frontier/merge.cpp). The more permissive rule also accepts immediate Black terminal wins or a Black move back into a known White loss. Its capped scan added 2,500,002 positions in 172.54 seconds. [Extension trials](../bench/hard-search/bridge-root.csv)

The archived optimized versions use that capped scan followed by [two different local passes](../bench/hard-search/refine.csv). Mode 5 rejects replacements whose original child trees are larger, while mode 4 favors reuse. A [fuller scan](../bench/hard-search/bridge-full.csv) reduced expanded size by a further 0.29% before local refinement, at the expense of 1,231 more decisions. None of these measurements proves global minimality.

## Where the repeated work went

We replayed each certificate again. At White nodes we selected the reply with the largest stored expanded cost and checked that all child costs plus one equaled the parent's cost. Through move five the heaviest line was the same in all three strategies.

**1.b4 c5 2.bxc5 a5 3.c6 Nxc6 4.Ba3 a4 5.Bxe7 Ngxe7**

| Strategy | Expanded nodes under 4.Ba3 | Share of root |
|---|---:|---:|
| Original | 107,428,894,851,070 | 99.99968% |
| Tree-focused | 558,638,383,716 | 99.96284% |
| Choice-focused | 785,481,995,022 | 99.96700% |

Subtracting the second row from the first and dividing by the corresponding root reduction gives 99.99987%. This attributes the change by where the expanded paths pass. It does not locate the precise move responsible. A descendant can be shared with other defenses, and the proportion of distinct states or replay time spent under 4.Ba3 could be very different.

## How far is the result from a minimum?

The comparison above has no global lower bound. Two related experiments show the difference between shrinking a large proof and establishing a minimum.

* In the [repeated-position experiment](../bench/hard-search/ECONOMY.md), the expanded tree after 1.b4 c5 2.bxc5 a5 3.c6 Nxc6 4.g4 fell from 1,842,931 nodes to 1,824,147 after adding local alternatives. Searching high-multiplicity positions twice reduced it further to 1,485,265. The same approach after 4.Nh3 produced a much smaller change, from 18,974 to 18,754 nodes overall.
* The [bounded minimum census](../bench/hard-search/MINIMA.md) covered 878 selected positions. Exactly 50 had a winning strategy for the side to move in at most 64 expanded nodes. The smallest minimum, 27 nodes, occurred after 1.c3 e5 2.Qb3 Be7. The 828 other positions have no win within the bound. Larger winning strategies remain possible.

For a human learner, a further objective is the [number of distinct choices](scripts.md). A larger tree can require fewer decisions.


## Interpretation and limits

The [nine timed processes](proof-economics.csv) ran at low priority on one GB10 CPU thread alongside other CPU and GPU work. We rotated the three files through each order position. Elapsed ranges were 6.11–6.62 seconds for the original, 5.83–6.42 for tree-focused and 5.48–6.40 for choice-focused. The ranges overlap. These observations do not establish a reliable speed ranking, particularly between the two optimized variants.

The large gap between changes in tree count and time is consistent with the checker's memoization. Verification also involves legal move generation, hashing, allocations and stream parsing. We did not isolate their contributions. These measurements concern already discovered proofs on one opening. They cannot predict how quickly CPU or CUDA search would find those strategies.

## Reproduction

Run from the repository root with Bash, GNU time, gzip and C++23. We used GCC 13.3 on Linux ARM64. The measured intervals include process startup, reading the uncompressed stream and replay. Compilation and decompression are outside the timer. The CSV columns give elapsed, user and system seconds, peak resident memory in KiB and verifier output after the archive name.

```bash
set -euo pipefail
s=bench/hard-search
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
c++ -O3 -std=c++23 "$s/check-dag.cpp" -o "$tmp/check"
fen=$(sed -n '5p' tests/harder.fen)
for k in whole whole-tree whole-choices;do
  gzip -dc "$s/proofs/b4-$k.dag.gz" >"$tmp/$k"
done
for k in whole whole-tree whole-choices \
         whole-tree whole-choices whole \
         whole-choices whole whole-tree;do
  /usr/bin/time -o "$tmp/time" -f '%e,%U,%S,%M' \
    nice -n 19 "$tmp/check" "$fen" "$tmp/$k" >"$tmp/result"
  echo "$k,$(cat "$tmp/time"),$(cat "$tmp/result")"
done
```

To inspect the largest line, append this block to the same script before the temporary directory is removed. The brackets show the largest child size and the parent size.

```bash
cat >"$tmp/split.cpp" <<'CPP'
#define CERT_LIBRARY
#include "check-dag.cpp"
using namespace anti;
using namespace cert;
int main(int argc,char**argv) {
  check(argc==3, "FEN and file required");
  auto p=parse(argv[1]);
  std::ifstream file(argv[2]);
  Replay r{file};
  r.verify(p,0);
  for(int ply=0;ply<9;ply++){
    auto moves=legal(p);
    auto v=r.states.at(identity(p));
    if(v.height==0) break;
    if(p.side){p=play(p,v.choice);std::cout<<" "<<code(v.choice);continue;}
    uint64_t sum=1,largest=0;
    Move next{};
    for(int i=0;i<moves.count;i++){
      auto m=moves.items[i];
      auto n=r.states.at(identity(play(p,m))).size;
      sum+=n;
      if(n>largest){largest=n;next=m;}
    }
    check(sum==v.size,"expanded cost");
    std::cout<<" "<<code(next)<<"["<<largest<<"/"<<v.size<<"]";
    p=play(p,next);
  }
  std::cout<<"\n";
}
CPP
c++ -I"$s" -std=c++23 -O3 "$tmp/split.cpp" -o "$tmp/split"
for k in whole whole-tree whole-choices;do
  "$tmp/split" "$fen" "$tmp/$k"
done
```
