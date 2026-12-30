# A forced capture overturns a promising defence

**Black loses after 6...Qb8 in three related lines.** The common prefix is **1.c4 b5 2.cxb5 d6 3.a3 Na6 4.bxa6 Bxa6 5.Ra2 Bxe2**. After any of 6.Nxe2, 6.Kxe2 or 6.Bxe2, White answers 6...Qb8 with **7.Qa4!**. Black must play 7...Qxb2, and 8.Rxb2 starts a verified White win. Antichess kings have no royal privileges.

| White recapture | Black reply | Winning White move | Verified nodes from White’s turn |
|---|---|---|---:|
| 6.Nxe2 | Qb8 | 7.Qa4 | 1,459 |
| 6.Kxe2 | Qb8 | 7.Qa4 | 1,908 |
| 6.Bxe2 | Qb8 | 7.Qa4 | 10,146 |
| 6.Nxe2 | f5 | 7.g4 | 1,620 |
| 6.Kxe2 | h6 | 7.Nf3 | 41,380 |

The fourth recapture changes the tactic. After **6.Qxe2 Qb8**, White must play **7.Qxe7**. We did not establish the outcome there. Other Black choices remain open, as do 3.a3 and 1.c4.

## Why check the other side early?

We first tried to prove Black wins after 6.Nxe2 Qb8 or 6.Kxe2 Qb8. We refuted **18 of 22** White choices in the knight line and **19 of 23** in the king line. Then a White-directed proof search found 7.Qa4 in each. The same move worked after 6.Bxe2. A single verified winning reply settles the position for White regardless of how many alternatives lose.

| First two lines | Black wins among White's seventh moves |
|---|---:|
| Four proof libraries with up to three plies of linking | 13 |
| After adding transfers and targeted repairs | 26 |
| After further CPU searches | 37 |

The [reply list](children) records the Black-directed pass **before** the White counterproofs. An unresolved entry there means that pass could not prove Black wins. It carries no draw claim.

We adapted fifteen [donor strategies](donors.tsv.gz) from **3.a4** to **3.a3**. Eleven survived unchanged. Four needed a different continuation. Reconstructing the ancestors closed one seventh move immediately. Searching twelve missing replies with a 260,000-slot DFPN budget closed another twelve. A separate 2,600,000-slot search added eleven more. The five White wins in the first table came from searching the reverse objective.

## Scope of the results

The [control measurements](coverage.tsv) include all 42 final histories and their ancestors through 2...d6. They use three frozen worker snapshots and one later, consistent local copy. Both depth-zero and depth-three linking returned just the same thirteen previously covered leaves. Zero means unresolved by that control. We also compared the positions, including side to move and en passant, against the local historical status index. No signed historical match appeared in these paths. This establishes a gain over the sampled records. It does not establish historical priority.

The [proof archive](proofs.tsv.gz) and [signed results](results.tsv) include 13 controls, 13 transferred or repaired Black wins, 11 further Black wins and five White wins. Each sign is from the side-to-move perspective. Both independent checkers replay all 42 complete histories, covering 62,370 proof nodes.

## Reproduction

From the project root, replay the certificates with Bash, a C++23 compiler, GNU coreutils and gzip. No private database or GPU is needed.

```bash
p=$PWD/bench/deterministic/week/parallel
bash "$p/followup/replay.sh"
```

To regenerate the 29 results outside the control, install the SQLite and Zstandard development libraries and run the following. The rebuild uses the selected donors, regenerates the other replies, and compares the resulting proof bytes. The private snapshots are required only to repeat the original control survey.

```bash
D=$(mktemp -d)
bash "$p/build.sh" "$D/bin"
bash "$p/followup/rebuild.sh" "$D/bin"
```
