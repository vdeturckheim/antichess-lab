# A smaller strategy after 22...Rd2

In the [h-pawn-first line](../h-first/) White plays 23.Bxd2.
A second search combined new moves with the [earlier winning plan](../h-first-rd2/).
The two replays cover the same full **20...h6** history in each comparison.

| Strategy | States | White choices | Height in plies |
|---|---:|---:|---:|
| Earlier 22...Rd2 | 5,840,255 | 3,699,983 | 190 |
| [New 22...Rd2](rd2/sign.tsv) | 5,487,919 | 3,481,227 | 190 |
| [New 23...Nf4 subproof](nf4/sign.tsv) | 56,223 | 32,701 | 110 |

The full strategy saves 352,336 states, about 6.0%. It still proves
the same result. This experiment makes no optimality or novelty claim.
[Completion and replay times](stages.tsv) are single-process measurements
on a shared GB10 CPU. The new full proposal took 90.27 seconds to
complete. The earlier one took 86.55 seconds on a different GB10.
No speedup follows from these measurements.

## What changed

After 23...Nf4 24.Bxf4 exf4 25.Kc5, the pilot considered each Black
reply separately. The two remaining rook moves 25...Ra8 and 25...Rf8
both allow 26.Kd6 cxd6 27.c5 dxc5 28.Nf3. We split the search again
there and after selected White responses at move 29. The final six
gaps paired up by transposition, leaving only three searches. All
chosen histories eventually reached three or fewer pieces.

* [Scouts](nf4/scouts.tsv) record slots and wall seconds. p15 was a
  direct attempt after 24...exf4. p16 through p20 are the successive
  splits, initially using profile 14 and then profile 16.
* The [reducer](reduce.cpp) walks each supplied history with mandatory
  captures. If different paths prescribe different White moves on the
  same board, it takes the first one supplied. Only reachable choices
  remain. This heuristic can fail. The reducer ignores draw clocks in
  its board key and counts revisits only once. It cannot prove a win.
* The [knight proposal](nf4/count) resolved seven conflicts and kept
  3,078 White actions. It required 118,448 guide steps after reduction.
  For the [full proposal](rd2/count), the ordered inputs were the reduced
  knight plan, new moves against 23...Ra8, the 30.Rg1 branch after
  23...Ne7, further 23...Ne7 proposals and finally the original
  22...Rd2 plan. Its 955 larger exits were completed in 21,499,794 guide
  steps. These counts include no replay searches.

## Independent replay on Linux

From the repository root, with Bash and Zstandard, run

```bash
week=bench/deterministic/week
d=$week/recovery/strike/ten-g3/e5/ka5/shorter-rd2
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$week/recovery/pawn/nh4/build.sh" "$t/bin" "$t/white"
bash "$d/replay.sh" "$t/white"
```

The archive contains explicit moves. Both independent replays reject
cycles, clock violations and missing replies without any endgame files.

## Optional regeneration

The two inputs.zst files contain the ordered UCI histories used for
reduction. With WDL set to local antichess WDL and DTZ directories,
rebuild both compressed strategies. Table availability can affect the
suggested continuations. The script requires byte-identical output.

```bash
p=$week/recovery/strike/ten-g3/pilot
PILOT_CACHE=1 bash "$p/build.sh" "$t/pilot"
bash "$d/regenerate.sh" "$t/pilot"
```

To inspect the four-piece exits without table files, export their
histories with the reducer. The 955 exits include 597 after 23...Ne7
and 105 after 23...Nh8. Counts refer to first visits in this plan.

```bash
g++ -I. -O2 -std=c++23 "$d/reduce.cpp" -o "$t/reduce"
read -r key present <"$d/rd2/manifest"
zstd -qdc "$d/rd2/inputs.zst" >"$t/inputs"
"$t/reduce" "$key" "$t/large" <"$t/inputs" >"$t/plan"
[[ $(wc -l <"$t/large") == 955 ]]
```
