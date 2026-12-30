# Black wins after 16.Na3

**16...bxa3** wins. The [independently checked strategy](result.tsv) visits **3,015,007 states** and contains 1,891,115 Black decisions. The longest continuation is 234 plies.

```text
1.c4 Nc6 2.b4 Nxb4 3.Qa4 Nxa2 4.Qxa7 Rxa7 5.Rxa2 Rxa2
6.Bb2 Rxb2 7.e3 Rxd2 8.Kxd2 c5 9.Kc3 Qc7 10.Kb4 Qxh2
11.Rxh2 cxb4 12.Rxh7 Rxh7 13.c5 b6 14.cxb6 Ba6 15.Bxa6 Rh5
16.Na3 bxa3
```

Combined with [16 earlier alternatives and 16.Bb5](../bb5/), this proves Black wins against **18 of 19** White choices at the position **after 15...Rh5**. Only **16.Nh3** remains outside this set. Earlier White moves and other Black replies are separate decisions. In particular, 9.Kc3 and 1.c4 remain open.

## How the proof reached move 16

After 16...bxa3, White has 16 moves. The resident CUDA scout returned 14 compact proofs. All passed array and bitboard replay. The two other moves called for different approaches.

* **17.Bb5 Rxb5** reaches the same board as 16.Bb5 Rxb5 17.Na3 bxa3. Nine verified searches from [that proof](../bb5/) cover the next White moves. We replayed them under the receiving history. A single earlier change to a reversible move can affect repetition safety.
* **17.Nh3 Rxh3 18.gxh3** led to a [3,432-path plan](plan.zst) ending at five pieces. We split at 450 lines, then 39 and finally two where searches still failed. The respective rounds yielded **63 of 65**, **108 of 112** and **74 of 77** checked components. The 245 successful streams and nine transferred streams together still left four gaps when joined. This illustrates why counts of search tasks do not translate to proof coverage. Two apparently separate branches can share a dependency.
* We proved the missing continuations independently. One proof began just before a forced recapture and supplied the needed suffix. It took [93.82 seconds](extra1/time), with 2,287,734 states. Three smaller strategies have 5, 104 and 2,397 states. All four use a four-piece exit. After incorporating them we joined the entire strategy and verified the exact history with both checkers. The [reconstruction](replay.time) took 93.23 seconds and 849,152 KiB peak RSS. This excludes the search trials.

## Reproduce

Start with the [parent build instructions](../#reproduce-on-linux). Verification requires no tables or GPU. The first command regenerates the partitions and checks assignments, the second rebuilds the winning strategy including the two difficult branches. The third enumerates the full move-16 inventory and verifies the graph and tree witnesses. This [audit](audit.time) took 86.02 s.

```bash
bash "$d/na3/splits.sh" "$t/splits"
bash "$d/na3/replay.sh" "$t/tools" "$t/na3"
bash "$d/na3/audit.sh" "$t/tools" "$t/audit16"
```

For fresh worker searches, use [work.sh](../work.sh) with side `black` and the files in `$t/splits`. Each row below is one round. Within the round a worker only retries a job when earlier profiles fail.

| Files | Ranks within file | PROFILES | STEPS |
|---|---|---|---:|
| na17 | 0 to 3 | `3.13.6.8700000.5 3.14.5.22800000.5 4.14.6.11200000.5` | 10200000 |
| ntry1, ntry12 | 0 | `3.13.6.8700000.5 3.14.5.22800000.5` | 10200000 |
| mi1, mi9, mi12, mi3 | 0 | `3.13.6.2700000.5 4.14.6.4200000.5 3.14.5.16400000.6` | 11200000 |

The directory names identify the physical rank running each single-worker file. The [split script](splits.sh) records the mapping. The records cover the selected reconstruction, excluding redundant searches such as a second cut of a job that later completed on its original worker. The CUDA scout used counter128 and 210000, 1280000 and 5520000 slots. The first worker also screened 16.Nh3 Rxh3 17.gxh3 in this batch. GPU timing reflects client wall time, including queueing. Its RSS excludes the resident server. The five-piece seed used rank 3, 57.8 million slots, profile 14, scale 6 and pruning through six pieces. Use the individual `extra*/request.tsv` files with the [pilot](../..), Black to win, six-piece pruning on extra1 and five on the other three. No table data is embedded here.
