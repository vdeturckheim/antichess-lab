# White can survive 16...Kg7

Follow [the first 8.d3 plan](../README.md), with 6...Qxd7. After
13.Bxd3 Ne7 14.Bxh7 Rxh7 15.c5, the next captures 15...Rxh2 16.Rxh2
are compulsory. **16...Kg7 cannot force a Black win.** The White route
starts 17.c6 Nxc6 18.b4 Nxb4 19.Rh6 Kxh6 20.Nf3. The full policy
covers every Black choice. Two independent checks agree on 11,961,908
states, 7,906,674 White choices, 32,450,446 Black replies and 185,260
terminal states. Cycles are allowed. This proves White non-loss only.
Do not use this certificate as a win or as evidence of a forced draw.

With the ten White wins in the parent experiment, eight candidates for
Black remain here. **15.c5 and 8.d3 are still unresolved.**

Against 16...Ra3, the compulsory 17.Nxa3 or 17.bxa3 gives a useful
comparison. We have winning White certificates against 9/11 replies to
17.Nxa3, leaving 17...c6 and 17...Nc8, and 4/11 after 17.bxa3.
The thirteen trees contain 211 nodes. Replay tests all three capture
orders through 13.Bxd3 separately, giving 39 checked histories. The
16...Kg7 policy above is checked only on the queen recapture history.

## Replay on Linux

No tablebases or live workers are needed. Use the repository root.

```bash
week=bench/deterministic/week
p=$week/recovery/commute/c5
pilot=$week/recovery/strike/ten-g3/pilot
t=$(mktemp -d)
(cd "$p" && sha256sum -c SHA256SUMS)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$pilot/build-policy.sh" "$t/policy"
bash "$p/replay.sh" "$t/bin" "$t/policy" "$t/check"
```

## Search record

[Scouts](scouts.tsv) include both exact and safety candidates. Even
successful scouts can have unsupported table exits. Only full checks
count. The winning trees in ra3.tsv.gz come from [shared DFPN](../../../alternatives/d5/)
using the [recorded](ra3.tsv) histories and limits in the command
`split HISTORY white CAP PROFILE SCALE DEPTH gaps >rows`.

[Timings](stages.tsv) are wall seconds and peak resident KiB per process
on a shared GB10. The finite-win attempt on 16...Kg7 stopped twice.
Scout safe4/2 produced the seed in 4.00 s. The safety proposal reused
the first 58.08 s run's partial output and finished in 82.77 s more.
Replay took 23.55 s and 19.67 s. The remaining nonzero exits are failed
attempts including 17...c6.

Optional proposal rerun with WDL set to local antichess table directories.
Available tables can change the proposal. The first pass should exit 1
at its budget. The seed is included to separate proposal costs from search.

```bash
export WDL_PIECES=6 PILOT_PRUNE=6
k=$(cat "$p/history")
gzip -dc "$p/seed.gz" >"$t/seed"
"$t/policy/propose" "$k" "$t/seed" 5900000 12 /dev/null >"$t/partial" || test $? = 1
"$t/policy/propose" "$k" "$t/seed" 14600000 12 "$t/partial" >"$t/full"
for check in bits mail; do
    "$t/policy/$check" "$k" <"$t/full"
done
```
