# Two incomplete strategies against 10.e4

**10.e4 remains open.** In both strategies Black has a verified win against every White move on move 12 except 12.Ne2. After 12.Ne2 Re8 only 13.f4 remains. The two strategies share the same forced exchanges before diverging at move 16.

```text
1.c4 Nc6 2.Qc2 f5 3.Qxf5 b5 4.Qxb5 Nb4 5.Qxd7 Kxd7
6.Na3 Nxa2 7.Rxa2 e6 8.Ra1 Bxa3 9.bxa3 Qg5 10.e4 Qxd2
11.Kxd2 Ne7 12.Ne2 Re8 13.f4 Nd5 14.cxd5 exd5 15.exd5 Rxe2 16.Kxe2
```

14.exd5 exd5 15.cxd5 reaches the same position. The replay includes both orders. In antichess the king may be captured and promotion to a king is legal.

| Position | Verified immediate responses | Outstanding |
|---|---|---|
| 11...Ne7 | Black wins 23/24 | 12.Ne2 |
| 12.Ne2 Re8 | Black wins 23/24 | 13.f4 |
| 13.f4 | White wins 10/24 | 14 Black candidates |
| 16.Kxe2 | White wins 11/17 | 6 Black candidates |
| 16...Ba6 | Black wins 19/20 | 17.f5 |
| 16...Kc6 17.dxc6 Bb7 18.cxb7 Rc8 | Black wins 4/5 | 19.bxc8=B |

The [first strategy](live.gap) continues 17.f5 Bxe2 18.Bxe2 h5 19.Bxh5 g5 20.fxg6 e.p. Ke6 21.dxe6. The [second](turn2.gap) continues 19.bxc8=B a6 20.Bxa6. Each leaves one missing Black decision in a different position. Black could also change plans earlier. The 72 Black certificates in the [bundle](forest.zst) use 68,392 choices and expand to 194,422 nodes across all roots. The [21 White certificates](composed) eliminate specific alternatives at moves 13 and 16. Their outcomes apply only to their exact histories.

## What changed in search

The [assembler](../../bridge/join.cpp) ranks partial strategies from an explored AND/OR graph. White requires every reply. Black selects a continuation. We compared four rankings on the same 287,154 histories and 56,595 checked trees.

| Ranking | States visited in selected strategy | Gaps |
|---|---:|---:|
| [One per missing decision](baseline.gap) | 55,211 | 2 |
| [Weight by pieces remaining](mat.gap) | 388,715 | 169 |
| [Same weight with reopening](wno.log) | 388,715 | 169 |
| [Reopening plus table hints](live.log) | 140,271 | 1 |

`JOIN_REOPEN=1` gives a partially explored Black decision a fallback when it still has an untried legal move. Its cost is 1,024 times the missing-leaf price capped before multiplication at 2^49. Material pricing uses 4^pieces capped at 2^56. Reopening leaves the position unresolved. This allows a promising partial strategy to survive when an adverse continuation would otherwise make its entire chain of parents unrankable. Neither the weights nor the number of gaps predicts proof time reliably.

For the last row the [Rust probe](../../../../cluster/leaf/guide.rs) tested 529 boards with at most six pieces, discouraging 42 of them. A missing table leaves a board eligible. A draw-like hint can include a cursed win or blessed loss. The [recorded scheduling exclusions](skip.fen) reproduce the ranking offline without asserting any game values. The second strategy used additional search evidence. It is outside the four-way comparison.

`join --forest` extracts separate candidate streams for specified subroots, clearing the traversal state for each. Both independent verifiers must accept every published stream. `verify-dag DIR --unfold LIMIT` converts small verified streams to full trees for the book. The replay checks the expansion limit, compares both tree checkers, imports 5,645 distinct histories into a fresh database and reads them back with matching outcomes. That count includes GPU results below. Different histories can share a board.

## Measurements

The 14 [CUDA batches](runs/) on four GB10 workers returned **5,569 verified results in 8,914 requests** including 5,291 Black wins and 278 White wins. The remaining 3,345 requests are unresolved. Batches include reattempts, selected difficult targets and related positions. The 13 hardest targets retried in w13six yielded **zero** results at 48.5 million slots each. The sum of worker times is 218.842 seconds. This excludes coordinator overhead, proof composition and final replay. No batch established 10.e4 or 2.Qc2. These measurements do not support a one-week forecast or a CPU versus GPU speed claim.

Each batch has a configuration, a compressed list of keys, four worker timings, a coverage record and every returned JSON proof. The [cluster format](../../bridge/CLUSTER.md) records rank, requests, CPU proofs, CPU milliseconds, CUDA proofs, CUDA milliseconds and worker milliseconds. The [CPU log](dfpn.log) covers 50 separate shared DFPN trials. Each pair gives key, proof number, disproof number and reuse count, then key, expansions, slots used, trees, gaps and seconds. The first three and next four trials target Black at 110M and 145M slots. Next come ten Black trials at 61.5M and ten White trials at 42M. The final eight, two and thirteen target Black at 77M, 107M and 38.1M slots. The two search methods worked on different tasks.

## Reproduce on Linux

Build the [week tools](../../build.sh) from this revision. Run from the repository root with a new output directory. Omit `compare` for the faster certificate and database checks. Both modes are offline.

```sh
p=bench/deterministic/week/recovery/ten4
w=$PWD/build/cluster-bin
bash "$p/replay.sh" "$w" build/ten4-check compare
```

To repeat a CUDA batch on a [configured fleet](../../bridge/CLUSTER.md), use a fresh run name. The fleet can reuse earlier certificates. An empty book gives a cold trial.

```sh
n=wSixteen
read -r name side mode slots root _ <"$p/runs/$n.config"
zstd -qdc "$p/runs/$n.keys.zst" >build/ten4-check/repeat.keys
./proof --run "repeat-$name" --engine "$mode" --slots "$slots" --threads 3 \
  --targets build/ten4-check/repeat.keys "$side" "$root"
```

For live WDL scheduling, build [the local guide](../forcing/guide/build.sh) and set `WDL` to a colon-separated list of local antichess table directories. The live list depends on the available files. The command assumes the comparison above has populated the inputs. The output remains a proposal until replay.

```sh
bash "$p/../forcing/guide/build.sh" build/ten4-guide
g++ -O3 -std=c++23 -march=native -DNDEBUG -I. -DJOIN_TABLES \
  "$p/../../bridge/join.cpp" build/ten4-guide/target/release/libleaf_guide.a \
  -ldl -pthread -o build/ten4-check/wjoin
root=$(cut -c1-77 "$p/live.gap")
cd build/ten4-check
export WDL WDL_PIECES=6 JOIN_SELECT=1 JOIN_COUNTER=1 JOIN_MATERIAL=1 JOIN_REOPEN=1
JOIN_LOG_SKIP=local.fen ./wjoin "$root" paths known local-dag >local.gap
```
