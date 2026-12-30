# A single gap after 12.Re3

Follow [9.Rxh2 Bd7 10.cxd7 Kxd7 11.Ra3 Kc6](../bd7/). The new White choice **12.Re3** now beats 20 of the 21 legal Black moves. **12...Qb8 is unresolved in this package.** A solution here could remove ...Bd7 from this line of the Black opening proof. It would still leave other Black ninth moves.

The original sample supplied 16 White wins after 12.Re3. Four more Black replies have now been beaten.

| Black reply | Checked White continuation |
|---|---|
| 12...g5 | A direct 3,618,428-state win |
| 12...f6 | 13.Rxe7 wins against ...Qxe7 and ...Bxe7. The latter takes 7,701,544 states. |
| 12...Rb8 | 13.Rxe7 Rxb2 14.Rxf7 Rxd2 leads to a 5,614,907-state win. Both alternative captures on e7 and 14...Rxb1 also lose. |
| 12...Kb5 | 13.axb5 beats all 17 replies. After 13...c6, 14.bxc6 beats all 18 replies. The joined White strategy has 6,091,000 states, 3,820,418 decisions and depth 200. |

After 12...Kb5, the other capture 13.Rxe7 loses to ...Bxe7. In the strategy that works, 13.axb5 **Qe8, Qd7 or Qb8** can all lead to 14.Rxe7 Qxb5. One stream with 656,689 states passes replay from all three histories. This reuse saved two searches. Counts for the joined strategy and its component graphs overlap.

## The remaining route

After 12...Qb8 13.Rxe7 Qxb2 only 14.Rxf7 remains viable. Then 14...Qxd2 is the only uncovered reply. Black wins against 15.Nxd2, 15.Bxd2, 15.Rxg7 and 15.Rxf8. The [ladder](ladder.tsv) leaves **15.Rxc7 Kxc7**. White wins against both queen captures on e2 and c1. This boundary describes only the certificates here. Work below it is separate.

A further [probe](rh4/key) follows 16.Nxd2 g5 17.Rh4 gxh4. The last capture is forced. The probe uses 870,000 slots per reply, White target with profile 13 and scale 4. Among 322 positions it found 143 checked strategies. Black refutes ten of the 19 legal White moves. The remaining moves have no outcome from this probe.

## Independent checks

Use Bash on Linux with C++23, SQLite development headers and zstd. Run from the repository root. No tablebases are required for verification.

```bash
week=bench/deterministic/week
d=$week/armsprint/nh6/today/finalreply
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/tools"
bash "$week/recovery/pawn/nh4/build.sh" "$t/tools" "$t/white"
JOBS=3 bash "$d/replay.sh" "$t/tools" "$t/white" "$t/check"
bash "$d/assemble.sh" "$t/white" "$t/check" "$t/kb5"
bash "$d/rh4/check.sh" "$t/tools" "$t/rh4"
```

The main replay checks 91 fresh JSON trees and 35 earlier ones, plus 13 graph histories including two transfers. Every strategy must pass both rule engines from the exact history. It regenerates the legal moves at each represented ancestor and compares the resulting ledger. Columns are history, mover (+1 White or −1 Black), number of legal moves, White wins, Black wins, unknown moves and verdict. The value zero means unresolved. The extra assembly step generates a single graph for 12...Kb5 and checks that graph again. Its manifest, DAG directory and sign are saved under the requested output directory.

For reuse, the main replay writes wins.tsv, manifest and dag/ with only White strategies for a subsequent White join. The ten opposing JSON witnesses are retained separately within trees.tsv. Use the original histories. A new prefix requires a fresh check.

## Repeating the search

[trials.csv](trials.csv) supplies the JSON trial keys, slots, profile, scale, height, expanded, used, kept, pending and seconds. We used the White target with the [prefix splitter](../bd7/build-split.sh). [pilots.tsv](pilots.tsv) records selected pilot runs in the [same format as the first sample](../bd7/README.md). The graph folders additionally preserve individual seeds and measurements. The Qd7 proposal used 92.1M slots, profile 13 and scale 4. The WFR run stopped at seven deferred choices. Resuming its partial stream at reset depth 98 instead of 50 completed the proof. All trial signs are hypotheses until both independent checks agree.

Optional regeneration requires the Rust table guide and a local collection of antichess tables. Omit FRESH to use the saved proposal. A different table collection or search budget may produce different choices.

```bash
bash "$week/recovery/strike/ten-g3/pilot/build.sh" "$t/pilot"
WDL=/path/to/tables FRESH=1 bash "$d/regenerate.sh" "$t/pilot" Ca8b8 "$t/new"
```

Three concurrent workers replayed the main sample in 72.52 seconds on a shared GB10. Joining the 12...Kb5 components took 31.91 seconds on a separate pass, excluding verification. Raw timing rows give wall seconds, user CPU seconds, peak process KiB and exit status.
