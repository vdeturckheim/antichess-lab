# A safe answer to 30...h6 in both king lines

White can avoid losing after **30...h6**, whether Black played 25...Kb7 or 25...Kb8. This holds for all five promotions in the [1.c4 c6 history](../../shared/). The combined [safety certificate](h6.zst) covers ten full histories. It provides a lower bound for White. It does not prove a White win or an exact draw.

```text
25...Kb7 or Kb8 26.Nf4 exf4 27.g3 fxg3 28.Bc5 gxh2
29.Bg1 hxg1=B/K/N/Q/R 30.Rxg1 h6

8  . . . . . . . .
7  . k . . . . . .
6  . . . . P . . p
5  . . . . . . . .
4  . . . . . . . P
3  . . . . . . . .
2  P . . K . . . .
1  . . . . . . R .
   a b c d e f g h   White to move, Kb7 example
```

**31.h5** blocks the black h-pawn. The black king has eight destinations from b7 and five from b8, with four in common. After any of these moves, **32.Rg5 hxg5** sacrifices the rook. The independent checkers traverse every further Black move as well. In total they agree on **4,772,246 states, 3,163,928 White choices and 13,417,985 Black moves**. The [earlier policy](../../king/forest/) covered the other 65 histories where Black moved the king at move 30. Together the two policies cover eleven distinct move-30 boards across 75 histories. The ten histories with 30...h5 require a separate argument.

## Keeping a cycle inside its own strategy

The [recurrent seed search](../../king/cycles.sh) treats a repeated board as a possible way for White to survive. A search node that relies on a return to an earlier board may appear in another branch of the search. If that branch lacks the supporting earlier board, reusing the node can leave White without a move. Such a gap is a failure of the proposal. The final checkers would reject an incomplete move stream.

[build.sh](build.sh) builds a separate planner that records how far back the oldest required ancestor lies. A repeated leaf gets its distance to the earlier occurrence. A selected White edge decreases the child's distance by one, down to zero. A Black node takes the maximum remaining distance across replies. Only zero-distance solved candidates go in the reusable table. The existing sharing of work after an irreversible move remains enabled. This costs four extra bytes per search slot here.

On the fixed 25...Kb7, 30...h6 31.h5 Ka7 32.Rg5 hxg5 comparison, both searches used a 12.5 million slot cap and a four-piece handoff. Replaying the proposed choices against legal Black moves left **90 uncovered White boards above the cutoff** in the baseline and **zero** in the guarded version. [Compare the counts](gaps.tsv). Neither the size of the seed nor zero uncovered boards certifies an outcome. Only the subsequent full policy replay establishes safety.

## Cost

Nine [six-piece searches](plans.tsv) expanded 37,734,186 nodes in 104.59 seconds summed over the selected runs. We reused all four shared positions. The first eight seeds came from the b7 history. The extra seed is for 31...Kb7 from the b8 history. Joint completion with the original forest proposer took 45.95 seconds. Independent verification took 8.68 and 7.24 seconds. Total selected time was **166.46 seconds**, excluding compilation, unsuccessful trials and the single-history control.

The [measurements](measurements.tsv) also include the earlier 25...Kb7 control using the [faster indexed proposer](../scout/) on the first eight seeds. The two checkers for that run agreed on 4,486,356 states. An exploratory larger handoff to five pieces exceeded 66 million reached boards on the b7 history without completing. Changing both the handoff and reuse rule prevents isolating their individual effects in that comparison. All timings used one CPU thread per command on a shared GB10.

## Offline replay

From the repository root on Linux, the following builds the two checkers and verifies every promotion and both king histories. No external tables or GPU are required.

```bash
week=bench/deterministic/week
d=$week/calibration-comparison/deep/extension/c6/bc8/follow/pawns/guard
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/week"
bash "$d/../../king/forest/build.sh" "$t/forest"
bash "$d/replay.sh" "$t/week" "$t/forest" "$t/replay"
```

## Optional search experiments

With local antichess tables in `WDL` as described for the [pilot](../../../../../../../../recovery/strike/ten-g3/pilot/), compare the uncovered boards or regenerate the whole policy. Table coverage can change the proposal. Regeneration requires byte equality before replay.

```bash
p=$week/recovery/strike/ten-g3/pilot
bash "$p/build.sh" "$t/pilot"
bash "$p/build-policy.sh" "$t/policy"
bash "$d/build.sh" "$t/pilot" "$t/guard"
bash "$d/compare.sh" "$t/guard" "$t/compare" | cmp - "$d/gaps.tsv"
bash "$d/regenerate.sh" "$t/week" "$t/pilot" "$t/policy" "$t/rebuilt"
```
