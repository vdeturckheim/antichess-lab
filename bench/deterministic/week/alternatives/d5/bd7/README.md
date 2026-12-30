# White tries to force captures after 12...Bd7

The [previous strategy](../) had four gaps under **12...Bd7 13.Ra6 bxa6 14.Kd3**. We searched for White wins on each worker. **All four gaps remain.** Two additional search stages proved 12 more White continuations per move order. Both implementations replayed the three move orders separately.

| Lane | Continuation from 14.Kd3 | Positions monitored | White wins before | After forcing lines | After CPU splits | Missing histories on a selected plan |
|---|---|---:|---:|---:|---:|---:|
| [A](A/) | a5 15.Nd2 a4 | 9 | 0 | 0 | 1 | 1 |
| [B](B/) | c5 | 8 | 0 | 0 | 0 | 1 |
| [C](C/) | Bc8 15.Rf1 Kd7 | 41 | 1 | 4 | 12 | 2 |
| [D](D/) | Kd8 15.Rf1 Be8 | 31 | 1 | 1 | 1 | 7 |

Every monitor list includes the original target and selected descendants. A completed descendant may support an alternative to the current plan. The last column counts gaps encountered when the assembler picks one White strategy. It cannot bound work remaining. For example, on C after 16.Nc3 Black can try 16...a5 or 16...f5. The remaining histories on the selected plan end at 18...bxc3 and 17...fxe4. A single defense can require a very large proof.

## Search and replay

The first GPU pass tried the Black replies to each White candidate. We selected up to six White moves with no checked loss and at most eight unresolved replies apiece. A second GPU pass tried the next White and Black moves. The saved trees from these two passes form the baseline. Repetitions omitted from probes stay unresolved.

[The extension program](../../../recovery/forcing/chain.cpp) follows each White move that leaves one unresolved reply. Other Black replies must already have a White win in the hint set. A White waiting move can qualify just as a capture can. We stop after seven rounds or 85,000 visits. The four lanes generated 347, 23, 437 and 100 probes respectively, including starting positions. On C the new certificates include 16.Na3 f5, 16.Na3 f6 and 16.Na3 h5. The CPU stage ranked unresolved probes by increasing (proof number + 1) / (disproof number + 1), limited each group to two and kept up to fifteen for 16.6-million-slot DFPN searches.

The hints carry no authority in replay. Each stage verifies all saved trees and builds a fresh strategy for every completed monitored position. Each strategy must pass both the array and bitboard checkers. The replay fails on a changed move list, sign, manifest or unexpected parent result. It requires Linux, C++23, GNU tools and zstd. It needs no GPU or tables.

```sh
week=bench/deterministic/week
d=$week/alternatives/d5/bd7
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$week/recovery/pawn/nh4/build.sh" "$t/bin" "$t/white"
bash "$d/replay.sh" "$t/bin" "$t/white" "$t/replay"
```

Each lane includes the original monitored histories in `roots`, the accepted and incomplete entries at all three stages in `*manifest`, and compressed trees and paths. The GPU logs are `open.tsv`, `deepen.tsv` and `forcing.tsv`. The CPU rows in `cpu.csv` record history, expansions, slots used, trees kept, pending leaves and search seconds. They omit verification time. The stages had different workloads, so their timings cannot establish a hardware speedup.

To repeat the last two discovery stages on an existing [scout service](../../../bridge/CLUSTER.md), set `OWNER` to its directory. Substitute A, B or D to test another worker. The script compares the recomputed signed outcomes and split paths with the archive.

```sh
bash "$d/retry.sh" "$t/bin" "$OWNER" "$t/replay" C "$t/retry"
```
