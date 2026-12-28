# Can a strategy learned from 1.e3 find wins after 1.c4?

We tried two ways to choose a single White move at unresolved nodes after **1.c4 b5 2.cxb5 d6**. One policy learned from 1.e3 certificates. The other minimized the opponent's legal replies, breaking ties by ascending UCI move. Both chose among children with unknown outcomes. We searched both choices whenever they differed.

| Worker | Disagreements | Learned wins | Fewest-replies wins | Both | Distinct parents |
|---|---:|---:|---:|---:|---:|
| A | 769 | 18 | 8 | 1 | 25 |
| B | 619 | 9 | 4 | 2 | 11 |
| C | 364 | 6 | 6 | 2 | 10 |
| D | 647 | 10 | 2 | 1 | 11 |
| Total | 2,399 | 43 | 20 | 6 | 57 |

All 57 wins occurred at White's fifth move. For example **3.b3 Nd7 4.Qc2 a5 5.Qxh7** wins. The alternative 5.Qxc7 exceeded this trial's budget. This says nothing about its true value. The four live graphs accepted all 57 wins. No third move was settled. We make no claim of historical novelty.

## Training and sanity check

[policy.cpp](policy.cpp) replays the lab's [1,961 archived strategies](../../cache/README.md) from their supplied FENs. It learns from the witness at a winning node when at least two moves exist. We kept positions with at least ten pieces and one hash bucket of four, deduplicating board, side and en passant state. Of 156,949 decisions, 135,853 left one reply and 83,375 required capturing the moved piece on the destination square. These frequencies reflect the archived witnesses. They do not estimate the success rate of a sacrifice in a new game.

The model fits a conditional softmax in one pass. Inputs include moving and captured piece, displacement, promotion, reply count, whether a sacrifice is compulsory and the next eight forced plies. It ranks moves only. Any winning strategy still needs exact independent replay.

On the [100 existing 1.c4 witnesses](../../../../../proving-c4/d6/), 75 had multiple legal moves. The learned top choice matched 29. Expected matches were 15.29 for minimum replies with random tie-breaking and 10.22 for uniform play. This separate diagnostic allows unrecorded alternatives that might win too.

## Live experiment

Each worker froze a status file and selected open White nodes with 25 or 33 character path keys and at least two unresolved moves. We retained all disagreements. Each pair shared a counter128 batch with 15 million slots per candidate, alternating order. The 42 service calls reported 7,797,828,388 expansions and a summed 232.65 seconds across workers. Calls overlapped, shared evolving caches and excluded setup and independent replay. These measurements cannot establish a speedup in time to proof. The live scheduler now gives highly scored moves a two-ply preference when replacing repeated deep assignments on this snapshot. None can bypass the verifier.

Each worker directory contains timing rows (budget, threads, trial, mode, verified, milliseconds, expanded, cross hits, outcome string, roots), outcomes.gz (parent, learned child, sign, baseline child, sign), and moves.gz (child path and JSON for every successful White choice). A negative sign means the Black mover loses. Zero means unknown. The check reconstructs each prefix, verifies all 63 child losses, then assembles one winning certificate per distinct parent and replays 316,586 nodes. Raw search timings and misses depend on the original private frontier and caches.

## Reproduction

From the repository root on Linux with C++20, Bash and gzip, run the following.

```bash
d=bench/cluster/critical/campaign/motifs
bash "$d/check.sh"
c++ -O3 -std=c++20 -I. "$d/policy.cpp" -o /tmp/policy
# For retraining use the roots and journal assembled by bench/cluster/cache/e3.sh.
/tmp/policy train "$E3/roots" <"$E3/journal" > /tmp/weights
```

The saved weights avoid variation from standard library hashing and floating point behavior. To repeat selection on a live worker with its leaf environment and deadline, set D to this directory's absolute path. From focus/d6-48 run once per fresh trial workspace.

```bash
export POLICY=/tmp/policy MODEL="$D/weights"
bash "$D/trial.sh" mt1
for ((i=1; i*60<$(wc -l <mt1/pairs); ++i)); do
  SLICE=$i bash "$D/trial.sh" "match-$i"
done
bash "$D/collect.sh" mtresult
```

Set INSTALL_VERIFIED=1 on collection to link independently replayed wins into the live trees directory. To use the scoring preference, link mt1/rank as motifs.tsv alongside refill. Removing the link restores the previous preference. Scores apply only to matching paths still open in the current graph.
