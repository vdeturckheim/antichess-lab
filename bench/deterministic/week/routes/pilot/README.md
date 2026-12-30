# Four-worker pilot on interior antichess positions

**The GPU-assisted pilot ruled out 75 additional moves across 18 selected positions. All 18 positions remained unresolved.** A separate exploratory CPU run proved a Black win after 18.Rd8 in one branch. Neither experiment determines the outcome of 1.c4.

## GPU-assisted search

Each worker ran 24 rounds of 256 queries with [the tree scheduler](../../tree.cpp) and [the GPU scout](../../gpu/scout.cpp). The frozen `ROUTES` and `seed` files record the assignment before the extra 5...g5 and 12.Nc3 routes entered the catalog. The targets comprise six bishop-line histories and one queen line seeking a White win, plus five 3...Bh3 and six 3...Nc6 histories seeking a Black win. Every target starts with the desired side to move.

| Worker | Targets | Legal moves | Signed before | Signed after | Increase | Direct proofs | Aliases | Round seconds |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| A | 5 | 62 | 3 | 19 | 16 | 1,749 | 234 | 3.388 |
| B | 5 | 98 | 19 | 19 | 0 | 1,717 | 41 | 15.654 |
| C | 4 | 96 | 1 | 41 | 40 | 2,047 | 109 | 4.469 |
| D | 4 | 87 | 1 | 20 | 19 | 1,982 | 43 | 9.000 |
| Total | 18 | 343 | 24 | 99 | 75 | 7,495 | 427 | 32.512 |

Each signed move leaves a win for the opponent. There are 244 remaining moves with no verified outcome in the final snapshots. One winning move would settle a target for the side to move. Proving a loss would require a win for the opponent after every legal move. The 75 changes measure the difference between snapshots, which can include reused strategies.

The 24,576 queries generated 33,645 position evaluations across 288 GPU requests with increasing budgets of 16,000, 64,000 and 256,000 slots. The logged total is 148,135,884 expansions. Repeated passes count again. [Round timing](../../epoch.sh) includes planning, service requests, CPU work, alias replay and archiving within the loop. The summed worker time excludes setup and final cut validation. The machines ran concurrently with other research jobs.

Independent replay covers all 7,922 direct and alias histories, totaling 554,566 expanded certificate nodes. The separate 1,519 rows used to check claims and intermediate outcomes contain 170,287 nodes. These groups share 684 keys, leaving 8,757 distinct histories. Their subtrees can also overlap.

## Exploratory CPU search

| Worker | Distinct targets | Attempts | Repair steps | Targets proved |
|---|---:|---:|---:|---:|
| A | 2 | 10 | 140 | 0 |
| B | 4 | 20 | 280 | 0 |
| C | 3 | 15 | 188 | 0 |
| D | 6 | 29 | 372 | 1 |

The [Black strategy after 18.Rd8](D/cpu-win.tsv.gz) has **113,017** expanded nodes. This is a descendant of the 140,460-node strategy after 14.h3 in the [12.Nc3 material](../nc3.tsv.gz). The line is 1.c4 b5 2.cxb5 d6 3.a4 Bh3 4.Nxh3 Nc6 5.bxc6 g5 6.Nxg5 Qb8 7.Nxf7 Qxb2 8.Bxb2 Kxf7 9.Bxh8 e5 10.Bxe5 dxe5 11.f4 exf4 12.Nc3 Ba3 13.Rxa3 Ke8 14.h3 f3 15.gxf3 Rc8 16.Na2 Nh6 17.Rd3 Nf7 18.Rd8. In antichess a king can be left en prise and all available captures take priority.

Only **four** of the 15 CPU targets have exactly the same move history as a GPU target. The CPU logs cover 74 attempts and 980 repair steps. They lack matched timing and used different warm libraries and budgets. These measurements cannot establish a CPU versus CUDA speedup or time to an independently verified opening proof. An unsigned record always means unknown.

## Offline verification

Run from the repository root on Linux with Bash, GNU coreutils, awk, gzip, zstd and a C++23 compiler.

```bash
set -euo pipefail
d=bench/deterministic
w=$(mktemp -d)
for src in "$d/check.cpp" "$d/week/shortcut/bits.cpp" bench/frontier/expand.cpp; do
    c++ -O3 -std=c++23 -I. "$src" -o "$w/$(basename "$src" .cpp)"
done
bash "$d/week/routes/pilot/replay.sh" "$w"
```

[The replay script](replay.sh) verifies the archive checksums, regenerates every target's legal moves, compares both snapshots, checks batch and pass accounting, and replays the strategies using both the square-board and bitboard implementations. It compares every asserted outcome with the replayed sign and rejects conflicting evidence. The historical timings and expansion counters are recorded observations. No GPU, private database or deployed service is needed to check the proofs.

## Files in each worker directory

- `seed` and `ROUTES` identify exact histories, requested colors and assignments. `settings` gives RNG seed, mode, batch width, search budgets and scout policy.
- `rounds.tsv` records the outer rounds. `passes.tsv.gz` preserves each inner scout table with the outer round prepended, including repeated headers. `batch.tsv.zst` stores outer round, origin (direct or alias), history and compact proof JSON.
- `start.tsv` and `roots.tsv` describe the targets before and after the pilot. `initial.tsv` and `replies.tsv` describe their legal children. Columns are history, sign, child count, positive and negative child counts, proof and disproof estimates, and visits.
- `claims.tsv` lists final asserted replies. `boundary.tsv` lists supporting outcomes. `intermediate.tsv` pairs each internal assertion with a supporting leaf. `verified.tsv.zst` contains replayable certificates. `summary.sha256` preserves the eight original scheduler checksums.
- `cpu.tsv` contains the raw [repair](../../repair.cpp) reports. Fields are history, desired color, steps, sign, proof nodes, remaining gaps, graph size, library hits and insertions. Signs are relative to the side to move, with +1 for a win and −1 for a loss.
