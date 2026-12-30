# Two replies to Qa8 that force Black's next choice

The [four move orders](../) still have four open White moves each.
Two of these now admit only one possible winning response for Black.
Both alternatives lose by **11.f4**. The verified strategies have
911 and 1,025 nodes respectively in each history.

| White move | Proven White win | Only remaining Black candidate |
|---|---|---|
| 10.g3 | 10...Qxh1 11.f4 | 10...Qxa6 |
| 10.Na3 | 10...Qxa6 11.f4 | 10...Qxg2 |

Neither candidate has a complete Black proof here. After 10.Na3 Qxg2
11.Bxg2 Nd5 12.Bxd5 Bxa3 13.Bxf7 Kxf7, White wins against 14...Re8
and 14...Rb8 after either 14.Rxa3 or 14.bxa3. White also wins against
14.bxa3 Ra8. The sharper 14...Rg8 remains open. Neither 10.f3 Qxf3
nor 10.Nf3 Qxf3 yielded a White win in 49.5 million slots each.

## A partial Black strategy against 10.f3

```text
10.f3 Qxa6 11.Rxa6 Bh6 12.Rxh6 Rg8 13.Rxh7 Rxg2
14.Rxf7 Kxf7 15.Bxg2 Ng8 16.h4 Nh6 17.Bf1
```

The earlier trees cover 14.Bxg2 and 15 of 17 replies to 15...Ng8.
White wins against 15...Ng6, 15...Nf5 and 15...Nd5.
The [new Black trees](black.zst) cover 17 of 18 replies to
16.h4 Nh6. Only 17.Bf1 remains in that line. A 19.5 million slot
search expanded 18,727,654 nodes in 3.02 seconds for those 17 wins.

The other gap, 16.Bf1, can reach the same placement by 16...Nh6
17.h4. All legal Black moves coincide. The latter order carries
an unusable h3 en passant square and a different halfmove clock.
The replay keeps all eight histories distinct. **17...Nf5 loses
to White** in the 16.h4 line. The sacrifice 17...Ng4 18.fxg4
remains open after a 43.5 million slot search and a separate
36.5 million slot [tablebase pilot](pilot.tsv). This gives one
shared target to test. Closing it alone would leave the other
responses to 16.Bf1 Nh6 to cover.

## Replay and reproduce

From the repository root on Linux, with the [week tools](../)
dependencies installed, run

```bash
week=bench/deterministic/week
d=$week/recovery/nd4/advance/bxa6/qa8
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$d/replay.sh" "$t/bin" "$t/results"
bash "$week/alternatives/d5/build.sh" "$t/bin/jobs" "$t/shared"
bash "$d/regenerate.sh" "$t/shared/split" "$t/regen"
```

Replay checks each tree under its full history with two independent
engines. It also regenerates every legal move at each internal node
of the partial 2.d4 strategy, including all White replies. The 44
White rows have 8,472 replay nodes. The 132 Black rows, including
the reused 16 per history, have 11,492. The output files
`required`, `open` and `paired` list the eight mandatory candidate
responses, 21 remaining histories in this expanded strategy and
eight shared targets. The four extra open histories arise because
each 10.f3 entry now has two deeper obligations.

Regeneration repeats the CPU searches used for the three new
archives and compares their bytes after decompression. The [88
search records](split.tsv) include unsuccessful attempts. Searches
ran on a shared GB10 CPU, up to two concurrent processes. Times
and peak KiB refer to one process. The three separate pilot searches
used five-piece exits with six-piece pruning. None yielded a
complete plan. No verdict relies on an unverified tablebase exit
or a search budget.
