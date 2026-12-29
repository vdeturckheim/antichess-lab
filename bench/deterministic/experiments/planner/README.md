# Spend search time on branches that can still close

After **1.c4 b5 2.cxb5 d6**, the 109 open White-to-move paths in this experiment are nested under ten White third moves. At the next level, 29 candidate White continuations each lacked a proof against one Black defense. A path is a complete legal history. Different paths can end in the same board. None of the measurements below settles the opening.

## Reuse the work above a difficult position

[Parent recovery](closure/) combines prior queues. When deepening a queue, [groups.awk](groups.awk) keeps the replies to a choice together. At least one must have been attempted. `GAPS` sets a per-choice limit and `LIMIT` caps all selected replies. Groups that do not fit stay in `remaining.tsv`.

With `INDEX_GRAFT=1`, the resident process indexes target positions once and checks candidate strategies at every matching destination. `STAGE_EVERY=20` batches twenty steps with fresh results before scanning the external lane. The planner still writes its own checkpoint after each step. The default is one step. Unsubmitted completed steps can be recovered on restart.

A follow-up run can supply checked ancestor trees in `ancestors.tsv` or a graph via `ancestor.key` and uncompressed `ancestor.dag`. For example, use the first field of [union.signs](bridge/union.signs) and decompress [union.dag.gz](bridge/union.dag.gz). The planner replays the ancestor before skipping descendants. It does not assign an outcome to the skipped positions.

## What was left in the queue?

A planner can waste time in two ways. A different worker may already have a proof, or the proposed strategy might have a checked refutation on another branch. The [frozen snapshot](coverage.csv) compares the same pending tasks before and after importing certificates from four local graph snapshots and replaying them at their destinations.

| Worker | Open roots | Untried tasks | Directly covered after replay | Remaining tasks | Remaining distinct FENs |
|---|---:|---:|---:|---:|---:|
| A | 22 | 4,489 | 1,208 | 1,257 | 1,207 |
| B | 31 | 3,733 | 1,150 | 1,058 | 1,022 |
| C | 26 | 2,878 | 1,155 | 795 | 754 |
| D | 30 | 5,915 | 1,662 | 1,508 | 1,432 |
| Total | 109 | 17,015 | 5,175 | 4,618 | 4,415 |

The 72.9% reduction describes queue length. It includes 7,222 tasks that dropped out when another reply blocked the route. Remaining distinct FENs are summed within workers. Each prior planner continued while the snapshot was analyzed. In its [next two sampled waves per worker](overlap.csv), 82 of 256 tasks already had replayable answers and 94 belonged to blocked routes. Those two categories consumed about 323 of 952 summed solver seconds (34%). Cheap tasks are disproportionately easy to reuse. A successful task on a blocked route can still be useful elsewhere.

[Snapshot accounting](snapshot.sh) expects a historical directory with the original wave number in `count`, position and attempt lists, source `book`, destination `graft-signs`, ordered `plan.tsv` and recomputed `augmented` plan. Its sibling `waves/` contains the old run logs. The first two waves after the capture cutoff supply the cost samples. The large historical journals are private. The independent [smaller replay](deep/verify.sh) below is self-contained.

## Defer expensive retries

For an unhinted two-profile run, `SCREEN_RATIO=32` tries the mover first. After an unknown, continue only when one of the proof and disproof numbers exceeds the other by more than 32×. Try the other color and then the second profile for the mover. Defer the fourth attempt. These numbers only prioritize work. Deferred keys stay unknown and go into `search/deferred.txt` for another run. Omit the setting to run the original full schedule.

The threshold came from earlier attempts. We replayed [steps 22–25](screen.csv) of the ordinary stream on each of four workers after selecting it. This is a paired replay of historical inputs, with the unscreened arm first and other jobs active. Each attempt had 13 million slots. The original workers used four processes and the replay used three.

| Two profiles | Attempts | Expansions | Summed search seconds | Checked paths |
|---|---:|---:|---:|---:|
| Full | 1,226 | 15,415,364,888 | 2,715.27 | 18/320 |
| Screened | 524 | 6,529,459,607 | 1,436.49 | 18/320 |

All 320 statuses and proof sizes agreed. **57.6% fewer expansions and 47.1% fewer search seconds** apply to this cohort only. Search time excludes independent replay and sums overlapping processes. Only 18 successes provide evidence about missed wins. The 302 remaining tasks can include wins for either player. The raw per-worker `*-attempts.csv.gz` files include input order and counters. The `*-cpu.tsv.gz` files carry the checked strategies. [paired.sh](paired.sh) sampled the live campaign. [rerun.sh](rerun.sh) runs both arms from the saved lists.

## Replay across workers

The [first reuse study](../reuse/) recovered 207 checked keys from 130 source proofs on the 29 last defenses. Adding 2,488 graph extracts produced 2,695 input records including overlaps. The independent pass recovered **1,695 exact root or subtree matches and 17 more by move-set transfer**. The 204 parent compositions were already present in this union. The 1,712 distinct checked keys total 1,637,318 replay nodes with shared work counted repeatedly.

* After White's fifth move, 204 paths have a checked Black win.
* After a particular Black response, 1,300 paths have White wins and 208 have White losses.
* The new queue has 1,347 tasks on 1,273 exact FENs. Different histories still require separate replay.

For 3.f4 Nh6 4.g4 Bxg4, we tried four additional profiles on each of five outstanding White fifth moves. All [20 attempts](deep/five.csv) exhausted their 75M-slot budgets. They remain unknown. For a different line after 3.Qc2 Bb7 4.Qxh7 Rxh7 5.f3 Rxh2 6.Rxh2 Bxf3 7.Nxf3, the supplementary [fourteen strategies](deep/fourteen.tsv.gz) cover 14 legal Black choices. [Five others](deep/five.keys) were still open at capture. The 191 [additional records](deep/mine.tsv.gz) are checked separately and can overlap. None of these counts measures historical novelty.

## Implementation and recovery

[harvest.cpp](harvest.cpp) selects records by FEN but trusts neither graph filenames nor verdicts. It reads complete append-only journal rows and joined files under a fixed lane directory, reconstructs each history, and validates the sign. Grafting then rechecks subtrees on their destination histories. [prepare.sh](prepare.sh) can migrate an inactive campaign from its latest fully submitted checkpoint.

[resident.cpp](resident.cpp) stores replayed certificates in memory. It orders candidate moves by unresolved replies, prior attempts, available proof evidence, optional legal hints and board reuse. It interleaves parents and chooses one representative per FEN in each batch. It retains the smallest checked replacement for a key. After initialization only the ancestors of additions require another composition pass. A mover win requires a checked losing child. A loss requires every legal child to be a win for the other side. Composition reconstructs the path and replays the resulting tree.

[run.sh](run.sh) publishes a step by atomic directory rename after replay. Completed steps have input and record checksums. Restarts recheck the proofs, and interrupted work in pending directories stays separate. With an optional live d6 lane, the worker audits and stages only independently replayed matches through the existing inbox. The initial book goes through this process too. An earlier version omitted imported rows during staging. We recovered 31 matching paths in the four live graphs. Staging never overwrites the journal.

[deepen.sh](deepen.sh) turns attempted tasks on narrowly unresolved routes into new roots. [chain.sh](chain.sh) repeats this operation under a deadline. Older positions remain available for upward composition. Follow-ups skip descendants once a tracked ancestor is settled. Exhaustion means no more untried tasks under this policy.

## Reproduce on Linux

Use Bash, GNU coreutils, gawk, util-linux and a C++23 compiler. Run from the repository root.

```bash
set -euo pipefail
d=$PWD/bench/deterministic
p=$d/experiments/planner
w=$(mktemp -d)
b=$w/bin
bash "$d/build.sh" "$b"
for name in harvest resident;do
    c++ -std=c++23 -I. -O3 -DNDEBUG "$p/$name.cpp" -o "$b/$name"
done
bash "$p/test.sh" "$b"
bash "$p/deep/verify.sh" "$b" "$w/deep"
gzip -dc "$p"/*-cpu.tsv.gz |"$b/check"
# Optional full CPU rerun
bash "$p/rerun.sh" "$b" "$w/paired"
```

To start a bounded local search from the frozen evidence, reuse the variables above.

```bash
mkdir "$w/first"
cd "$w/first"
cp "$d/results/last.txt" roots
cp "$w/deep/synthesis/targets" positions.tsv
cp "$w/deep/synthesis/evidence" base.tsv
touch tried.txt hints.tsv
end=$(( $(date +%s)+1800 ))
export PASSES=2 SCREEN_RATIO=32 BATCH=12 WORKERS=2 SLOTS=16000000
STEPS=6 bash "$p/run.sh" "$b" "$end"
GAPS=6 LIMIT=24 STEPS=36 LAYERS=8 bash "$p/chain.sh" "$b" "$PWD" "$w/follow" "$end"
```

Use a new directory per chain. Resume one prepared level by running `run.sh` inside that directory. A STOP file in a level stops it after its current batch. A STOP in the chain directory prevents the next level from starting.
