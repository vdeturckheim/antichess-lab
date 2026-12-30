# A terminal proof for 28...Kg6

**White wins with 29.Rh7.** Two independent rules implementations accepted [9,186,397 distinct states](sign), 5,646,593 White decisions and a maximum of 204 further plies. This supplies the tenth defense after [28.Rxh3](../../../). The [parent replay](../../../assemble/) starts three moves earlier. This does not establish the value of 1...Nc6 or 1.c4.

```text
1.c4 Nc6 2.b4 Nxb4 3.Qa4 Nxa2 4.Qxa7 Rxa7 5.Rxa2 Rxa2
6.Bb2 Rxb2 7.e3 Rxd2 8.Kxd2 b5 9.cxb5 Ba6 10.bxa6 c5
11.Kc3 e5 12.Na3 Qg5 13.g3 Qxe3 14.fxe3 d6 15.Nh3 c4
16.Bxc4 Ne7 17.Bxf7 Kxf7 18.Ng1 Kg8 19.a7 Kf7 20.Kc4 Nd5
21.Kxd5 g5 22.Kxe5 dxe5 23.Nc2 Bb4 24.Nxb4 Rb8
25.axb8=K h5 26.g4 hxg4 27.h3 gxh3 28.Rxh3 Kg6
```

The king on b8 comes from White’s pawn. Black captured the original king on move 22. **29.Rh7** compels **29...Kxh7**. After **30.Kc7**, White can meet all seven replies.

```text
After 28...Kg6            After 30.Kc7
8 . K . . . . . .         8 . . . . . . . .
7 . . . . . . . .         7 . . K . . . . k
6 . . . . . . k .         6 . . . . . . . .
5 . . . . p . p .         5 . . . . p . p .
4 . N . . . . . .         4 . N . . . . . .
3 . . . . P . . R         3 . . . . P . . .
2 . . . . . . . .         2 . . . . . . . .
1 . . . . . . N .         1 . . . . . . N .
  a b c d e f g h           a b c d e f g h
White to move             Black to move
```

## How the last two replies fell

The [earlier strategy](../) ended at favorable six-piece table entries. The new certificate goes all the way to antichess terminals. We used the [shorter and shared strategies](../compact/) to suggest moves to [four-piece search](../../../../../../../../../routes/na3/guide/). Search could choose a different move and always had to handle every legal opponent reply. For instance, the proof after 30...Kh6 starts with 31.Nd5 despite the suggested 31.Kd7.

We found complete wins against **30...Kh8, ...Kg8, ...Kg6, ...g4 and ...Kh6** in the initial 44 million slot searches. Neither remaining reply yielded to just raising the cap.

* **30...e4 31.Kd6** allows six replies. Four lead back to positions reached by playing ...Kh8, ...Kg8, ...Kg6 or ...g4 first, followed by 31.Kd6 e4. The two new searches answered 31...Kg7 and 31...Kh6. The assembled strategy must work with each actual history and clock.
* **30...Kg7 31.Kd7** allows ten replies. Against 31...g4, the plan plays **32.e4**. One hard line went through **32...Kg6 33.Nd5 Kf5 34.exf5**. Taking the king leaves Black two pawns. Both **34...e4** and **34...g3** lose to **35.f6**. Black’s next moves give just three different boards. The order of the two pawn advances makes no difference to the central board.

```text
After 34.exf5             After 34...e4 35.f6 g3
8 . . . . . . . .         8 . . . . . . . .
7 . . . K . . . .         7 . . . K . . . .
6 . . . . . . . .         6 . . . . . P . .
5 . . . N p P . .         5 . . . N . . . .
4 . . . . . . p .         4 . . . . p . . .
3 . . . . . . . .         3 . . . . . . p .
2 . . . . . . . .         2 . . . . . . . .
1 . . . . . . N .         1 . . . . . . N .
  a b c d e f g h           a b c d e f g h
Black to move             White to move
```

The three wins after 35.f6 have 540,561, 7,702,052 and 8,136,025 states. Completing the two larger ones took resumable searches after supplying missing endgame files. The 66 component graphs sum to 61,661,267 states with multiplicity. Reusing positions and choosing among competing continuations gave the smaller final graph. This ratio alone does not measure time saved.

## Reproduce the result on Linux

The compressed streams contain only the rank of a legal White move at each non-forced decision. Opponent moves are regenerated in full. Forced choices, captures, promotions including king, terminal conditions, repetition and the quiet clock must all pass the independent mailbox and bitboard implementations. No probe is needed to verify the claim.

```bash
set -euo pipefail
w=bench/deterministic/week
h=$w/alternatives/bc6/overlap/ne7/king/h5
d=$h/kg6/rh7/finite
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/week"
bash "$w/recovery/pawn/nh4/build.sh" "$t/week" "$t/white"
bash "$d/summarize.sh" | cmp - "$d/measurements.tsv"
bash "$d/replay.sh" "$t/white" "$t/replay"
bash "$d/assemble.sh" "$t/white" "$t/rebuild"
cmp "$t/replay/final/1.dag" "$t/rebuild/final/1.dag"
```

The [first replay](replay.sh) checks the [combined archive](win.zst) with 8...b5 and 8...c5, each followed by both 13...Qxe3 14.fxe3 and 13...Qxg3 14.fxg3. The [four signed results](four.out) agree. One shared GB10 took [75.47 seconds](four.time) for the four histories including decoder compilation. Count them as one position.

The [second replay](assemble.sh) reconstructs the strategy from [66 inputs](inputs.zst) and took [138.98 seconds](assemble.time) on another GB10 including compilation and both final checks. Set `CHECK_PARTS=1` to also replay every component separately. The [component manifest](components.tsv) records history, sign for the side to move, visits in the unfolded tree, distinct states, White decisions, height and stored bytes before compression. Histories begin with `x`. Each replay produces a `final` folder suitable for the [parent check](../../../assemble/).

## Discovery measurements

We used low-priority native CPU jobs on four shared GB10 machines. The [measurements](measurements.tsv) cover 97 pilot attempts including retries with different settings. Sixty-seven produced verified wins, including one smaller win we did not need for the join. Twenty-nine stopped without a usable plan. One more stopped during completion and was solved on another worker. The rows are correlated and were selected adaptively. We also tried two table-driven completions from move 35 with no preliminary search. Each reached its 94 million step limit. Those attempts are outside the pilot measurements.

The 97 searches expanded 772,372,394 nodes and used 874.28 user CPU seconds in the pilot. All recorded pilot, completion, repair and verification stages together used 2,110.49 user seconds. The highest single recorded process peak was 3,564,608 KiB. These totals exclude setup, the two direct attempts, transfers, packaging and joining. Individual [join](join.time), [mailbox](verify.time) and [bitboard](verifybits.time) measurements use elapsed seconds, user CPU seconds, peak KiB and exit code. They describe one run under load and do not compare CPU against CUDA.

* `jobs/N.runs.tsv` records worker index, moves after 30.Kc7, search profile, scale, table exit piece count, status, root proof and disproof numbers, expansions, used slots, reuses, probes, hits, proposed decisions and guide matches.
* `jobs/N.times.tsv` uses the same first five fields followed by stage, elapsed seconds, user seconds, peak KiB and exit code. Stages on the same attempt can overlap. The final five-piece searches used local [antichess table files](https://tablebase.lichess.ovh/tables/antichess/) for move proposals. The files are excluded from the archive.

For an optional fresh run on **30...Kh6**, use Cargo and an absolute table path or colon-separated list. Different available files can change the candidate. The [trial](trial.sh) requires agreement from both independent verifiers.

```bash
export WDL=/path/to/antichess/tables
g=$w/routes/na3/guide
bash "$w/recovery/strike/ten-g3/pilot/build.sh" "$t/pilot"
bash "$g/build.sh" "$t/pilot" "$t/guided"
bash "$d/trial.sh" "$t/pilot" "$t/guided" "$t/kh6"
```
