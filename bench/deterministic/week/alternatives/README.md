# Comparing Black defenses to 1.c4

**Black has a verified win against 15 of the 22 legal White moves after 1...Nc6.** This covers 68.2% of that decision, with 683,351 expanded proof nodes. The seven remaining choices are **2.b4, 2.c5, 2.d4, 2.g4, 2.Qa4, 2.Qb3 and 2.Qc2**. All seven must lose to establish a Black win by this route. We have no estimate for their combined difficulty.

The [Antichess Solution Explorer](https://antichess.onrender.com/#pgn=c4) lists 1...Nc6 as unresolved. We used its seven unqualified unknown replies and the tentative 1...g5 line as a discovery set. The [2.cxb5 index](https://antichess.onrender.com/#pgn=c4_b5_cxb5) guided the four alternatives within 1...b5. This survey makes no claim about historical priority.

The [1.e3 control](control/) shows why 15/22 does not predict the opening outcome. Under equal CPU limits, Black proved wins against 21 of 30 replies after 1.e3 Nc6 even though 1.e3 wins for White.

## Work below the seven open moves

- [2.b4](b4/) leaves only one possible Black reply to 3.Qc2. The [Qa8 follow-up](qa8/) narrows a White plan to five choices after 13...fxg5.
- [2.d4](d4/) shares a deeper strategy across three move orders. The [d5 benchmark](d5/) tests reusing unfinished search work after irreversible moves.
- [2.g4](../bridge/) includes a compact proof covering every response to 8...Kc6 in the tested 8.f3 line.
- [2.Qa4](qa4/) shows how the destination of a rook changes which promotion wins. The [Rc8 follow-up](rc8/) proves a bishop promotion works against all twelve replies.
- [2.Qc2](../recovery/FINISH.md) has five candidate routes. A single Black win after 4...d6 5.Qxc6 or after 4...Nb4 5.Qxd7 Nxa2 6.Rxa2 would finish that second move.

Only a proof spanning a whole second move can change the 15/22 count.

The [unfinished-state sharing trial](share/) reproduced 2.a3 in one DFPN run. Under 2.Qc2 f5 3.Qxf5 b5 it covers four White choices and leaves 4.Qxb5. The [later Qa4 work](bxc6/) extends a White line to 12 of 17 replies after 9.bxc6. A [second b4 strategy](bc6/) tests whether White can force Black to capture on every turn.

## A strategy that took three searches

After 1.c4 Nc6 2.a3, Black offers a knight on b4. White must capture with 3.axb4. The pawn's departure from the a-file makes it possible to offer a rook, so Black answers **3...c5**. White has several captures and the strategy must cover every one. One continuation begins 4.Rxa7 Rxa7 5.bxc5 Qb6.

| Starting point | Search steps | Missing histories at end | Checked win |
|---|---:|---:|---|
| Fresh library, base 9M slots | 22 | 42 | Open |
| Saved graph, base 18M | 22 | 15 | Open |
| Saved graph, base 36M | 10 | 0 | Black, 277,304 nodes |

The CPU made 361,202,791 expansions in [54 search steps](a3/trace.tsv). Each step kept replayable subtrees even when the root stayed open. The next round restored the graph, looked up its children again, then searched the missing choices. The [final proof](a3/proof.gz) includes the entire strategy. The other experimental jobs could access a GPU. This particular run needed no GPU results.

Two other Black wins give **2.b3 b5 3.cxb5 d5** and **2.h3 b5 3.cxb5 d5**. The first search had actually found both, but the extractor rejected strategies above 130,000 nodes. Raising the extraction ceiling to 2,000,000 and performing the same searches recovered [191,022 and 151,171 nodes](data/B/knight/large.gz) at unchanged expansion counts. We retained the original limit by default for reproducing older measurements. A rejected proof cannot be assigned a winner until it passes both checkers.

## Selection experiment

The direct CPU and CUDA trials started with no shared trial outcomes. Both received the same exact histories and a nominal 12M slots per target. The table reports Black wins from **these trials only**. The broader weekly search had already reached 12/22 after 2...d6. Each row starts at a separate position with White to play. For clarity, the two a6 lines include forced exchanges.

| Continuation after 1.c4 | White choices | CPU | CUDA | Combined |
|---|---:|---:|---:|---:|
| Nc6 | 22 | 12 | 9 | 12 |
| b5 2.cxb5 d6 | 22 | 9 | 7 | 9 |
| b5 2.cxb5 Ba6 3.bxa6 Nxa6 | 21 | 8 | 7 | 8 |
| b5 2.cxb5 Na6 3.bxa6 Bxa6 | 21 | 3 | 3 | 3 |
| b5 2.cxb5 e6 | 22 | 5 | 5 | 5 |
| c5 | 21 | 7 | 6 | 7 |
| g6 | 22 | 7 | 6 | 7 |
| g5 | 22 | 6 | 5 | 6 |
| a6 | 22 | 5 | 5 | 5 |
| e6 | 22 | 5 | 5 | 5 |
| c6 | 22 | 2 | 2 | 2 |
| Total | 239 | 69 | 60 | 69 |

The 1...Nc6 follow-up raised CPU capacity to 108M slots and CUDA capacity to 76M for the ten unproved replies. With the original extraction limit neither returned a certificate. The two recovered wins above narrowed the set to eight. CPU profiles 14, 13 and 8 at 108M slots returned no additional wins. The restartable search then closed 2.a3. A separate CUDA scan across the ten original gaps considered 178 Black moves and 2,215 White responses at up to 4.2M slots. We assembled 84 complete White refutations of candidate Black moves. Those refutations are compatible with a different winning Black choice in the same row.

## Comparing identical target lists

| Set | Positions | CPU verified | CUDA verified | CPU slowest worker | CUDA slowest worker |
|---|---:|---:|---:|---:|---:|
| Opening choices at 12M | 239 | 69 Black | 60 Black | 47.22 s | 2.47 s |
| [Remaining single-reply targets](../singles/) at 32M | 188 | 0 | 6 White | 161.13 s | 7.69 s |

The 188 deeper tasks were selected before these searches. We found no five-ply book hits for their assigned histories. The CPU used two native workers per machine, an empty library, scale 4 and profiles 16 and 14 respectively. CUDA used a warm resident index with `counter128` for openings and `material128` deeper down. For openings the CPU expanded 2,076,060,238 nodes and CUDA expanded 245,264,076. For the deeper sample the totals were 5,568,129,182 and 738,907,244. Different scheduling and branching policies mean that equal slot budgets do not imply equal work.

The four machines ran both programs alongside production. Times include checking certificates. They exclude bringing up the resident service. [Raw data](data/) include GNU time records in wall, user, system seconds and maximum process RSS in KiB. GPU timing includes waiting for the service. Client RSS excludes its unified memory arena. Different coverage, shared hardware and the absence of a complete opening win preclude a time-to-proof speedup claim.

## Public verification

Run from the repository root on Linux with [the main dependencies](../). The independent checkers reconstruct the full move history for each certificate. No private book or GPU is needed for replay or the three CPU rediscoveries.

```sh
p=$PWD/bench/deterministic/week
w=$PWD/build/knight-check
CERT_NODES=2000000 bash "$p/build.sh" "$w"
bash "$p/alternatives/replay.sh" "$w"
bash "$p/alternatives/knight.sh" "$w"
bash "$p/alternatives/rediscover.sh" "$w"
```

The optional second argument to `knight.sh` is a new absolute output path for a gzip file containing the 15 strategies. Archives have one row per full history, a tab, and a JSON strategy. The solver interprets `win` and `loss` relative to the side to move.

For new measurements run `paired.sh BIN OWNER RANK opening` and `paired.sh BIN OWNER RANK deep` in separate empty directories for ranks 0 through 3. Configure the same resident service, leaf index and shards as in [the parent campaign](../). `pack.sh NEW_DIRECTORY` collects the paired logs. The eight subsequent CPU repair assignments can be started with `repair.sh BIN NEW_DIRECTORY RANK`. Those assignments can also receive separately verified CUDA cuts, so a clean CPU-only repeat may follow a different path on other roots.


## Continuing the seven open lines

The four Linux workers keep running the original 1...b5 investigation while another process on each worker handles 1...Nc6. The [supervisor](supervise.sh) enforces a deadline, holds an exclusive lock and retries failed runs. The [worker](renew.sh) gives a position up to 21 DFPN steps and checks the clock at step boundaries. Every fifth visit looks for a White win. The two sides have separate saved graphs and share only replayable results. The GPU probes up to 300 missing replies and alternative moves per visit. Round logs record the count of gaps in one attempted strategy. That count can grow after switching plans.

| Rank | White second moves |
|---|---|
| 0 | g4 |
| 1 | Qb3, c5 |
| 2 | Qa4, b4 |
| 3 | Qc2, d4 |

The supervisor accepts the directory from a completed `repair.sh` run or a fresh path. Set `END` to an absolute Unix deadline. Configure the server and leaf index as in the parent campaign or export `USE_GPU=0` for CPU only. The worker waits if available RAM falls below 41,500,000 KiB or free disk falls below 158,000,000 KiB. The published 15 wins were already complete when this extension started.

```sh
bash "$p/alternatives/supervise.sh" "$w" "$owner" "$state" "$rank" "$END"
```

Place a file named STOP in the state directory for a controlled pause. Reuse the directory and remove STOP to resume. Each move keeps a local strategy database and a timeline containing timestamp, visit, move history, target, steps, sign, proof size, remaining gaps, graph size, database hits and insertions from the last reconstruction. Only a checked whole-position certificate can create `verdict.gz`.

The [collector](tally.sh) accepts zero or more absolute paths to distinct additional verdict archives. It rejects duplicate or extraneous histories. It attempts to construct a self-contained win for Black at 1.c4 only if every White reply loses. A win for White at any one reply rules out 1...Nc6 alone. On a second GB10, the clean [rediscovery](rediscover.sh) reproduced all three larger certificates byte for byte.

```sh
bash "$p/alternatives/tally.sh" "$w" "$PWD/coverage-new"
bash "$p/alternatives/test.sh" "$w"
```

The offline test verifies the baseline, injects a duplicate history, runs a bounded CPU worker twice with a pause between runs, and checks the resulting database.
