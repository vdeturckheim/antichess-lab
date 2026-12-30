# Six replies to 19.Rxb1

White wins against **six of eleven** legal Black replies in each of [two histories](roots). Five replies are outside this archive. Either history still needs a strategy against every remaining Black move before it can support a White win at 19.Rxb1.

The [9...g5 investigation](../) reaches this position by

```
 1.c4 b5       2.cxb5 d6      3.a4 Nc6        4.bxc6 Nh6
 5.g4 Nxg4     6.Qc2 Nxf2     7.Qxh7 Rxh7     8.Kxf2 Rxh2
 9.Rxh2 g5    10.Bh3 Bxh3    11.Rxh3 Bh6     12.Rxh6 Rc8
13.Rxd6 Qxd6  14.Ke3 Qxd2    15.Kxd2 Rd8     16.Kd1 Rxd1
17.Bxg5 Rxb1  18.Bxe7 Kxe7   19.Rxb1
```

With **14.Ke1** the king still captures on d2. Both histories reach the same board after 19.Rxb1 with Black to move and a halfmove clock of zero. Antichess permits 16...Rxd1 to take the king. A subsequent win requires White to shed the remaining pieces or have no legal move.

| Black reply | States | White decisions | Longest line in plies |
|---|---:|---:|---:|
| a5 | 3,838,841 | 2,391,253 | 172 |
| Kd6 | 30,483 | 18,426 | 100 |
| Kd7 | 1,168,458 | 721,383 | 146 |
| Kd8 | 3,013,164 | 1,869,254 | 166 |
| f5 | 3,265,476 | 2,038,012 | 162 |
| f6 | 4,685,072 | 2,894,840 | 174 |

The six separate checks sum to 16,001,494 states and 9,933,168 decisions. They can overlap. The second history reuses these decisions. The [five missing replies](open) are **a6, Ke6, Ke8, Kf6 and Kf8**. This is a snapshot of coverage, with no outcome assigned to any of those replies.

## Offline replay

Run on Linux with C++23 and zstd. No tablebases, network connection or GPU are needed for replay.

```bash
week=bench/deterministic/week
d=$week/armsprint/g5/rxb1
t=$(mktemp -d)
bash "$week/build.sh" "$t/week"
bash "$week/recovery/pawn/nh4/build.sh" "$t/week" "$t/white"
bash "$d/replay.sh" "$t/week" "$t/white" "$t/result"
```

The [script](replay.sh) reconstructs 49,767,150 bytes of move streams from 5,453,152 bytes of compressed move ranks. It enumerates legal replies separately for the two full histories. Both independent verifiers must accept each reconstructed strategy in both histories. The [reference rows](sign) contain full key, result for the mover, expanded node visits, states, White decisions and maximum continuation in plies.

For joins use `result/streams/1.dag` through `6.dag` in table order with `result/manifest` for 14.Ke3 or `result/manifest.2` for 14.Ke1. Files `remaining` and `remaining.2` list the uncovered full histories. The outputs for the first history use the original prefixes. The replay replaces the prefix on the second and verifies from the start.

## Search and measurements

We searched all eleven replies after 14.Ke3 at a four-piece cutoff with 28.9 million slots, profile 13, scale 4. Five strategies completed. At profile 14, scale 0, a 102 million slot trial added **19...f6**. Two 103 million slot trials after Kf6 and Kf8 yielded no strategy. Neither failure adjudicates the position.

* [Pilot rows](pilots.tsv) give move, cutoff, slots, profile, scale, path count, proof and disproof numbers, expansions, slots used, reuse count, WDL probes and hits, extracted states, extracted decisions, pilot microseconds and one timing group. Dashes mark missing extraction figures.
* [Completion rows](finish.tsv) give move, guide steps, plan entries, states, decisions, completion microseconds and three timing groups in order for completion, array verification and bitboard verification.
* Each timing group gives elapsed seconds, user seconds, peak KiB and exit status. Measurements come from shared machines. Individual times exclude work on alternative searches and the replay of the second history.
For the six successful rows, the pilot times add to 67.06 seconds. Completion adds 216.49 seconds, and the original checks add 29.03 seconds. These are sums over separate runs, some concurrent. All fourteen pilot attempts together account for 266.93 seconds by the same convention.

The archived [10,777 pilot paths](plans.zst) are optional search inputs. To repeat one case, export `WDL` as a colon-separated list of absolute paths to antichess WDL and DTZ tables, then use the [pilot build](../../../recovery/strike/ten-g3/pilot/). Search also needs Rust. Different local tables or search builds can change search outcomes.

```bash
PILOT_CACHE=1 bash "$week/recovery/strike/ten-g3/pilot/build.sh" "$t/pilot"
bash "$d/regenerate.sh" "$t/pilot" e7d6 archived "$t/from-paths"
bash "$d/regenerate.sh" "$t/pilot" e7d6 fresh "$t/from-search"
cmp "$t/result/streams/2.dag" "$t/from-paths/built/1.dag"
cmp "$t/result/streams/2.dag" "$t/from-search/built/1.dag"
```

Both modes reproduced the same Kd6 move stream byte for byte in our test.

The separate [full replay measurement](replay.time) covers a single invocation of replay.sh at low priority, including compilation of the rank decoder, decompression and both standard checks on both full histories. The timing group uses the same four fields as the search measurements. This replay excludes the initial build of the verification tools.
