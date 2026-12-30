# Offering the king on move 14

**White beats ten of the fifteen legal moves after 14...Kd7 15.cxd7.** Both verifiers replayed the moves from the initial board. The five remaining Black moves are **15...Re8, ...d5, ...e5, ...e6 and ...f6**. Any one could still work. This experiment tests an alternative to [14...h5](../nb5/). It does not settle 3.a4.

```text
1.c4 b5 2.cxb5 d6 3.a4 Nc6 4.bxc6 Nh6 5.g4 Nxg4 6.Qc2 Nxf2
7.Qxh7 Rxh7 8.Kxf2 Rxh2 9.Rxh2 Bh3 10.Rxh3 Qc8 11.Raa3 Qxh3
12.Rxh3 Rc8 13.Rh6 gxh6 14.Na3 Kd7 15.cxd7

8  . . r . . b . .
7  p . p P p p . .
6  . . . p . . . p
5  . . . . . . . .
4  P . . . . . . .
3  N . . . . . . .
2  . P . P P K . .
1  . . B . . B N .
   a b c d e f g h
Black to move
```

The pawn captured Black's king. This is legal and compulsory. It also put the pawn one capture away from promotion. The five choices of promotion have sharply different consequences.

| Black move | Verified White answer | What follows |
|---|---|---|
| 15...h5 | **16.dxc8=N only** | The other four promotions lose. |
| 15...f5 | **16.dxc8=N or 16.dxc8=K only** | Bishop, rook and queen lose. |
| 15...a5, ...a6, ...c5 or ...c6 | 16.dxc8=N | Rook and queen lose. King and bishop remain open. |
| 15...Bg7 | 16.dxc8=Q | One winning promotion suffices. |
| 15...Ra8 | 16.d8 with any promotion | The only capture is 16...Rxd8. The same stream passes all five full histories. |
| 15...Rb8 or ...Rd8 | 16.b3 | The archive also proves 16.b4 against ...Rb8 and 16.d4 against ...Rd8. |

The [coverage rows](coverage) give the UCI move, legal White choices, Black wins, White wins and unknowns. The [CUDA screen](rounds.tsv) evaluated all 130 choices and produced 51 verified Black wins and 12 White wins. Nine additional [White strategies](wins/) cover [13 histories](signed), with 20,227,043 states summed across replays. Repeated positions count in each replay. This total cannot estimate opening progress.

## How far does bishop promotion get?

After 15...e5, the four known losing promotions leave only 16.dxc8=B. White beats six of eleven replies there. The [remaining histories](open17) also cover 16.dxc8=B after 15...d5 and ...e6, where White beats seven and three moves respectively. The two orders of ...d5 and ...e6 around promotion converge. The [same White strategy](verified17) passes both histories, with 5,636 states each.

## Measuring the cost of table-assisted proofs

A fast proposal can require a long completion. We tested four positions with five-piece and four-piece exits on a Linux GB10 running other searches. The five-piece proposals all reached the completion budget with unfinished branches. The four-piece searches produced verified wins on all four.

| Line | Five-piece completion limit reached after | Four-piece search + completion + both checks |
|---|---:|---:|
| ...a5 and knight | 134.00 s | 41.35 s |
| ...f5 and king | 188.30 s | 46.38 s |
| ...f5 and knight | 258.63 s | 70.16 s |
| ...h5 and knight | 187.72 s | 79.07 s |

The right column sums separately timed stages. Neither queue time nor failed attempts are included. These are selected cases with different slot budgets. The profiles also changed for ...a5 and ...h5. Use these results to prioritize retries after a costly completion. They cannot establish a general speedup for four-piece exits.

[Search rows](search.tsv) record the suffix following 15.cxd7, slot limits, proof numbers, expansions, slots used, reuses, table probes, hits, time, memory and emitted plan lines. The 40 pilot runs expanded 701,868,901 positions. [Completion rows](finish.tsv) use the same suffixes. The step limit, wall and user seconds, peak KiB, exit status, missing table names, lines written, deferred lines, steps, states and verifier seconds refer to a single trial. Exit 2 here means an exhausted step budget. The pooled runs repeat the initial plan from `shorter` for ...c6 and `wa` for ...h5.

## Reusing local tables

We collected [68 table names](requests) from incomplete searches. A scan found 31 on the same machine outside the active table paths. Other workers supplied 11 more. We checked file digests before using the copies. The repository contains [checksums](extras.sha256) only. The first scan after staging four remote copies took [12.02 seconds](pool.time). Adding the other seven brought the pool to 42. The remaining 26 files were unavailable in these project directories.

On ...h5 this reduced distinct misses in the same five-piece plan from 38 to 26. It still exhausted 55 million steps. On ...c6 the four-piece plan produced a byte-identical proof in both runs. Completion took 19.11 s and 16.35 s. The first run already had 28 of the recovered files available and neither missed any requested table. Timing differences on these two runs do not establish a benefit from extra tables.

`pool.sh` finds files matching the local probe log and writes a separate directory of symbolic links. It checks filename and length, leaving validation of the winning strategy to the independent verifiers. Run it on Linux with GNU find and absolute source directories. Retain the original files.

```bash
bash "$d/pool.sh" "$t/pool" "$TABLE_DIR" "$OTHER_TABLE_DIR" <finish.log
export WDL="$WDL:$t/pool/tables"
```

## Replay without any tables

Run from the repository root on Linux with Bash, C++23, zstd and the weekly build dependencies.

```bash
w=bench/deterministic/week
d=$w/armsprint/bh3/king
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/week"
bash "$w/recovery/pawn/nh4/build.sh" "$t/week" "$t/white"
bash "$d/replay.sh" "$t/week" "$t/white" "$t/root"
bash "$d/reply.sh" "$t/week" "$t/white" "$t/next"
bash "$d/test-pool.sh" "$t/fixtures"
```

The main replay took [42.04 seconds](replay.time) including compilation of the rank decoder. The second script checks 23 more White trees from a [second CUDA screen](rounds17.tsv), the three small streams, and both histories of the shared board. A certificate starting after White's chosen move has a negative result for the side to move. The verifier regenerates all legal Black replies.

For a search replay, build the [pilot tools](../../../recovery/strike/ten-g3/pilot/) with `PILOT_CACHE=1` and set `WDL` to local tables. For example, the four-piece knight win against ...h5 used the commands below. The search can change with the available tables.

```bash
p=$w/recovery/strike/ten-g3/pilot
PILOT_CACHE=1 bash "$p/build.sh" "$t/pilot"
key=$(head -1 "$d/../residual" |cut -c1-109)e8d7c6d7h6h5d7c8n
export PILOT_SIDE=white PILOT_SIGN=-1 PILOT_PRUNE=6 WDL_PIECES=6
export PILOT_PATH_LIMIT=511 PILOT_RESET_DEPTH=20 PILOT_DEFER_MISSING=1
"$t/pilot/pilot" "$key" 4 53000000 13 4 >"$t/plan"
"$t/pilot/finish-small" "$key" "$t/plan" 56000000 "$t/result"
printf '%s\t1\n' "$key" >"$t/manifest"
"$t/white/verify" "$t/result" <"$t/manifest" >"$t/sign"
"$t/white/verifybits" "$t/result" <"$t/manifest" |cmp - "$t/sign"
```

## Reusing moves

The [paired completion experiment](reuse/) uses another rook line to accelerate the proof against ...a6. Both resulting streams pass both independent verifiers.
