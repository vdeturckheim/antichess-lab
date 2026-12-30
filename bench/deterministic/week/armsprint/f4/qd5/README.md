# Two ways to recapture on f7 after 12.Qxd5

**Both Black plans remain open.** After **1.c4 b5 2.cxb5 d6 3.f4 g5 4.fxg5 Nc6 5.bxc6 e6 6.b4 Qxg5 7.Qa4 Qxg2 8.Bxg2 a5 9.bxa5 Rxa5 10.Qxa5 d5 11.Bxd5 exd5 12.Qxd5 Nh6**, White must play 13.Qxf7. Black can take the queen with either the knight or the king.

For one concrete reversal, the [16.Ng5 experiment](ng5/) shows why two apparently promising alternatives to 15...Be7 both lose. Each gave 19 quick wins for Black out of 20 legal replies. White wins with the remaining move in both cases.

| Black reply | White options | Black wins verified at move 14 | White replies requiring work | Gaps in this strategy |
|---|---:|---:|---|---:|
| 13...Nxf7 | 17 | 16 | Nh3 | 8 |
| 13...Kxf7 | 17 | 15 | Nh3, h3 | 3 |

The knight recapture looks better if we count only immediate wins. Following each strategy to the next critical decisions reverses the ranking. These counts describe remaining work. The gaps differ in difficulty and either side can change plans. A verified Black win at every gap on **one** route could establish 12...Nh6. That would still leave earlier branches of the 3.f4 opening to solve.

## The three gaps after 13...Kxf7

* **14.Nh3 Bxh3 15.Rf1**. Black beats all 14 other legal moves here. The next two captures are forced, 15...Bxf1 16.Kxf1. A search with 80.1 million slots after 16.Kxf1 left 98 pending paths under its provisional choices.
* After **14.h3 Bxh3**, White can play 15.Rxh3, but 15...Bd6 forces 16.Rxh6 and Black wins. The other capture, **15.Nxh3 Be7**, leaves 20 possibilities. Black beats 18. The first hole runs through **16.a3 Bxa3 17.Nxa3 Rc8 18.Kf2**. The two other recaptures on a3 and 20 of the 21 moves after ...Rc8 lose.
* **16.Ba3 Bxa3 17.Nxa3 Rg8 18.Rg1** is the second hole under 15...Be7. Black beats the other 20 replies to ...Rg8. The boards after 17.Nxa3 differ in which White piece was sacrificed, so we cannot directly share a result.

## The eight gaps after 13...Nxf7

Against **14.Nh3 Bxh3**, Black beats seven White replies directly. Of the remaining eight, three have further support.

| White choice and selected continuation | Checked Black wins | Missing |
|---|---:|---|
| 15.Kf1 Bxf1 16.Rxf1 Nh6 17.Rxf8 Rxf8 | 11/12 | 18.e3 |
| 15.e3 Kd7 16.cxd7 Bxd7 | 16/17 | 17.Kf2 |
| 15.e4 Bf5 16.exf5 Ng5 | 16/17 | 17.Kf2 |

The other five holes are 15.a3, 15.a4, 15.Ba3, 15.Kf2 and 15.Rf1. The [exact histories](gaps) are ordered by UCI key. For every Black move in both proposed plans, [coverage](coverage) lists its full history, legal White replies, Black wins at that child, and children with further partial work. The last column does not count as solved.

## Replay on Linux without tablebases

```bash
week=bench/deterministic/week
d=$week/armsprint/f4/qd5
t=$(mktemp -d)
bash "$week/build.sh" "$t/bin"
bash "$d/replay.sh" "$t/bin" "$t/check"
```

Replay requires Bash, zstd and the C++23 week tools. It checks 31 [trees](trees.zst) with 1,560 expanded nodes and 125 [DAGs](decisions.zst) with 18,308 states and 7,428 decisions summed by root. Both verifiers must agree on the complete histories. [Tree signatures](tsign) contain history, mover outcome and expanded nodes. [DAG signatures](sign) add state count, decision count and maximum plies. Replay then regenerates the legal replies on the paths to those wins and checks both gap lists. No evaluation or table value is an exit. The [timing](replay.time) covers replay with prebuilt tools.

## Repeating the search

The four [scout](scout4.tsv) timing logs include the wider shared GPU batches. Only doubly checked trees from round group four at 14th moves on the two selected prefixes enter the archive. [CPU trials](discovery.tsv) include unfinished proposals. The splitter follows a Black choice and leaves every unresolved White response explicit. A zero in a search log is insufficient for a result. The [completion measurements](methods.tsv) list label, key, proposal paths, guide steps, plans, states, decisions, completion microseconds, completion timing and array replay timing. Timing groups are elapsed seconds, CPU seconds, peak RSS in KiB and exit code.

With local endgame tables, Rust and the [pilot tools](../../../recovery/strike/ten-g3/pilot/), export WDL as a colon-separated list of absolute table directories. This example adapts the [White splitter](../../../routes/shallow/bishop/knight/) in a temporary build directory and reproduces the 14.Nh3 search after the king recapture. The optional regeneration uses the saved [paths](plans.zst) to build all 125 streams and checks them independently. Table coverage can change the proposed moves.

```bash
bash "$week/recovery/strike/ten-g3/pilot/build.sh" "$t/pilot"
bash "$d/frontier-build.sh" "$t/pilot" "$t/frontier"
export PILOT_SIDE=black PILOT_SIGN=1 PILOT_PRUNE=6 WDL_PIECES=6
k=$(cat "$d/key")g8h6d5f7e8f7g1h3
"$t/frontier" "$k" 4 37400000 16 3 4 "$t/gaps" >"$t/paths"
bash "$d/regenerate.sh" "$t/pilot" "$t/bin" "$t/rebuilt"
```
