# White wins after 25.axb8=K h5 on the b4 knight line

**26.g4 hxg4 27.h3 gxh3 28.Rxh3 wins against all ten replies.** The
[last reply, 28...Kg6](kg6/rh7/finite/), falls to 29.Rh7. The
[combined proof](assemble/) passed both independent verifiers from
the position after 25...h5. It covers 38,317,136 states with 23,274,162
White choices and a longest continuation of 258 plies. After this
specific 25.axb8=K, White now beats ...Ke6 and ...h5. The
[other ten replies](kg6/rh7/remaining) remain open.

## Initial search

Start from the [b4 knight line](../open.tsv) after **23.Nc2 Bb4
24.Nxb4 Rb8**. Both **25.axb8=K** and **25.axb8=N** beat **25...Ke6**
by verified play. This experiment targets the separate defense
**25.axb8=K h5**.

White can play **26.g4 hxg4 27.h3 gxh3**. Both Black captures are
compulsory. White has just two recaptures. **28.Nxh3 loses** to any of
...e4, ...Kg7, ...Kg8, ...Ke7 or ...Ke6. The first pass left **28.Rxh3** open.

## Results of the first pass

The complete White wins after 28.Rxh3 cover **4 of 10 replies**.
Splitting five more defenses yielded **19 additional subproofs**.
None closes its entire parent.

| Black reply | White continuation in the verified data | Result |
|---|---|---|
| ...e4, ...Ke6, ...Ke7, ...Ke8 | See the move streams | Four White wins |
| ...g4 | 29.Rh2 | 5/10 replies covered |
| ...Kf6 | 29.Ne2 | 5/8 replies covered |
| ...Kf8 | 29.Rh1 | 1/7 replies covered |
| ...Kg7 | 29.Rf3 | 4/10 replies covered |
| ...Kg8 | 29.Kc7 | 4/7 replies covered |
| ...Kg6 | Open | No completed proof here |

The partial join from 25...h5 traverses 72,689 distinct states and
stops on the [same 24 gaps](pending.tsv) each time. These gaps concern
the selected White moves. Other strategies can give different lists.

The [24 compact certificates](sign.tsv) include the earlier
25.axb8=K Ke6 win, then the four 28th-move wins and the nineteen
deeper wins. The columns give full history, sign for the player to move,
unfolded visits, distinct states, choices and maximum depth. The
[extra trees](other.tsv) cover 25.axb8=N Ke6 and the five refutations
of 28.Nxh3. A sign of −1 means the player to move loses.
Both independent verifiers check the actual continuations. Replay
requires no GPU or table files.

## Search evidence only

A separate table-guided search found a candidate for each of the ten
defenses after 28.Rxh3. The [pilot ledger](pilot.tsv) reports **27,908,818
expansions** across the ten successful searches. Profiles used a
six-piece cutoff with six-piece WDL pruning. Here WDL is the
win, draw or loss value for the player about to move.

The 5,955 emitted histories include 1,198 links to positions expanded
elsewhere in that defense's strategy. The structural audit checks that
the 8,278 internal histories prescribe one legal White move or cover all
Black replies. The latter account for 9,570 moves. **4,757 table exits**
remain, with 666 five-piece and 4,091 six-piece positions counted by
history. All the recorded table queries favor White.

These queries use the WDL value **after a clock reset**. In the
histories, 1,894 exits have nonzero halfmove clocks. The lookup also
omits earlier repetitions. The procedure checks move coverage before the
exits and repeats the recorded lookups using the same Rust table library.
It cannot establish the open results. Closing them needs independently
verified continuations or another sound proof.

The gap is substantial even in relatively small proposals. The ...Kf6
candidate has just twenty six-piece exits. A pooled attempt stopped
after exceeding **33.5 million guide steps** in 138.01 seconds. No
outcome was assigned. Three direct holes after 29.Ne2 are ...Kf7,
...Kg6 and ...Kg7. A promising reduction for all three is **30.Nd4 exd4
31.exd4**, with the placement of the Black king distinguishing the
six-piece positions.

## Reproduce the checks

Use Linux, Bash, zstd and the [week build](../../../../../../build.sh).
The first script checks the certificates, partial join and candidate
structure. The two sets of evidence remain separate.

```bash
w=bench/deterministic/week
d=$w/alternatives/bc6/overlap/ne7/king/h5
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/bin"
bash "$d/replay.sh" "$t/bin" "$t/audit"
```

For the optional table audit, set WDL to colon-separated directories
of local antichess tables. The second command reads the original
histories and requires all 4,757 values to match the archive. Missing
tables are errors. No third-party data is included.

```bash
bash "$w/recovery/strike/ten-g3/pilot/build.sh" "$t/pilot"
bash "$d/query.sh" "$t/pilot" "$t/audit"
```

[Verified search settings](verified.tsv) and [timings](times.tsv)
record the contributing profiles and a shared GB10 replay. The measured
1.47-second replay reused prebuilt binaries. The 0.95-second optional
check includes compiling the small C++ wrapper against the existing
Rust library. These figures are separate from search time.
