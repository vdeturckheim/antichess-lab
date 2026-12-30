# White safety after 25...g2

**26.a3** allows White to avoid defeat in the 1.c4 c6 line after **19...Ne8 20.Ng5 Nf6 21.Nxh7 Nxh7 22.h5 e5 23.f4 exf4 24.g3 fxg3 25.Rh4 g2**. The [exact history](start.sh) includes 15...a6. The previous [three-route screen](../rise8/) left two replies to 25.Rh4. This covers one of them. **25...Bh6 is still open**, and the earlier alternative **22...Bh6** is separate.

```text
After 25...g2

8  . . k . . b . r
7  . . . . p p . n
6  . . . . . . . .
5  . . . . . . . P
4  . . . . . . . R
3  . . . . . . . .
2  P . . K . . p .
1  R . B . . . . .
   a b c d e f g h   White to move
```

Black threatens promotion. White can afford a pawn move and still meet all five promotion choices. The tested strategy after **26...g1=K** starts **27.Ra2**. Against **26...f5**, White plays **27.Ke3**. If Black advances the pawn again, White takes it with the king.

| White move | Black replies | Verified White wins | Verified White safety | Continued below |
|---|---:|---:|---|---|
| 26.a3 | 19 | 17 | 26...g1=K | 26...f5 |
| 27.Ke3 | 18 | 16 | 27...g1=Q | 27...f4 |
| 28.Kxf4 | 17 | 14 | 28...Ng5, Kd7, Kd8 | None |

Separate mailbox and bitboard verifiers accepted the [47 finite wins](finite.zst) comprising 98,770 tree nodes. The [five safety streams](keys.sh) account for 83,275,655 states and 297,537,128 legal Black moves summed across replays. Shared positions can occur in multiple streams. Their lower bound allows either a White win or a draw. The parent checks use all 52 verified histories, three White moves and 54 Black replies. A repeated position inside a safety strategy is allowed. A terminal Black win is rejected.

## Recovering a partial search

After **28...Kd8 29.Rh3**, a 25.1 million slot limit left three of sixteen move seeds open. [partial.sh](partial.sh) extracts the other thirteen from the interrupted proof-number search. None count as solved until the full move stream passes both independent checks. Separate searches against **29...Ke8**, **29...Ng5** and **29...Kd7** supply the other three. In particular, the last seed uses **30.Rb3**. Joining the four files before policy completion lets all sixteen lines share endgame choices.

The [six native finite searches](search.tsv) expanded 175,881,354 positions in 61.05 seconds summed across the selected runs. The [eight safety searches](seeds.tsv) expanded 120,041,364 positions in 188.61 seconds. [Completion and replay](times.tsv) used independent commands on a shared GB10. Times overlap and exclude compilation, discarded attempts and verification of earlier packages. The prefix rows show the cost of two 18.9 million record caps. Each following proposer resumed using the existing choice bytes, rechecking move indices while rebuilding the queue.

## Replay without tables

Run from the repository root on Linux. A GPU and an external proof database are unnecessary.

```bash
w=bench/deterministic/week
d=$w/calibration-comparison/deep/extension/c6/bc8/follow/a3
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/week"
bash "$d/../king/forest/build.sh" "$t/forest"
bash "$d/../rise/check.sh" "$t/forest" "$t/checks"
bash "$d/../pawns/closure/build.sh" "$t/join"
POLICY_STATES=59200000 bash "$d/replay.sh" "$t/week" "$t/checks" "$t/join" "$t/a3"
```

The finite replay checks the position and side to move as well as the sign. The two safety checkers follow every Black move using separate board representations. Only after all checks agree does the script join their roots.

## Optional search reproduction

The first two commands regenerate the finite proofs without endgame tables. For the safety searches, set `WDL` as described by the [pilot](../../../../../../../recovery/strike/ten-g3/pilot/). Regeneration uses larger queues from the start and compares the resulting bytes with the saved certificates. Different table coverage can affect proposal choices.

```bash
bash "$w/alternatives/d5/build.sh" "$t/week/jobs" "$t/split"
bash "$d/finite.sh" "$t/split/split" "$t/finite"
p=$w/recovery/strike/ten-g3/pilot
bash "$p/build.sh" "$t/pilot"
bash "$p/build-policy.sh" "$t/policy"
bash "$d/regenerate.sh" "$t/pilot" "$t/policy" "$t/rebuild"
```

## Checking the stream while it grows

[pipeline.sh](pipeline.sh) starts two independent readers of the proposer's growing output file. Each reader must consume the complete file. The script waits for all three successful exit statuses, compares the two summaries, checks the choice count against the file length and only then renames the file to `verified.moves`. An incomplete or rejected stream cannot produce that filename. This trades two additional CPU cores and two visited sets for reduced time to an independently verified result. The proposer's search order is unchanged.

The first experiment attached the readers while the 28...Kd8 job was already running. The stream finished at 17,935,510 bytes after 204.78 seconds. Both readers accepted it within 0.22 seconds of its last write. Replaying the completed file afterwards with the same state budget took 30.65 seconds for bitboards and 42.66 seconds for the mailbox. The two serial replays agreed byte for byte with the summaries from the concurrent readers.

The second experiment used the 28...Ng5 seed. The proposer and both checks took 62.12, 13.78 and 20.28 seconds when run successively. The concurrent run took 86.86 seconds, a 9.7% reduction from 96.18 seconds. The move stream and summaries matched the serial run. These [single observations](pipeline.tsv) used a shared machine and different start times. They measure elapsed completion plus verification for fixed seeds. They do not establish a general search speedup.

[compare.sh](compare.sh) reruns the smaller comparison from the guard, proposer and verifier binaries generated by the preceding example. It needs GNU tail, GNU time and the same WDL setup.

```bash
bash "$d/compare.sh" "$t/rebuild/guard" "$t/rebuild/bulk" "$t/rebuild/checks" "$t/compare"
```

## Remaining obligations

[frontier.sh](frontier.sh) reruns the previous 25.Rh4 frontier and replaces the 25...g2 obligation with these 52 verified leaves. Both generators find the same 13 White choices and 133 Black moves through 116 checked leaves and [five open histories](open). Open histories appear only as placeholders in the structural check. There is no result yet for 19...Ne8.

```bash
POLICY_STATES=59200000 bash "$d/frontier.sh" "$t/week" "$t/checks" "$t/join" "$t/frontier"
cmp "$t/frontier/open" "$d/open"
```
