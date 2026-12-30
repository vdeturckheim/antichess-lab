# Closing a branch by changing the order of moves

**Two more White fourth moves now have checked Black wins.** Both use the same idea. Black plays ...Nc6 to force bxc6 and reaches a position the workers had already proved by a different move order. The two proofs reduce the [709 unanswered fourth moves](../reply/) to **707** across the same 107 proposed Black replies. The [subsequent f4 pair](f4/) removed two more of these positions, leaving **705** under 105 replies. None of the ten missing White third moves is settled by this result.

| Tested line after 1.c4 b5 2.cxb5 d6 | Previously proved path to the same board | Nodes after move four |
|---|---|---:|
| [3.b4 e6 4.f3 Nc6 5.bxc6](b4-e6-f3.tsv.gz) | 3.b4 Nc6 4.bxc6 e6 5.f3 | 30,848 |
| [3.b3 e6 4.a4 Nc6 5.bxc6](b3-e6-a4.tsv.gz) | 3.a4 Nc6 4.bxc6 e6 5.b3 | 46,603 |

The second example crosses **two different third moves owned by different workers**. An opening scheduler that only looks in its own branch can miss a complete proof. These are additions to this experiment's verified coverage. Historical priority is unknown.

The [first result](../resume/PRODUCTION.md) came from a CPU search followed by reconstruction during a GPU-assisted wave. The second came from the library scan below. Both certificates start at the seventh ply. The offline test extracts each donor tree under the earlier history, puts only the donor into a fresh database, and rebuilds the exact published certificate from the donor. A one-ply scan fails in both cases and a two-ply scan succeeds.

## One schedule for the opening and its subproblems

[The catalog](catalog.sh) records a proposed winner, an ancestor, a worker and a complete history for each missing strategy. [The compiler](routes.cpp) regenerates the game from the initial board. It requires one consistent move at every decision of the proposed winner and expands **every legal move** of the other player. A missing unlisted proof fails the build. Each unresolved endpoint must have the desired winner to move. Duplicate boards share search effort while the histories keep separate proof obligations.

| Proposal | What success would establish | Checked side branches | Missing histories | Distinct boards |
|---|---|---:|---:|---:|
| Six [Nc6 promotion lines](../reply/) | A separate Black win against each corresponding White third move | 25 | 6 | 6 |
| 3.f4 Nc6 and 5...g5 | Alternative Black win against 3.f4 | 5 | 1 | 1 |
| [3.a4 Bh3](../a4/) | Alternative Black win against 3.a4 | 335 | 8 | 5 |
| [12.Nc3](nc3.tsv.gz) inside the preceding line | One missing Bh3 subtree | 75 | 3 | 2 |
| [3.b6 and 4.g4](../bishop/) | White refutes 2...d6 | 54 | 8 | 6 |
| [3.b6 axb6 4.Qc2](../b6/) | White rules out one capture after 3.b6 | 105 | 1 | 1 |

The eleven proposals have 27 unresolved histories on 21 boards. The proposals overlap and can contradict each other. Their totals measure scheduling work. A solved endpoint can close an entire branch, eliminate a candidate, or leave other replies outstanding. In particular, the two extra histories in the bishop plan are the second move order after ...Rxa2. They still need replay even if a worker solved the other order first.

Inside 3.a4 Bh3, the line with 11.f4 exf4 12.Nc3 Ba3 13.Rxa3 Ke8 now has a verified Black win against **14.h3**. The [pilot](pilot/) found a 113,017-node win after 18.Rd8. Combining it with its siblings gives a 140,460-node strategy after 14.h3. The [75 archived proofs](nc3.tsv.gz) total 208,785 nodes. A separate [countersearch after 11.Na3](na3/) proves that White can refute 19...Ke7 with 20.Rd3 under two histories. That route had looked promising even with 207 other Black wins.

### Dispatch and feedback

- Half of the CPU slots can work on interior tasks. The other slots continue searching alternative plans near the opening. Each run preserves a graph of attempted choices. Before that graph is retired the CPU can export up to 128 non-overlapping derived proofs within 8 MiB. Both verifiers replay them before import.
- In three of every five GPU waves the worker starts at its assigned interior positions. A separate continuation database keeps estimates for these deep roots. The remaining GPU waves start at the opening. An interior wave stops early for a root result. One newly covered child is insufficient.
- After a wave the compiler composes proofs from the deepest plan outward. The worker records each changed schedule under a digest and switches assignments by atomic rename. A failed plan stops dispatch for that plan. The broader scheduler continues looking for alternatives.
- Verified endpoints and counterplay, including options reached after forced moves, travel through the regular [peer exchange](../share.sh). An unverified score cannot travel as an outcome. [A separate search](e6.paths) found seven more candidate strategies under ...e6. [Twenty-eight checked replies](e6.tsv.gz) leave eight holes including 5.b6 and 5.Qc2 after 3.a3 e6 4.a4 Qf6. These are exploratory assignments outside the 21-board schedule.

## Measuring the cost of reuse

[The reader](link.cpp) loads exact board keys from up to four read-only SQLite snapshots. It checks square contents, side to move and en passant. The proposed proof is rebuilt using the complete destination history, clock, compulsory moves and legal reply set. A clock or repetition rejection leaves the position unresolved. The search horizon limits how far a stored witness can be sought. The witness itself must go to terminal positions.

For the baseline we searched for either outcome in one traversal with an early return on a winning move. The faster version asks separately whether the position can be proved won or lost. In a loss test, one child without a proven win ends that test immediately. This is safe because every legal child must be proved won to show a loss. Failure to find a win does not establish a loss.

| Search across 708 targets | Positions visited | Sum of process seconds | Slowest worker, seconds | Verified targets |
|---|---:|---:|---:|---:|
| Five plies, baseline | 357,834,565 | 113.77 | 34.42 | 1 |
| Five plies, separate tests | 2,160,023 | 3.73 | 1.06 | 1 |
| Eight plies, separate tests | 57,101,971 | 22.27 | 6.18 | 1 |

Each worker ran a single native process against the same four snapshots on a loaded GB10. These wall times include reading the indexes, search and internal proof reconstruction. They exclude snapshot creation, transfer and the second verifier. The baseline ran first, so file caching and other concurrent work can affect times. Both five-ply runs returned byte-identical proofs. **The reduction in visited positions applies to lookup and composition only.** No opening-level time-to-proof speedup can be inferred.

In a second experiment the 21 board assignments produced 580 continuation rows including repeated histories and forced moves. The public starting book covered 86. The four snapshots directly supplied 133 of the other 494, all winning for the mover, totaling 180,721 nodes. No new complete proposal followed. These are existing proofs in a larger book, counted with multiplicity.

### Public replay

From the repository root on Linux, use the dependencies in the [parent README](../). The tests use the public files and create fresh temporary databases.

```sh
p=$PWD/bench/deterministic/week
w=$PWD/build/week-check
bash "$p/build.sh" "$w"
bash "$p/reply/audit.sh" "$w"
bash "$p/routes/test.sh" "$w"
bash "$p/routes/test-repeat.sh" "$w"
bash "$p/routes/test-repair.sh" "$w"
bash "$p/routes/pilot/replay.sh" "$w"
A4_BIN="$w" bash "$p/routes/na3/verify.sh" > "$w/na3-trees"
```

[Raw files](data/) are split by anonymous rank. Each TSV row records history, depth, visited positions, board hits, elapsed query microseconds, mover-relative result, certificate nodes, rejection flag and source index. Source −1 indicates composition or no result. Result zero means unknown. The matching time files contain elapsed seconds, user and system CPU seconds and peak RSS in KiB. The test checks exact membership, signs and sizes for both cohorts. The full snapshots contain private historical work and are excluded. To repeat the timings with a compatible local snapshot generation, set DB to its path and use any rank's keys.

```sh
d=$p/routes/data/A
cut -f1 "$d/links.tsv" > "$w/keys"
for mode in links pruned5 pruned8; do
    depth=5
    unset LINK_FULL
    if [ "$mode" = links ]; then export LINK_FULL=1; fi
    if [ "$mode" = pruned8 ]; then depth=8; fi
    /usr/bin/time -f '%e %U %S %M' -o "$w/$mode.time" \
        nice -n14 "$w/link" "$depth" "$DB"/{0,1,2,3}.db \
        <"$w/keys" >"$w/$mode.proofs" 2>"$w/$mode.tsv"
    if [ -s "$w/$mode.proofs" ]; then
        "$w/check" <"$w/$mode.proofs" >"$w/$mode.signs"
        "$w/bits" <"$w/$mode.proofs" |cmp - "$w/$mode.signs"
    fi
done
```

### Live setup

From each worker's private state directory after bootstrap, run `bash "$p/routes/enable.sh" "$w" "$rank"` once, with numeric rank 0–3. The public cohort is the starting reference for the measurements. To add the second transposition as a new input, replay it and import it with `book`. Run `mirror.sh export first "$vault"` on all four hosts before running `mirror.sh pull first "$vault"` on each. Use Bash to run both scripts. Use a new generation name for later snapshots. The four snapshots are individually consistent and may have different timestamps. Each sealed generation on each worker contains four verified copies, one per source. No original is removed.

Write the sealed generation name to `sweep.generation` to run the [bounded scan](sweep.sh) every ninth wave. It uses the current local database plus three remote snapshots. A 40-second timeout imports no result. Removing that marker disables scans. Removing `routes.rank` disables the interior assignments. Neither action removes the proof library.
