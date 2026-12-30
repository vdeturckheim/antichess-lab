# Completing the strategy after 16...f4

The [8...Nh6 proof](../nh6/) depends on a difficult position after **16.Ne2 f4**. The [saved plan](plan.zst) has 26,033 lines. Completing that plan and replaying the resulting 5,768,697 White moves verifies a win from this exact history. The longest continuation takes 198 plies.

## What the machines did

| Stage | GB10 CPU wall time | Peak KiB | Record |
|---|---:|---:|---|
| DFPN discovery on one worker | 40.39 s | 2,021,504 | [pilot log](pilot.log), [time](pilot.time) |
| Completion on another worker | 119.24 s | 1,383,168 | [counts](nk1.out), [time](nk1.time) |
| Array replay | 11.74 s | 1,838,592 | [time](verify.time) |
| Bitboard replay | 50.59 s | 2,568,384 | [time](verifybits.time) |

These are individual successful stage timings. They exclude earlier misses, the first unsuccessful completion, transferring the plan, and assembling the parent. They cannot be added to estimate time to solve an opening.

The [request](request.tsv) records history, four-piece search exits, 84.3 million slots, the first completion cap, profile 14 and scale 6. The pilot also used table hints through six pieces. DFPN occupied 53,030,360 slots. The provisional graph had 102,620 states and 46,227 choices. Its table exits still needed explicit strategies. The first worker lacked some of the tables needed to complete them.

The second worker used a 78.5-million-step cap, the [compact index](../../../../recovery/strike/ten-g3/pilot/memory/) and depth ten for reaching a capture or pawn move. Deferring a missing table permits the search to try other continuations. A remaining gap prevents acceptance. Completion used 27,203,287 guide queries to produce [9,342,040 distinct states](verify.tsv). The output columns are queries, plans, states, choices and internal microseconds. The two replay engines use no endgame files. Both must agree on all fields, including the exact move history and winner.

## Reproduction

For offline verification alone use the [parent replay](../nh6/). To repeat **completion from the saved plan**, set `WDL` to the colon-separated absolute directories holding the local antichess files. A file-open trace identified [767 files](files.sha256). A [second run](second.out) with only those files reproduced the proof byte for byte. The digest list describes completion on the second worker. It does not reconstruct the first worker's DFPN table inventory.

```bash
week=bench/deterministic/week
p=$week/recovery/strike/ten-g3/pilot
d=$week/alternatives/bc6/joint/knight-plan
t=$(mktemp -d)
PILOT_CACHE=1 bash "$p/build.sh" "$t/bin"
bash "$d/rebuild.sh" "$t/bin" "$t/run"
```

The script rejects changed tables, changed moves or disagreement with either verifier. To explore fresh plans with your own table set, run the following after the build. The move choices can depend on which files are available.

```bash
key=$(cut -f1 "$d/request.tsv")
PILOT_SIDE=white PILOT_SIGN=1 PILOT_PRUNE=6 "$t/bin/pilot" "$key" 4 84300000 14 6 >"$t/proposal"
```
