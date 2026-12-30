# Does targeting almost complete branches help?

After **1.c4 b5 2.cxb5 d6** we examined 36 cases where a particular Black third move still needed a win against just one White fourth move. We looked farther ahead to find other choices with few missing replies. A direct win for Black at one of these positions might let us reconstruct a strategy higher up the tree.

**None of the 637 candidate Black moves survived as a proved win in this run. White can refute 48 of them.** The remaining 589 are open. Most candidates came from variations deep in the tree. Eliminating a candidate there does not establish the outcome at move three.

## Design

The [planner](enumerate.cpp) reads four strategy databases and follows Black moves for which exactly one White reply appears unresolved. In the selection step it uses a three-ply lookup, at most twelve pairs of moves, 1,500 visits per starting history and a board key with side and en passant. It skips duplicate boards within each starting history. Stored wins, repeated positions and missing replies may cause a plan to be missed. Only a fresh replay at the exact destination history can establish an outcome.

The 36 roots and proposed endpoints gave **302 positions** after filtering histories shorter than 175 bytes without a direct stored outcome and adding back the roots. We regenerated all options and replies in [edges.cpp](edges.cpp). The first CUDA pass used 64,000, 512,000 and 4,000,000 slots with selective escalation. Its 3,324 checked results were added to the working databases. A separate two-ply lookup produced the frozen support in this archive. Records marked risk or terminal stay outside the scheduling sample.

We kept an option only when it had no checked refutation, no unsafe or omitted reply, and one to three unresolved responses. There were 264 options with one missing response, 239 with two and 134 with three. This gave **1,144 exact histories**. The targets already survived earlier filtering and are a difficult, biased sample. The table counts replayed results by the color that can win from the target. Each target has Black to move.

| Trial | Histories attempted | Black wins | White wins | Sum of worker seconds | Slowest worker in seconds |
|---|---:|---:|---:|---:|---:|
| Two CPU workers per machine, 4M slots | 1,144 | 19 | 1 | 286.16 | 156.18 |
| Resident CUDA, 4M slots | 1,144 | 4 | 10 | 8.63 | 4.14 |
| CUDA follow-up, 18M slots | 1,130 | 8 | 45 | 199.64 | 112.74 |

The paired timings include verification. The follow-up uses the sum and maximum of the internal scout wall times. Each machine ran CPU and GPU concurrently with the live search. A fresh CPU database failed to initialize concurrently on D. We fixed startup in [query.sh](../reply/query.sh), repeated the pair on D and verified identical first-pass CUDA signs before using its follow-up. The archive includes the successful pair.

The CPU used weighted DFPN profile 16, scale 4 targeting Black with an empty strategy library. The CUDA server used its resident endgame index, shared equivalent positions in a batch, and ran `counter128`, then `bands128` on its own misses. Actual work was 4,201,419,317 CPU expansions and 551,364,620 CUDA expansions in the paired trial. Arena slots do not measure equal work. CPU returned more wins for Black. CUDA discarded bad options quickly. Neither completed a Black strategy here. These measurements cannot predict a speedup to an opening proof.

## Further tests

- Rerunning the 82 CPU results marked risk with a certificate limit of 2,000,000 nodes instead of 130,000 recovered zero wins. A separate [opening experiment](../alternatives/) did recover two. A risk flag can have several causes.
- [Transplant](transplant.cpp) tried 1,606 combinations using the 114 White strategies and the 105 still-open Black replies. We required the same White third move or the same Black third move. An eight-ply projection yielded 88 independently checked subtrees, with 21 reuses. None completed a target. Every unsupported step is a search suggestion. Repeated projected obligations are possible.
- [Selection](select.sh) retained one representative of a forced continuation for each still-open original single-gap option, ordered by the number of legal responses. It produced 188 follow-up targets. [The deeper comparison](../alternatives/) checks them.

## Reproduce on Linux

From the repository root, build using the [week instructions](../README.md). With `w` set to the resulting binary directory, run

```sh
p=$PWD/bench/deterministic/week/singles
bash "$p/replay.sh" "$w"
bash "$p/select.sh" "$w" >next
```

Replay uses the archived proposals as discovery inputs, regenerates all legal replies, checks the target lists, replays all supplied certificates with two independent rule implementations, and composes the 637 parents. No private databases or GPUs are required. The original production databases change continually. Exact rediscovery from their present state is not guaranteed.

For a new run with four local book snapshots, feed starting keys to `enumerate 12 1500 3 DB0 DB1 DB2 DB3`. Its columns are the starting history, endpoint, move pairs, material count, number of moves, covered siblings, estimated support nodes and lookup sign. Feed the selected endpoint keys to `edges` in an empty directory. Use `scout` and `link` as above, then pass replayed support signs, scout scores and `edges.tsv` to [groups.awk](groups.awk). The group columns are the starting key, choice, legal replies, wins, counterexamples, missing, skipped, heuristic cost and support size. Run `bash "$p/match.sh" "$w" "$owner"` in the directory containing the resulting `pending.tsv` with a resident CUDA server and the leaf index variables from the main experiment.

The [data](data/) directories are labeled A through D. Keys start with x followed by UCI moves. Signs are relative to the side to move. Each CPU metrics row contains key, sign, proof and disproof numbers, expansions, elapsed microseconds, status and proposed move. GPU log columns are described by the round headers and [scout](../gpu/scout.cpp). GNU time files report elapsed, user and system seconds and peak process RSS in KiB. Client RSS excludes the server.
