# White beats 9...Nh6 with a king sacrifice

After **1.c4 Nc6 2.b4 Nxb4 3.Qa4 Nxa2 4.Qxa7 Rxa7 5.Rxa2 Rxa2 6.Bb2 Rxb2 7.e3 Rxd2 8.Kxd2 c5 9.Kc3**, White has a verified win against 15 of the 17 legal replies. The two remaining moves are **9...b5** and **[9...Qc7](../qc7/)**. The result of 9.Kc3 is open.

The [GPU screen](scores.tsv) produced [14 White strategies](wins.zst). It missed the answer to 9...Nh6. White offers the king with **10.Kb4**. Black must play **10...cxb4**, and White advances **11.c5**. Both rule implementations independently replayed every Black answer. The [complete knight line](knight.zst) uses 1,135 White choices in 2,716 distinct states and has a maximum of 26 more plies from 9...Nh6.

The [timings](cost) record one CPU pilot from 11.c5's parent. The rows give its input history and parameters, then elapsed seconds and peak KiB for the pilot, completion and two replay programs. The final row gives completion steps, plans, states, choices and microseconds. Zero completion steps mean the pilot itself supplied the entire plan. The two earlier moves were added before replay from 9...Nh6. Timings below 0.01 s appear as zero. No table files or search are required for the replay.

On Linux use the week binaries and the White checkers built for the [parent study](../).

```bash
d=bench/deterministic/week/alternatives/bc6/pawn/kc3
bash "$d/replay.sh" "$bin" "$white" "$t/checked-kc3"
```

The check enumerates all 17 legal replies afresh, compares the two engines on every proof and checks the two outstanding moves by exact history.
