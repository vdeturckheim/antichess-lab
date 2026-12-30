# The sacrifice on h5

**White has a verified win against 11 of the 15 replies to 15.Bh5.** Start with the [second move-13 history](../../../thirteen) via 8.gxh3 and 12...Qh4. Continue 13.Bh3 Qxg4 14.Bxg4 Be7 15.Bh5. Four Black defenses remain open. This is a counterstrategy to a candidate Black proof. Proving all 15 replies would rule out 14...Be7 on this path. It would leave other Black moves at move 14 and earlier.

| White decision | White wins | Unresolved Black moves |
|---|---:|---|
| 15.Bh5 | 11/15 | 15...Kd7, Kd8, Kf7, g6 |
| 15...Kd8 16.Bg6 hxg6 17.Nh3 | 10/12 | 17...Kd7, Bg5 |

The second row is inside one open reply in the first row. [Missing histories](open) carry no outcome. No time limit or search score determines a result.

## The rook defenses

After **15...Rf8** White plays 16.Bxe8. There are two compulsory captures for Black.

* **16...Rxe8** reaches the same position as 15...Rh8 16.Bxe8 Rxe8. The White plan continues 17.h4 Bxh4 18.Rxh4 Rxe6. Both incoming histories were checked.
* **16...Rxf2 17.Kxf2** demanded all ten Black replies. The longest search went through 17...h6 18.Bh5 g6 19.Bxg6. Splitting those seven replies let a separate worker handle six while the last worker explored 19...h5 20.Bxh5. The latter pilot first exhausted 147 million slots and then reached four-piece exits with 174,874,264 expansions at a 249 million slot budget. Replacing the table exits with finite moves and replaying this branch yielded 1,363,719 states and height 194 from 19...h5.

We combined 21 independently verified streams and three small trees under 15...Rf8. Shared boards may receive a shorter move during assembly, so component heights can exceed the height of a new parent strategy. The resulting White proof covers 3,746,246 states and 2,397,539 White decisions, with height 190. A second example of reuse occurs after **15...Kf8 16.h4 Bxh4 17.Rxh4 Kf7 18.exf7**. After ...Rc8, ...Rd8 or ...Rh8 the same 19.f8=N Rxf8 position lets one strategy cover three continuations.

## Replay

From the repository root on Linux with C++23, SQLite headers and zstd, use the independent array and forward-clock bitboard verifiers. The standard White tools can also be used directly in place of the forward directory. The proof files require no tablebases.

~~~bash
week=bench/deterministic/week
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$week/recovery/pawn/nh4/build.sh" "$t/bin" "$t/white"
bash "$week/bridge/forward/build.sh" "$t/forward"
ln -s "$t/white/verify" "$t/forward/verify"
bash "$week/routes/shallow/bishop/pawn/bh5/replay.sh" "$t/bin" "$t/forward" "$t/check"
~~~

The script generates all legal children for each decision, sorts full keys bytewise, loads each numbered move stream and compares both verifiers on the original history. [Verified rows](verified) list decision, history, sign, unfolded visits, distinct states, decisions and maximum remaining plies. Every sign is +1 with White to move. The sum of separate state counts is 8,871,756 for Bh5 and 7,818,728 for Nh3. These counts include overlap between proofs.

## Measurements

* [Splitter records](splits.tsv) give batch, [standard](../../../../../shortcut/) or [prefix-aware](../../../../merge/nf3/next/) splitter, slots, profile, scale, extraction depth, position key, expansions, slots used, trees, gaps and elapsed seconds. Each search targeted White. The command format is `split KEY white SLOTS PROFILE SCALE DEPTH PENDING`.
* [Pilot records](pilots.tsv) follow the [parent layout](../) for White, including exhausted attempts. Four-piece exits, six-piece pruning, 45M guide steps, reset depth 14 and first-choice merge were used for local completions. [Kd8](kd8.tsv) and [Rf8](rf8.tsv) record separate workers at profile 13, scale 4, four-piece exits and six-piece pruning. The former used 51.9M slots and 45M completion steps. The latter used 126M slots and 135M completion steps with reset depth 42.
* Each worker row gives key, PN, DN, expansions, used slots, reuses, probes, known probes, pilot timing, guide steps, distinct stored plans, states, decisions, guide microseconds, completion timing, array timing and bitboard timing. A timing block is wall seconds, user seconds, maximum KiB and status. [Assembly](assembly.time) uses those blocks for the initial ten wins at Bh5, ten wins at Nh3 and the additional Rf8 win. Phase v is the array verifier. Phase b used the ordinary bitboard checker for the first two groups and forward clock propagation for Rf8. [Replay](replay.time) measures the complete offline pass on one shared GB10 worker.
