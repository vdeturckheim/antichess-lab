# Shortening large antichess strategies

The best choices inside a pool of verified strategies can still miss a
simple move whose **immediate successor** was never visited. We tried
constructing those missing states around a proof, then re-searching
subtrees which occur many times. These are efforts to reduce certificate
size, with no claim of attaining a global minimum.

The positions start after **1.b4 c5 2.bxc5 a5 3.c6 Nxc6**. The three
fourth moves here were selected after solving the corresponding
branches. Each entry counts all nodes of the expanded tree, including
the root, terminal leaves and repeated occurrences. Lower is better.
Every number in the table comes from a full standalone replay.

| Method | 4.Nh3 | 4.g4 | 4.g3 |
|---|---:|---:|---:|
| [Initial pool](LAYERED.md) with [4.g3](FOCUS.md) | 18,974 | 1,842,931 | 4,893,340 |
| Add missing defenses | 18,931 | 1,835,679 | 4,829,482 |
| Allow terminal wins | 18,873 | 1,831,253 | 4,812,625 |
| Also allow one attacking move back to pool | 18,873 | 1,824,147 | 4,760,491 |
| Re-search repeated positions, round one | 18,754 | 1,507,184 | 4,357,647 |
| Re-search repeated positions, round two | 18,754 | 1,485,265 | 4,283,773 |

The 4.g4 proof shrank by 19.4% and 4.g3 by 12.5% over these
two techniques together. The already small 4.Nh3 strategy shrank
by 1.2%. All three start from the same opening and form a selected
sample. These percentages should not be generalized to other openings.
The indexed positions displayed by an external explorer use a different
metric.

## Extending the pool

[bridge.cpp](bridge.cpp) starts with a legal input proof and indexes
its distinct states. From each original Black attacking state, try
each legal move to a White state absent from the pool. The three
experiments start from identical original input and vary their test.

1. Add the White state when every legal reply leads to an already
   winning Black state.
2. Also admit Black states where Black has already won.
3. Also admit Black states where Black can move back into a known
   losing White state.

The scan can exploit additions made earlier in that pass. We add no
state for a White player who has no moves. Full coverage and finite
cost follow from the [induced graph minimizer](../frontier/merge.cpp).
The minimizer starts at terminals and propagates finite integer costs.
At each chosen edge the cost decreases strictly. The state index
preserves en passant and side to move, and omits clock and history.
Consequently we check the final proof again from its actual FEN with
the [standalone verifier](../../tests/replay.cpp). Rejection invalidates
that output. See [measurements](bridge.csv) including peak memory and
time. Search seconds include parsing and emission. Elapsed nanoseconds
also include standalone replay.

## Which positions merit another search?

[leverage.cpp](leverage.cpp) computes the number of appearances of each
state in the expanded strategy by propagating multiplicities down the
DAG in descending cost order. As a consistency check, the sum of
multiplicities must equal the root cost. We rank repeated Black
positions with multiple legal moves and costs between 80 and 40,000
by **multiplicity × cost**. This favors high-impact opportunities.
Contributions overlap, so adding those scores would overcount.

For each position, take the first displayed path to reconstruct a
legal FEN. Among the highest 384 [ranked candidates](ranks.csv) per
root, each solver attempts its own cold search. Round one used the
depth-three extension above. Round two recomputed the ranking from
the round-one output. The two trials in each round share the same
starting list and slot budget. A layer reset advances the search
horizon at captures and pawn moves. No reset means a fixed ply limit.

| Trial | Slots | Layer bound | Scale | Slack divisor | Replayed wins | Expansions |
|---|---:|---:|---:|---:|---:|---:|
| [reuse18](leverage.csv) | 6M | reset 18 | 7 | 3 | 674/771 | 694,886,187 |
| [reuse100](leverage.csv) | 6M | fixed 100 | 6 | 0 | 681/771 | 640,216,889 |
| [reuseWide](leverage2.csv) | 10M | reset 17 | 9 | 3 | 691/770 | 1,049,923,903 |
| [reuse28](leverage2.csv) | 10M | reset 28 | 6 | 2 | 674/770 | 1,032,157,511 |

The wide variant uses 64-bit proof numbers. All trials ran on a
GB10 CPU with five pinned search workers concurrently with other
experiments. Times in these logs are diagnostic. The combined output
imports **every** replayed result, even if a local proof is larger.
Its other positions may help elsewhere. The induced graph always
retains the original strategy. [Pool measurements](leverage-summary.csv)
report the number of verified alternatives imported, distinct states
seen before pruning and expanded cost of the reconstructed proof. A
failed alternative is only a failed search under its limits.

## Reproduction

Complete the [frontier experiment](FOCUS.md) first, including the
initial merged strategies. On Linux with GNU time and xargs, run
from the repository root.

```sh
s=bench/hard-search
"$s/bridge.sh"
CORES="0 1 2 3 4" "$s/leverage.sh" 1
CORES="0 1 2 3 4" "$s/leverage.sh" 2
"$s/leverage-records.sh"
```

Use a clean build directory for each changed input. The scripts keep
rankings and individual search rows as resumable checkpoints.
