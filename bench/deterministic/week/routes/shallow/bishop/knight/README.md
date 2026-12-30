# The 8.Nxh3 line after 3.Qa4

**13.Bh3 is still open.** These 14 new White wins test a counterstrategy to the Black plan in the [previous experiment](../). They cover 23,124,850 states and 14,589,758 White decisions when counted separately. Some states occur in several certificates. No coverage percentage or game value follows from that sum.

The stem is **1.c4 b5 2.cxb5 d6 3.Qa4 Nc6 4.bxc6 Nh6 5.Qxa7 Rxa7 6.a3 Rxa3 7.bxa3 Bh3 8.Nxh3 g5 9.Nxg5 Rg8 10.Nxf7 Rxg2 11.Bxg2 Kxf7 12.Bf1 Qc8 13.Bh3 Qxh3 14.Rg1 Qxa3 15.Nxa3**. White has already beaten ten of thirteen Black replies here. The three remaining moves are 15...Ng4, Ng8 and Bg7.

| After 15.Nxa3 | White wins | Uncovered Black moves |
| --- | --- | --- |
| 15...Ng4 16.Rxg4 | 12/13 | Bg7 |
| Then 16...Bg7 17.Rxg7 Kxg7 18.Bb2 | 6/12 | e5, Kg8, Kf8, Kf7, Kg6, Kh6 |
| 15...Ng8 16.Rxg8 Kxg8 17.d4 | 8/10 | Bh6, e5 |
| Then 17...Bh6 18.Bxh6 | 3/7 | d5, e5, Kh8, Kf7 |
| 15...Bg7 16.Rxg7 Kxg7 17.Bb2 | 2/13 | Eleven replies, including Kg8 |

The two Bb2 rows differ by a black knight. The [coverage check](replay.sh) generates every legal reply and requires a verified win at the exact history for it to count. See the [remaining histories](missing). The rows are nested. Closing the six gaps in the second row would give a candidate for the whole **15...Ng4** line. Closing all three 15th moves would refute **12...Qc8**, leaving alternative Black strategies to test.

## How the new wins were found

* **16...Kg8** after 15...Ng4 16.Rxg4 failed a 29.9M-slot search in the preceding experiment. The new strategy plays 17.Rxg8. Black's e-, d- and h-pawn moves can change order around 18.Rxf8. Reusing the continuations after the first pawn move let us cover all seven Black replies. The combined proof has 1,524,883 states.
* **16...Bh6** falls to 17.Bb2 Bxd2 18.Kxd2. A hard reply was 18...e5 19.Bxe5 dxe5 20.Rg8 Kxg8 21.Rg1 e4 22.Rxg8 e3. At 23.Kxe3 we used a separate line for 23...h6 and ...h5. White chooses 24.Nc2 against the first and 24.Nc4 against the second. Replay covers 4,638,811 states and up to 224 further plies from 16...Bh6.
* **18...d5 and ...h6** after the delayed Bb2 share a continuation. Both 18...d5 19.Bxg7 h6 20.Bxh6 d4 and 18...h6 19.Bxg7 d5 20.Bxh6 d4 reach the same placement. We changed the prefixes on suggested moves, then replayed both strategies separately. This matters when earlier pawn moves, en passant or repetitions differ.
* **17...Kg7** after 15...Ng8 16.Rxg8 Kxg8 17.d4 is a White win via 18.Bg5 against all eleven replies. The proof has 2,870,288 states, 1,807,609 decisions and a maximum of 186 more plies.

The last example illustrates the cost of early table exits. In the 18...Kf7 branch, proposals `zr4` and `zr7` stopped at five pieces. Completion spent 108.72 seconds and reached a 45M-step limit. The saved prefix contained 22 deferred decisions. Resuming for another 67M steps in 79.68 seconds still produced no complete certificate. Searching those same two histories to four pieces with profile 16, scale 3 and 52.5M slots (`zp1` and `zp2`) took 2.39 and 2.71 seconds. We then merged all eleven replies at the parent. This broader completion took 35.52 seconds, excluding discovery and independent checks. This is a case study with different search budgets and different starting depths. It cannot establish a general speedup.

## Verify without tablebases

Run from the repository root on Linux with a C++23 compiler, SQLite development headers, Bash and zstd.

```bash
week=bench/deterministic/week
d=$week/routes/shallow/bishop/knight
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$week/recovery/pawn/nh4/build.sh" "$t/bin" "$t/white"
bash "$d/replay.sh" "$t/bin" "$t/white" "$t/checked"
```

The replay first checks the earlier package, then decodes the move ranks and uses both the array and bitboard verifiers. The [first](first.tsv), [second](second.tsv) and [third](third.tsv) manifests list label, full history, stream presence, expanded tree nodes, distinct states, White choices and longest continuation in plies. The [timing](replay.time) gives elapsed seconds, user seconds, peak resident KiB and exit code on a shared GB10.

## Search and completion

[frontier.cpp](frontier.cpp) splits an unfinished White pilot search. At a White choice it follows the child maximizing the opponent's estimated proof cost divided by disproof cost, adding one to each estimate. It enumerates every Black reply, including moves missing from the search graph. A solved subgraph supplies proposed choices, and a depth cutoff produces a history requiring fresh search. No proposal or unfinished graph counts as a win.

[254 pilot runs](pilots.tsv) and [68 frontier runs](frontier.tsv) record both successful and stalled searches. The [completion log](finish.tsv) contains successful runs including subproofs later merged into larger ones. The different stages overlap in both work and elapsed time. Profiles and slot budgets are for one low-priority CPU process at a time, with up to four concurrent processes. Search uses local WDL and DTZ data, six-piece pruning, a reset search depth of 14, deferred missing positions and a path limit of 511. Alternative completions using other table collections can differ.

To try the splitter and regenerate the 17...Kg7 strategy from the [archived plans](plans.zst), first set `WDL` to the absolute table directories described in the [pilot guide](../../../../recovery/strike/ten-g3/pilot/). The optional commands require the Rust toolchain for the leaf guide.

```bash
p=$week/recovery/strike/ten-g3/pilot
bash "$p/build.sh" "$t/pilot"
bash "$d/build.sh" "$t/pilot" "$t/frontier"
read -r key cut slots profile scale height < "$d/example"
"$t/frontier" "$key" "$cut" "$slots" "$profile" "$scale" "$height" "$t/tasks" >"$t/choices"
bash "$d/regenerate.sh" "$t/pilot" DU "$t/rebuilt"
```

The example is the `J5b` row. With the discovery tables its root search stopped at 28.6M slots with five tasks. All five gave four-piece plans in separate 16.6M-slot searches, feeding the verified 16...Kg8 parent. The optional regeneration checks the rebuilt White strategy against both verifiers and compares its counts to the archive.
