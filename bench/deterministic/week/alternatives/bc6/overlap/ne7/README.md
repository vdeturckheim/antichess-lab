# Only 18.Ng1 can avoid a proven loss after 16...Ne7

The [opening plan](../../bridge/) and [overlap search](../) lead to
**1.c4 Nc6 2.b4 Nxb4 3.Qa4 Nxa2 4.Qxa7 Rxa7 5.Rxa2 Rxa2 6.Bb2 Rxb2
7.e3 Rxd2 8.Kxd2 b5 9.cxb5 Ba6 10.bxa6 c5 11.Kc3 e5 12.Na3 Qg5
13.g3 Qxe3 14.fxe3 d6 15.Nh3 c4 16.Bxc4 Ne7**.

**Follow-up.** The [checked win after 18...Ke6](ke6/) brings the total to 10/18. The measurements below describe the original run.

Both **17.Bxf7 Kxf7** are compulsory. White now has 26 moves. Black
has a verified winning reply to **25 of them**, represented by 666
tree nodes. **18.Ng1 remains open.** White beats nine of Black's
eighteen replies to that move, including **18...Kg6**. The remaining
nine replies have no verdict in this experiment.

| After 18.Ng1 | White plan | Verified White wins among subsequent Black replies |
|---|---|---:|
| ...Kg6 | 19.Kc4 | **16/16** |
| ...Ke6 | 19.Kc4 | 17/18, missing ...e4 |
| ...Kg8 | 19.a7 | 11/12, missing ...Kf7 |
| ...Ke8 | 19.Kc4 | 12/16 |
| ...Kf6 | 19.Kc4 | 14/18 |
| ...Ng6 | 19.Nf3 | 9/14 |
| ...Ng8 | 19.g4 | 9/15 |
| ...g5 | 19.Kc4 | 16/20 |
| ...g6 | 19.a7 | 11/18 |
| ...Rg8 | 19.Kc4 | 13/16 |

White also wins against **18...d5, ...e4, ...Nc6, ...Nc8, ...Nd5,
...Nf5, ...h5 and ...h6**. The [immediate counts](coverage.tsv)
give UCI move pairs from the table, legal replies, covered replies and
missing moves. The combined strategy visits 2,853,002 distinct states
and stops at [37 missing histories](pending.tsv) below the nine open
replies. The number of gaps depends on White's choices. It provides
no estimate of the chance of winning or the remaining search time.

## Which transpositions paid off?

- Against **18...Kg6**, play **19.Kc4**. After either **19...Nc8** or
  **19...Ng8**, White can play **20.Kd5**. Both **20...Ne7** replies
  lead to exactly the same FEN. The ...Ng8 proof and thirteen small
  off-line wins cover ...Nc8 too. The newly joined [parent](kg6.tsv)
  checks 114,652 states, 54,420 White choices and 114 plies at most.
- After **18...Kg8 19.a7 Kf7**, try **20.Kc4**. White beats 15 of
  18 replies, leaving **20...Nd5, ...Ng6 and ...Ng8**. Replacing
  18...Kg8 with ...Ke6, ...Ke8, ...Kf6 or ...Kg6 yields the same FEN
  after 19...Kf7. The two engines replay those same fifteen trees
  separately under all five histories.
- The proofs of **18...Ng8 19.g4 Ke8** and **18...Ng8 19.g4 Kg6**
  also pass after **18...Ke8 19.g4 Ng8** and **18...Kg6 19.g4 Ng8**
  respectively. The larger proof has 2,496,238 states. The script
  uses the same stored stream for each move order.

## Replay

Use Linux, Bash, zstd and the [week build](../../../../build.sh)
dependencies. Verification requires neither a GPU nor table files.

```bash
w=bench/deterministic/week
d=$w/alternatives/bc6/overlap/ne7
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/bin"
bash "$d/replay.sh" "$t/bin" "$t/audit"
```

The script builds the White DAG tools unless an existing directory is
provided in `WHITE_DAG_BIN`. It checks all 181 [tree records](trees.tsv)
in `trees.zst` and all seven [DAGs](dags.tsv) using both independent
engines. The tree sign +1 means the side to move wins. The 25 roots
after White's other 18th moves therefore certify **Black** wins. The
remaining trees and all DAGs certify White wins. DAG rows record
history, sign, unfolded visits, distinct states, choices and height.
The replay reconstructs the ...Kg6 parent and checks the incomplete
16...Ne7 join separately. It requires the actual missing positions to
match the archived list.

## Search records

The first [GPU scout](scout.tsv) tested all 432 legal two-ply
continuations of 17...Kxf7 with the counter128 policy and a budget
of 3.2 million per position. The script regenerates the legal population
and compares it with that batch. Run IDs in `scores.zst` precede the
ordinary scout fields. Zero signs contribute no evidence. The other
recorded batches follow specific DFPN choices. They include the two
knight routes, the promotion threat on a7 and the 19.Kc4 lines.

[CPU splits](split.tsv) and [pilot searches](pilots.tsv) give settings
and counters for the contributing runs. In particular, DAGs 1 and 2
use three-piece pilot exits with profile 14, scale 0. DAG 3 uses four
pieces at 13/6. DAGs 4–7 use four pieces at 14/6. WDL pruning reached
six pieces. The [pilot](../../../../recovery/strike/ten-g3/pilot/)
proposed moves and the finisher played out table exits. Only legal-move
proofs were retained. The recorded runs cover the selected strategy
and omit unsuccessful exploratory profiles. They do not support a
CPU versus GPU speed comparison.

On a shared GB10, a complete CPU replay took 36.74 seconds with
806,336 KiB peak RSS. The measurement excludes compilation.
