# Measuring proof size on a solved antichess opening

A strategy that uses fewer distinct decisions can take much longer
to check as a fully expanded tree. We investigated this directly from
the [same complete 1.b4 proof](proofs/b4-whole.dag.gz) in every row.
We count one decision for every distinct nonterminal Black state
reached, including forced captures. Only terminal positions and
positions where White moves can be omitted from this stream.
The raw moves are written in UCI with one newline after each decision.

## Reuse as a local optimization

[The optimizer](prune.cpp) first verifies the original strategy. It
then finds Black alternatives leading to a different White state in
that same strategy. It accepts an edge only if the child's original
height is strictly below the parent's. A nonzeroing move also has to
fit within the original quiet allowance at the parent. These rules keep
the graph acyclic and bound the longest line. Each output still gets
an independent [full replay](check-dag.cpp) to test every rule,
including repetitions and en passant.

We process states in descending height, breaking ties by exact board
bytes. A live reference is an incoming edge in the currently reachable
strategy. After redirecting a Black move, we remove references to its
old child. If that child becomes unreachable, we recursively remove
its outgoing references. The potential of a state counts admissible
incoming edges, including alternatives that are currently unused.

| Mode | Scoring rule | Black decisions | Expanded nodes | Height | Quiet |
|---|---|---:|---:|---:|---:|
| Start | Original certificate | 2,957,507 | 107,429,241,586,431 | 156 | 79 |
| 0 | Most live references, no tree growth | 2,956,602 | 107,429,241,586,431 | 156 | 79 |
| 1 | Most live references | 2,945,513 | 195,233,947,216,234 | 154 | 77 |
| 2 | 16 times live references plus potential | 2,900,104 | 426,279,261,137,335 | 152 | 75 |
| 3 | Mode 2 excluding this parent's own reference | 2,895,996 | 665,708,789,980,792 | 150 | 75 |
| 4 | Mode 3 with restoration | 2,895,816 | 664,862,995,031,637 | 150 | 75 |
| 5 | Mode 3 with no tree growth | 2,952,715 | 107,429,241,586,431 | 156 | 79 |

Ties favor a smaller original child tree. Mode 4 can restore an
unreachable White state if every one of its legal replies leads to
a currently reachable Black state. Modes 0 and 5 require an alternative
to have no larger original child tree. The [measurements](prune.csv)
include swaps, elapsed time and peak memory. The local heuristic did
best for decisions in mode 4, saving **61,691 choices** and six plies
of maximum depth. Its expanded tree was **6.19 times** the size. A
small amount of pruning without any tree growth was possible in mode 5.

## Adding states

The original proof was already optimized for expanded size over
a fixed state pool. The [graph extension code](bridge.cpp) can now
read a fully verified stream of Black decisions, then build a larger
pool before computing the least expanded cost attainable within it.
We tested the same three conditions used in the
[earlier branch experiment](ECONOMY.md) on the whole root.

1. Admit a new White position if every legal White reply reaches a
   known Black win. A terminal White win is always excluded.
2. Also admit replies where Black immediately wins by losing all
   pieces or having no legal moves.
3. Also admit replies where Black can move directly into a known
   White loss.

Every newly admitted state is available immediately. We enumerate
the input in breadth-first order with White replies in UCI order.
The optimizer re-evaluates legal edges in the entire resulting set,
including those unrelated to the specific edges used for admission.
The final move stream must still pass full replay at the original
FEN. The calculated cost is specific to each pool. We cannot infer a
global lower bound on the complexity of proving 1.b4.

The third extension used a soft budget of 2,500,000 added positions.
We stop between original Black vertices. Finishing a vertex can
exceed the threshold. It added 2,500,002 states and stopped before
a complete scan. The repeated runs have a separate budget of
3,500,000 additions each. Different methods can test different
numbers of missing White positions because earlier additions change
the set of available states.

| Method | Black decisions | Expanded nodes | Height | Quiet |
|---|---:|---:|---:|---:|
| Initial proof | 2,957,507 | 107,429,241,586,431 | 156 | 79 |
| Condition 1 | 2,834,858 | 2,471,220,936,717 | 150 | 81 |
| Condition 2 | 2,830,478 | 2,471,220,891,944 | 150 | 81 |
| Condition 3 with initial budget | 2,735,601 | 558,846,056,518 | 140 | 51 |
| Condition 3 then mode 4 | 2,699,141 | 785,741,284,226 | 140 | 51 |
| Condition 3 then mode 5 | 2,732,232 | 558,846,056,518 | 140 | 51 |
| Condition 3 with larger budget | 2,736,832 | 557,205,623,464 | 140 | 51 |
| Larger budget then mode 4 | 2,700,418 | 783,622,619,959 | 140 | 51 |
| Larger budget then mode 5 | 2,733,415 | 557,205,623,464 | 140 | 51 |

The [first expansion runs](bridge-root.csv) had a much greater impact
than local reassignment of choices. The pool changed by only 268,631
states in the first run, yet expanded proof size fell by **97.70%**.
A small improvement to a highly shared continuation can eliminate
many repeated visits. We also ran a [second scan](bridge-repeat.csv)
for conditions 1 and 2. Neither scan introduced further states.
That is expected in these two cases. Eligibility depends only on the
original known Black states and terminal wins. Condition 3 can use
new White states for later continuations.

Two [follow-up trials](refine.csv) applied the distinct-choice
heuristics to condition 3's output. Both retained a shortest observed
maximum line of 140 plies in this comparison. Their objectives differ.

* [Mode 4](proofs/b4-whole-choices.dag.gz) used **258,366 fewer Black
  decisions** than the original 1.b4 proof and occupies 2,627,137
  bytes compressed.
* [Mode 5](proofs/b4-whole-tree.dag.gz) remained conservative about
  tree growth. Its expanded proof is **192.23 times smaller** than
  the original, with 225,275 fewer Black decisions. It occupies
  2,666,358 bytes compressed.

We also tested sensitivity to the budget. A [complete scan](bridge-full.csv)
under condition 3 with a five-million-state allowance added 2,749,788
states. The expanded cost fell another 0.29% compared with the capped
scan. The number of decisions increased by 1,231. Repeating
[the local optimization](refine-full.csv) confirmed the same trade-off.
For identical mode and a larger budget we saw slightly smaller expanded
trees with slightly more distinct decisions in both cases. The two
archived variants use the original budget. All expanded-budget results
can be regenerated from those same scripts and the initial certificate.

These are alternative proofs of an already solved opening. We have
no basis to compare our exact-state counts directly with external
indexes, nor to claim that any of these strategies are optimal.

## Reproduction

From the repository root, verify just the two optimized certificates
with Bash, gzip and a C++23 compiler.

```sh
s=bench/hard-search
"$s/replay-dag.sh" whole-choices whole-tree
```

To rerun the experiments from the original certificate on Linux with
GNU time and at least 16 GiB free, run the following in order.

```sh
s=bench/hard-search
"$s/prune.sh"
"$s/bridge-root.sh"
"$s/bridge-repeat.sh"
"$s/refine-root.sh"
"$s/bridge-full.sh"
"$s/refine-root.sh" full
gzip -dc "$s/proofs/b4-whole-choices.dag.gz" |cmp - build/prune/refine-4.dag
gzip -dc "$s/proofs/b4-whole-tree.dag.gz" |cmp - build/prune/refine-5.dag
```

Timing and peak RSS in KiB cover the optimizer process, including
input verification and serialization. A separate process verified
every candidate from the opening FEN. The optimizer never receives
credit for a candidate that fails replay. Trials ran concurrently
on GB10 CPU cores, so timings indicate cost under load. They do not
measure the time to first proof from scratch.
