# Recovering finished branches from an unfinished strategy

**White wins against six of nine Black moves after 38.Kc7.** This is
a subproblem of [28...Kf6](../README.md). Three moves remain open
here. A timeout gives no information about their outcome.

Start in the proposed 29.Ne2 Kf7 30.Nd4 exd4 31.exd4 Kf6 line and play

> 32.d5 Kf5 33.d6 Kf4 34.Rh1 g4 35.d7 g3 36.Nc6 Ke3
> 37.Rh5 Kd2 38.Kc7.

The [six streams](sign.tsv) are ranked White moves. The independent
array and bitboard checkers replay every legal Black response from
the actual game history, including earlier repetitions and the draw
clock.

| Black reply | White starts with | States | Maximum plies |
|---|---|---:|---:|
| 38...Kc1 | 39.Kd6 | 1,753,787 | 138 |
| 38...Kc2 | 39.d8=N | 6,258,723 | 160 |
| 38...Kc3 | 39.Nb4 | 1,208 | 46 |
| 38...Kd1 | 39.d8=N | 3,746,201 | 154 |
| 38...Kd3 | 39.Nd4 | 1,208 | 46 |
| 38...Ke3 | 39.Nd4 | 1,208 | 46 |
| 38...Ke1, ...Ke2, ...g2 | [Open](open) | | |

The ...Ke3 stream came from a three-piece pilot using 1,950,000
slots, profile 14, scale 6 and six-piece pruning. It expanded 13 nodes.
The finish stage used 3,689 steps. The other five came from one
interrupted computation.

## Why stopping need not discard earlier work

We resumed the pooled [double-promotion run](../attempts.tsv) after
8,967,986 saved White moves. A further budget of 34.5 million guide
steps ended with 14,078,389 moves. The 28th-move root was still open.
In depth-first order, earlier siblings at the 38th move were already
complete.

[recover.cpp](recover.cpp) reads the saved legal moves, following
every Black response in lexical UCI order. It tags a state as complete
only after its entire traversal finishes. At end of input, the current
path stays incomplete. It can write a fresh stream below a completed
state even when some continuations were first visited elsewhere in the
search. An interrupted traversal can never serve as an accepted
certificate. Both external checks are mandatory under each new prefix.

The tool read 23,072,861 states and wrote five candidate streams in
22.49 seconds. It reproduced every byte of the original extractions.
The two checkers took another 16.83 and 49.32 seconds. The
[rank codec](../../../../../../../../recovery/strike/ten-g3/pilot/ranks.cpp)
and zstd level 12 compress all six streams to 3,940,383 bytes. The
archives were decoded and compared byte for byte before verification.

## A second king

After **38...Kc2 39.d8=N g2 40.Nb7 g1=K**, White has a king, two
knights and a rook. Black has two kings. **41.Ra5 wins**. The
[recovered continuation](recovered.tsv) covers 3,764,989 states.

We also searched this position from scratch and by restarting a
shorter trial. Both [standalone strategies](comparison.tsv) passed both
verifiers. The first uninterrupted pass took 77.09 seconds. The
interrupted pass spent 50.32 seconds saving 1,493,355 choices and
23.27 seconds completing the candidate. The strategies differ by ten
choices. Restoring the moves rebuilds traversal state but loses cached
search results, so later choices can differ. One pair of searches under
shared load cannot establish a speedup. The [measurements](times.tsv)
exclude verification from search time. Only the larger 38...Kc2
certificate is stored, avoiding redundant copies of this continuation.

## Reproduce

Use Linux, Bash, GNU coreutils, zstd and C++23. No tables or accelerator
are needed to replay the archive.

```bash
w=bench/deterministic/week
d=$w/alternatives/bc6/overlap/ne7/king/h5/kf6/race
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/bin"
bash "$d/replay.sh" "$t/bin" "$t/audit"
```

The script verifies the six certificates. It then removes the final
move of the ...Kc2 strategy and requests both the original root and the
move-41 position. Only the latter is recovered. Both checkers must
accept it with the published counts.

To recover your own candidates from a stopped White search, use
the adapter's `stream/checkpoint` and one full history per input line.
The requested histories must start with the original root. The output
manifest only includes complete candidates.

```bash
"$t/audit/recover" "$root" "$checkpoint" "$t/new" <requested >"$t/manifest"
for v in verify verifybits; do
    "$t/audit/white/$v" "$t/new" <"$t/manifest" >"$t/$v"
done
cmp "$t/verify" "$t/verifybits"
```

The example assumes the replay script compiled the white checkers
under `$t/audit/white`. If you supplied prebuilt tools, use their
directory instead.

For the [remaining three replies](gaps.tsv), both the pilot and
a separate direct search from each board ran out of budget. The
direct search used a plan containing only that board's full history
and a 2,100,000 step cap. None of the three establishes a draw.

### Optional restart comparison

The following commands use the [adapter](../README.md) with the
[local table set](../tables.tsv), including pawnless KRNNvKK distance
and outcome tables. The recorded counts depend on installed tables.
Use the 41st-move history as a one-line input plan and set WDL to
your local table directories.

```bash
bash "$w/recovery/strike/ten-g3/pilot/build.sh" "$t/pilot"
bash "$d/../build.sh" "$t/pilot" "$t/adapter"
key=$(cut -f1 "$d/recovered.tsv")
echo "$key" >"$t/start"
export PILOT_SIDE=white
unset RESUME_DIR PILOT_MERGE
"$t/adapter/finish" "$key" "$t/start" 19800000 "$t/fresh"
rc=0
"$t/adapter/finish" "$key" "$t/start" 8200000 "$t/stop" || rc=$?
test "$rc" = 2
RESUME_DIR="$t/stop" "$t/adapter/finish" "$key" "$t/start" 13000000 "$t/continue"
printf '%s\t1\n' "$key" >"$t/one"
for dir in fresh continue; do
    for v in verify verifybits; do
        "$t/pilot/white/$v" "$t/$dir" <"$t/one" >"$t/$dir/$v"
    done
    cmp "$t/$dir/verify" "$t/$dir/verifybits"
done
cat "$t/fresh/verify" "$t/continue/verify"
```

The full public replay, including compilation of the rank codec and
recovery tool plus the interrupted-stream test, took 101.00 seconds on
a shared GB10 with prebuilt white checkers. Peak memory was
1,760,192 KiB. The replay row counts the six archive streams once.
