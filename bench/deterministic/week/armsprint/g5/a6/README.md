# Solving 19...a6 by choosing 21.e4 first

**White wins after 19.Rxb1 a6 with 20.Rd1.** This is one more direct answer to the [eleven Black replies](../rxb1/) after 14.Ke3. The resulting proof has **6,239,030 states, 3,849,732 White choices and a longest line of 184 plies**. Both independent verifiers replayed the complete history. This still leaves other Black moves instead of ...a6.

```text
1.c4 b5 2.cxb5 d6 3.a4 Nc6 4.bxc6 Nh6 5.g4 Nxg4
6.Qc2 Nxf2 7.Qxh7 Rxh7 8.Kxf2 Rxh2 9.Rxh2 g5
10.Bh3 Bxh3 11.Rxh3 Bh6 12.Rxh6 Rc8 13.Rxd6 Qxd6
14.Ke3 Qxd2 15.Kxd2 Rd8 16.Kd1 Rxd1 17.Bxg5 Rxb1
18.Bxe7 Kxe7 19.Rxb1 a6 20.Rd1 Kf6

8  . . . . . . . .
7  . . p . . p . .
6  p . P . . k . .
5  . . . . . . . .
4  P . . . . . . .
3  . . . . . . . .
2  . P . . P . . .
1  . . . R . . N .
   a b c d e f g h
White to move
```

Nine replies to 20.Rd1 had plans. The difficult tenth was **20...Kf6**. The search with four-piece exits exhausted 59 million slots, then a second run with another profile exhausted 151 million. A five-piece plan suggested **21.e4**. Its direct [completion](five.log) still exhausted 35 million steps in [207.68 seconds](five.time). Searching from the position immediately after 21.e4 with four-piece exits found a plan in 21,947,004 slots. This changes both the starting position and the search profile relative to the 151-million attempt. The result does not isolate the effect of each change.

The separate strategy against ...Kf6 took 84.51 seconds to complete. We assembled the [ten plans](all.plan.zst) at 19...a6, supplying moves from the [19...f6 proof](../rxb1/f7f6.zst). That larger strategy took 36.86 seconds to construct and 9.26 and 3.63 seconds for independent checks. These times exclude search and preparation. Different targets and prior work make these timings unsuitable for a direct speed comparison.

## Testing transfers

Both replays in each row use the same stream. The verifier rebuilds legal play, clock and history from the initial board. A long branch has enough opportunities to reach a draw limit that matching placement alone would be insufficient.

| First history after 19.Rxb1 | Second history | Quiet plies at root | States in each replay |
|---|---|---|---:|
| a6 20.Rd1 Kf6 | Kf6 20.Rd1 a6 | 2 and 0 | 5,372,672 |
| Kf6 20.Rd1 Kg7 | Kf8 20.Rd1 Kg7 | 3 and 3 | 6,397,739 |

The [ten signed histories](signed) include **seven of nine** Black replies after 19...Kf6 20.Rd1. The remaining moves in this snapshot are ...Kg5 and ...Kg6. Neither move is classified here. The full 19...a6 strategy and its subtree are both archived, so their state counts overlap.

## Replay and measurements

Run on Linux with Bash, zstd and the weekly build requirements. The replay below uses no tables. Its [elapsed time](replay.time) was 55.57 seconds on one shared GB10.

```bash
w=bench/deterministic/week
d=$w/armsprint/g5/a6
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/week"
bash "$w/recovery/pawn/nh4/build.sh" "$t/week" "$t/white"
bash "$d/replay.sh" "$t/week" "$t/white" "$t/a6"
```

[Search measurements](pilots.tsv) list trial and suffix after 19.Rxb1, proof and disproof numbers, expanded nodes, slots, reuses, probes, hits, elapsed and user seconds, peak KiB and exit code. The successful four-piece trial gforce used 167 million slots, profile 13, scale 4 and six-piece pruning. Its [five-piece predecessor](pilots.tsv) is gfast. [Completion rows](finish.tsv) list trial, guide steps, plan entries, states, White decisions, internal microseconds and three groups of elapsed seconds, user seconds, peak KiB and exit status for construction and each check.

For a search repeat, set WDL to local antichess tables. After running [the six earlier proofs](../rxb1/) in `$t/six`, use the last stream as the move source. Verify the result before relying on it. The exact proposal depends on the installed tables.

```bash
p=$w/recovery/strike/ten-g3/pilot
PILOT_CACHE=1 bash "$p/build.sh" "$t/pilot"
k=$(head -1 "$d/../rxb1/roots")
zstd -qdc "$d/all.plan.zst" >"$t/all"
export PILOT_SIDE=white PILOT_SIGN=1 PILOT_MERGE=first WDL_PIECES=6
export PILOT_DEFER_MISSING=1 PILOT_PATH_LIMIT=511 PILOT_RESET_DEPTH=20
export PILOT_DONOR_KEY=${k}f7f6 PILOT_DONOR_MOVES=$t/six/streams/6.dag
"$t/pilot/finish-small" "${k}a7a6" "$t/all" 78000000 "$t/new"
for v in verify verifybits;do
  printf '%s\t1\n' "${k}a7a6" |"$t/white/$v" "$t/new" |cmp - <(head -1 "$d/signed")
done
```
