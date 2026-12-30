# Two gaps after 9...Bh3 10.Rxh3 Qc8

Start on the [line through 9.Rxh2](../nh6/), then play
**9...Bh3 10.Rxh3 Qc8**. The [complete history](key) ends with
White to move. Black wins against **30 of 32** legal replies. This
is a partial strategy. Each unresolved branch may still admit other
Black choices.

| Continuation in this strategy | Checked result |
|---|---|
| 11.Rb3 Qh3 12.Rxh3 g5 | Black wins the entire 11.Rb3 branch, including both other ways to take the queen. |
| 11.Raa3 Qxh3 12.Rxh3 Rc8 13.Rh6 gxh6 14.Na3 h5 | Only 15.Nb5 remains open. |
| 11.Rh6 gxh6 12.Bh3 Qxh3 | Only 13.Nxh3 remains open. |
| All other eleventh moves | 29 Black wins. |

Both rooks can reach a3. The unsolved line starts with **11.Raa3**
from a1. The move from h3 loses. After the a-rook moves,
Black can take the h-rook, then the a-rook takes the queen.

## What the checks establish

The two [remaining histories](residual) cover the holes in a graph
of 3,306,183 states, including the open states. The tree and graph
verifiers accept each finished subproof from its full move history.
The joiner enumerates the remaining obligations. It does not issue
a complete certificate for 10...Qc8.

- The [Black tree archive](trees.zst) has 112 strategies, 36,343
  expanded nodes. Its groups are 29 eleventh moves, two queen
  captures other than 12.Rxh3, 19 replies to 11...gxh6 other than
  12.Bh3, 29 replies to 12...Rc8 other than 13.Rh6, 15 replies
  to 13...gxh6, and 18 replies to 14...h5.
- Four additional Black graphs cover 11.Rb3 (3,241,294 states),
  14.Kf3 d5 (3,619), 14.a5 h5 (37,950) and 14.Na3 h5 15.a5
  (33,500). State counts are per graph, with transpositions shared
  in the join.
- A separate graph rules out one proposed Black continuation after
  13.Nxh3. The line **13...Kd7 14.cxd7 Rc8 15.dxc8=N** is a White
  win after the knight promotion, with 4,480,003 states, 2,828,527
  decisions and a longest continuation of 197 plies. This leaves
  other choices for Black on move 13 and move 14.
- On 14.Na3 h5 15.Nb5, a [supplement](replies.zst) gives 13 White
  wins against 15 legal Black choices. Only [15...Rd8 and
  15...Kd7](survivors) remain here. Reopening the preceding
  decision, [14...d5](d5.zst) instead of 14...h5 gives 18 checked
  Black wins in 20 tries. [15.e4 and 15.Nb5](d5-open) remain open
  in this second strategy.

## Reusing an earlier proof

In the 14.a5 h5 graph, the continuation 15.Na3 reaches the same
placement and turn as 14.Na3 h5 15.a5. The halfmove clocks differ.
We extracted the 5,727 candidate histories that pass through that
first continuation, replaced the move order and completed the graph
under the second history. Completion took 0.27 s and the two checks
took 0.02 s and 0.06 s. This is one successful reuse, without a
matched direct-search timing for comparison. Searching for shared
descendants before escalating a stalled sibling can save work while
retaining the complete history for draw checks.

## Verification

From the repository root on Linux, run

```sh
week=bench/deterministic/week
d=$week/armsprint/bh3
t=$(mktemp -d)
bash "$week/build.sh" "$t/bin"
bash "$week/recovery/pawn/nh4/build.sh" "$t/bin" "$t/white"
bash "$d/replay.sh" "$t/bin" "$t/white" "$t/out"
bash "$d/replies.sh" "$t/bin" "$t/out"
```

The main replay, timed in [replay.time](replay.time), took 71.69 s
and 1,236,416 KiB peak RSS with prebuilt week tools. It decodes
the strategy streams and checks them with the array and bitboard
verifiers. The compulsory queen capture is specified via [goal](goal),
which is a path hint only. The script requires the exact gaps and
the absence of a signed parent. The separate replies script checks
13 White wins on the 15.Nb5 continuation and 18 Black wins on the
alternate 14...d5 continuation. Neither replay requires tables.

## Repeating the searches

[probes.tsv](probes.tsv) records the batch name, target color,
slots, profile, scale, height, UCI history, expansions, used slots,
subproofs kept, remaining gaps and seconds. Repeat a row with
`"$t/bin/jobs/split" "$history" "$side" "$slots" "$profile" "$scale" "$height" "$t/open"`.
A zero in the gap count alone does not identify the winner.

For guided searches use a [pilot build](../../recovery/strike/ten-g3/pilot/)
in `pilot_bin` with `WDL` set to the local table directories. The
[requests](requests) rows give the stream name, target, sign for
side to move, piece cutoff, slots, completion budget, profile and
scale. Local table coverage affects the search. From the same shell
as above run

```sh
export PILOT_PRUNE=6 WDL_PIECES=6 PILOT_RESET_DEPTH=14 PILOT_DEFER_MISSING=1
while read -r id side sign m slots steps profile scale; do
  k=$(cut -f1 "$d/$id.sign")
  export PILOT_SIDE="$side" PILOT_SIGN="$sign"
  if [ "$id" = trans ]; then
    awk -v k="$k" 'substr($1,106,12)=="a4a5h6h5b1a3"{print k substr($1,118)}' \
      "$t/a14x-3.plan" >"$t/trans.plan"
  else
    "$pilot_bin/pilot" "$k" "$m" "$slots" "$profile" "$scale" >"$t/$id.plan"
  fi
  "$pilot_bin/finish" "$k" "$t/$id.plan" "$steps" "$t/$id"
done <"$d/requests"
```

These commands regenerate candidate strategies. Verification is
a separate step. [measurements.tsv](measurements.tsv) records pilot,
completion and both verification times for the archived streams.
The dashes in the transposed row indicate that extraction replaced
a fresh pilot. The 14...d5 alternative used profile 14 and scale 5
with 16.8M slots and four-piece exits for 15.Nc4 and 15.a5,
respectively [rows 17 and 20](d5-measurements.tsv) of the legal
continuation order. These two completed graphs were unfolded and
checked as trees next to the other 16 wins. [Unresolved
trials](unresolved.tsv) include 14...a6 and 14...f6. A failed
request establishes no game value.
