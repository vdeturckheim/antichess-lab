# After 12...Rc8, two rook captures meet on d1

**17...Rxg1 loses to White.** So does **17...Rxb1 18.Bxe7 Rxg1**. Both were checked with either 14.Ke3 or 14.Ke1. One defense to the proposed 16.Kd1 strategy remains outside this certificate, **17...Rxb1 18.Bxe7 Kxe7 19.Rxb1**. Additional evidence can be joined there.

```
1.c4 b5 2.cxb5 d6 3.a4 Nc6 4.bxc6 Nh6 5.g4 Nxg4
6.Qc2 Nxf2 7.Qxh7 Rxh7 8.Kxf2 Rxh2 9.Rxh2 g5
10.Bh3 Bxh3 11.Rxh3 Bh6 12.Rxh6 Rc8 13.Rxd6 Qxd6
14.Ke3 Qxd2 15.Kxd2 Rd8 16.Kd1 Rxd1 17.Bxg5

Black to move
8  . . . . k . . .
7  p . p . p p . .
6  . . P . . . . .
5  . . . . . . B .
4  P . . . . . . .
3  . . . . . . . .
2  . P . . P . . .
1  R N . r . . N .
```

The [earlier screen](../next/) left 16.Kd1 and 16.e3 open after 15...Rd8. Against 16.Kd1, Black has to take the king. White must take the pawn on g5. The resulting position gives Black two knight captures.

* **17...Rxg1 18.Bxe7**. The short 18...Kxe7 branch takes nine visits. The harder branch goes 18...Rxb1 19.Rxb1 Kxe7 20.Rd1.
* **17...Rxb1 18.Bxe7**. The replies ...Rxa1 and ...Rxb2 both lose quickly. The line 18...Rxg1 19.Rxg1 Kxe7 20.Rd1 reaches the same board as the first branch. Only 18...Kxe7 remains here.

```
After 20.Rd1, Black to move
8  . . . . . . . .
7  p . p . k p . .
6  . . P . . . . .
5  . . . . . . . .
4  P . . . . . . .
3  . . . . . . . .
2  . P . . P . . .
1  . . . R . . . .
```

White wins against all 11 replies to 20.Rd1. The strategy uses 5,781,813 distinct states and 3,531,947 White decisions with a maximum length of 177 plies. The two full parent strategies share the same move stream from this point. Storing two short prefixes and one common stream saves one copy. Each replay still starts with the literal game history.

The **16.e3** side search found Black wins on 14 of 16 legal replies after 16...Rxd2 17.Nxd2 e5. The exceptions are 18.Nb1 and 18.Nf1. After 18.Nf1 g4 the search covers 12 of 14, leaving 19.Nf3 and 19.Nh3. None of these counts settles 15...Rd8, 10.Bh3 or 1.c4.

## Offline verification

From the repository root, use Linux, Bash, zstd and the week build dependencies.

```bash
week=bench/deterministic/week
d=$week/armsprint/g5/rc8
t=$(mktemp -d)
bash "$week/build.sh" "$t/w"
bash "$week/recovery/pawn/nh4/build.sh" "$t/w" "$t/white"
bash "$week/bridge/forward/build.sh" "$t/fast"
export WHITE_BITS="$t/fast/verifybits"
bash "$d/replay.sh" "$t/w" "$t/white" "$t/checked"
bash "$d/assemble.sh" "$t/white" "$t/checked" "$t/assembly"
```

The first script checks 29 small JSON proofs and six full-history White streams using independent array and bitboard move generators. It regenerates [the legal replies](cases) at four branch points. In [white.sign](white.sign), −1 means a loss for Black on move. No tables, network or GPU service are required. The second script tests the proposed White strategy at 15...Rd8. Its output with this package alone has coverage flag zero and 11 gaps, one for each Black move after 19.Rxb1. To add White strategies, append pairs of a manifest and a directory containing numbered DAGs. Only a complete strategy passing both checks earns a sign.

## Search and recovery

[Native searches](search.tsv) targeted the 11 replies to 20.Rd1. The difficult 20...Kf6 reply was split a second time at 21.e4. The 19 searches used profile 14 and scale zero, pruning to six pieces and proposing exits at four. The aggregate draft had 31,722 paths. Table labels were never accepted as terminal proof.

The [completion passes](finish.tsv) used the first suggested move on transpositions. Depth 18 left six unresolved choices. Resuming at 40 removed one, leaving five three-kings-versus-king positions. Resuming at 99 completed the finite stream. The verified stream needed no additional table download. [Failed searches](stalled.tsv), [splits](splits.tsv) and [the CUDA scouting round](scout.tsv) give intermediate measurements. The scout covered the wider 18.Nb1 and 18.Nf1 test and provided 12 small proofs against 19th moves. These timings reflect concurrent jobs on a GB10 worker. The replay and assembly time files give elapsed seconds, user seconds, peak KiB and process exit status.

The [follow-up](extra/) checks 19...Ke6 and a specific continuation of 19...Kf8 separately.
