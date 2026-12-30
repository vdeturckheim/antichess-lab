# Reusing antichess strategies across different boards

How often can a known proof survive moving a pawn or knight in the opening? We tested five lines beginning **1.c4 b5 2.cxb5 d6**, with **3.a3, 3.Na3, 3.b3, 3.b4** or **3.f4**, then **3...Nc6 4.bxc6 Bb7 5.cxb7 Qd7 6.bxa8=Q**. The changed white piece can affect compulsory captures many moves later.

**20,322 previously uncached histories passed both checkers on 19,898 distinct boards.** Following up on their missing siblings produced another 450 checked leaves and 1,093 additional parent proofs. All five promotion roots remain open. Coverage here is relative to the four input snapshots. No claim of novelty is implied.

## Two examples

After **6...a5 7.Qxa5 Qb5 8.Qxc7** a 187-node Black strategy from 3.a3 works verbatim under 3.Na3. Both complete histories pass.

After **6...a6 7.Qxa6 Qa4 8.Qxd6**, the 100-node proof for 3.Na3 fails under 3.a3. The legal replies have changed. Regenerating the move lists and adapting the continuation yields a 116-node proof for the new position. The [two original strategies](data/donors.tsv.gz) and [exact histories](data/examples) are included. The demo checks that both rule implementations reject the invalid literal transplant.

## What changed

We found 92,093 distinct donor histories among the primary and archived strategies in four frozen databases. Each produced four candidate histories by replacing the prefix through the queen promotion. We rejected 232,309 illegal or unsafe paths and skipped 31,673 candidates whose board was already present among 1,422,757 indexed positions. The lookup key stores pieces, turn and en passant. The independent checkers reconstruct all moves, clocks and repetition histories from the initial board.

| Method | Distinct accepted histories | Additional parent proofs |
|---|---:|---:|
| Unchanged continuation | 10,687 | 80 |
| Including adjusted continuations | 20,322 | 191 |
| After three rounds of targeted DFPN | 20,772 | 1,093 |

The [template](adapt.hpp) prefers the original move, then a shared destination or origin. Small forced variations also allow other substitutions. Winning nodes need one legal winning choice. Losing nodes must cover every legal move on the target board. Exhausting a template budget leaves a candidate unproved. Adaptation recovered 9,635 additional histories and shortened 18 earlier transfers. The [source map](data/source-map.tsv.gz) records the target history, donor history, side-to-move sign and target proof node count.

[Parent reconstruction](lift.cpp) scans the same prefix tree with and without the extra leaves, using full-prefix snapshot replays in both arms. An added parent must lack a proof on the control pass. The adjusted run had 29,418 proper ancestors. Giving the control access to the 450 DFPN leaves through an additional board index still left 1,058 additional parent proofs from transfers.

## Where to spend the next CPU second

Each round targeted a parent with a newly supplied sibling and exactly one unresolved legal reply. We repeated the search at a larger budget when it remained open. The [raw counts](data/rounds.csv) come from a single low-priority native CPU process on a shared GB10. Times cover the DFPN process, including proof extraction. Snapshot loading, template transfer, separate parent reconstruction and independent replay are outside this timer.

| Slots per trial | Requests | Checked leaves added | Cumulative additional parents | DFPN seconds |
|---:|---:|---:|---:|---:|
| 64,000 | 1,191 | 402 | 996 | 10.42 |
| 192,000 | 835 | 40 | 1,074 | 31.00 |
| 480,000 | 796 | 8 | 1,093 | 82.68 |

The shallowest reconstructed proof shows White loses after **3.b3** followed by the common promotion line and **6...Qh3 7.Nxh3 f5**. A different Black strategy was already available one move earlier. In a separate depth-zero lookup of all 29,418 ancestors, 914 had an exact replayable witness. Only 540 of the 1,093 new parents lacked such a covered ancestor between the parent and promotion. Even those 540 can remain far from resolving the root.

For future scheduling, `OPEN_ONLY=1` suppresses a repair when a strict ancestor already has a witness from a snapshot, an accepted transfer or current reconstruction. The tested first round dropped from 1,191 to 699 requests and from 50,728,257 to 32,904,975 expansions, yielding 186 checked leaves. The filter changes which new proofs are pursued, so this reduction does not imply a speedup to a complete opening proof.

## Replay without private data

Run the following from the repository root with a C++23 compiler, Bash, awk, gzip and SHA-256 utilities. [The bundle](data/final.tsv.gz) contains full UCI histories followed by JSON trees. Both verifiers must agree on every history and its sign. The 2,024,423 reported nodes count repeated subtrees inside separate proofs.

```bash
p=$PWD/bench/deterministic/week/parallel
bash "$p/replay.sh"
```

To reproduce both examples from the original donors, build the programs with SQLite and Zstandard development libraries. Set `SQLITE_INCLUDE` if the header is outside the default search path.

```bash
D=$(mktemp -d)
bash "$p/build.sh" "$D/bin"
bash "$p/demo.sh" "$D/bin"
```

## Repeat the timed search

The full search requires the **private snapshots** from [one mirror generation](../routes/mirror.sh), plus GNU time. Exact inputs can be checked against [the recorded digests](data/snapshot.sha256). Execution times depend on machine load. Run in a fresh output directory. Leave `OPEN_ONLY` unset for the published schedule.

```bash
cmp "$p/data/snapshot.sha256" "$SNAP/SHA256SUMS"
env -u OPEN_ONLY bash "$p/run.sh" "$D/bin" "$p/seeds" "$SNAP" "$D/run"
gzip -dc "$p/data/final.tsv.gz" | cmp - "$D/run/final.tsv"
```

To repeat the control that shares all successful DFPN leaves, use the same run and fresh scratch storage.

```bash
cat "$D/run"/{64000,192000,480000}.tsv | "$D/bin/book" "$D/extra.db" add
"$D/bin/lift" "$p/seeds" "$SNAP"/{0..3}.db "$D/extra.db" \
  < "$D/run/transfer.tsv" > "$D/conditional.tsv" 2> "$D/conditional.log"
tail -1 "$D/conditional.log"
```
