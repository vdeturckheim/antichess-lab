# 18...Ke6 loses to 19.Kc4

In the [16...Ne7 line](../), after 17.Bxf7 Kxf7 18.Ng1 Ke6 19.Kc4, White now wins against all 18 Black moves. The missing reply was **19...e4**. The complete win after **18...Ke6** covers **4,566,684 distinct states** and **2,848,152 White choices**. The longest line takes 188 plies. This gives White a tenth win in the set of 18 replies to 18.Ng1. Eight are still unresolved here.

The new [policy](proof.zst) is a stream of White moves against 19...e4. It grew from a CPU search plan and an endgame completion with a limit of 112 million steps. The [measurement](repeat) gives completion steps, plans, states, choices and microseconds, then seconds, peak KiB and exit status for completion and the two verifiers respectively. These timings exclude discovery of the initial plan. This single reply cost 65.50 seconds to complete and a further 29.18 seconds to check.

## Check the win

Use the Linux binaries from the [overlap study](../../). From the repository root run

```bash
p=bench/deterministic/week/alternatives/bc6/overlap/ne7/ke6
t=$(mktemp -d)
bash "$p/replay.sh" "$week_bin" "$white_bin" "$t/run"
cmp "$p/joined.tsv" "$t/run/merged/verify.tsv"
```

The [script](replay.sh) checks the 16 earlier tree certificates, the 19...Ng8 strategy, the new [19...e4 result](verify.tsv) and their exact coverage against generated moves. It reassembles the parent and checks the full 18...Ke6 history twice. [This replay](replay.time) took 65.52 seconds with 1,412,928 KiB peak RSS on a shared GB10. It uses no table files or GPU.
