# 10.g3 and the bishop promotion

**10.g3 is still open.** A verified White win rules out one previously selected Black continuation. A separate Black strategy has one remaining White reply at move 13. Both refer to the exact history in [root](root) after 1.c4 Nc6 2.Qc2 f5 3.Qxf5 b5 4.Qxb5 Nb4 5.Qxd7 Kxd7 6.Na3 Nxa2 7.Rxa2 e6 8.Ra1 Bxa3 9.bxa3 Qg5 10.g3.

**Update.** The [complete 13...Kb5 proof](ne7/) leaves only 13...e5 outside the White wins after 13.Bh3. The [13...e5 follow-up](e5/) narrows White’s play to 15.e3. The [15...g5 result](e5/g5/) now covers one more Black reply to 15.e3. The table below records the earlier search.

## A branch to discard

After 10...Qxd2 11.Kxd2 Kc6 12.Ra2 Ne7, the following line ends in a **White win**.

```text
13.e3 Kb5 14.cxb5 Ba6 15.bxa6 Rhb8 16.Bb5 Rxb5
17.Kc3 Rb7 18.axb7 e5 19.bxa8=B e4 20.Bxe4 Nc8
```

White plays 21.Bxh7. The certificate covers all nine Black replies. For example, after 21...g6 22.Bxg6 it covers all seven continuations, including 22...c5 23.e4. The previous Black search had 29 unresolved positions after 22...c5. Reversing the search proved that White can win against that entire Black plan. Black may choose another move earlier. The result does not settle 12...Ne7 or establish that promotion to a bishop is unique.

The original tree has 65,346 nodes. Reusing shorter strategies at shared positions gives 58,836 nodes when expanded, 22,153 distinct positions, 10,536 recorded White choices and a maximum continuation of 72 plies. The compressed strategy passed both DAG checkers with the entire opening history.

## Earlier search for another Black strategy

The counts below refer to immediate legal replies. Each counted reply has a separate checked win for the named player. Each row assumes the moves leading to it. The table does not estimate the fraction of the opening solved.

| Position | Verified wins | Remaining replies |
|---|---|---|
| 10...Qxd2 | Black 1/2 | 11.Kxd2 |
| 11.Kxd2 Kc6 | Black 21/22 | 12.Ra2 |
| 12.Ra2 Kb6 | Black 22/23 | 13.Bh3 |
| 13.Bh3 | White 20/22 | 13...Kb5 or 13...e5 |
| 13...Kb5 14.cxb5 | White 15/16 | 14...e5 |
| 14...e5 15.Bxc8 Rxc8 16.b6 | White 1/2 | 16...axb6 |
| 16...axb6 17.Nh3 | White 14/16 | 17...Rf8 or 17...Ne7 |

The last three rows test White counterplay. The [17...Rf8](follow/) and [17...Ne7](ne7/) certificates together close them for White.

## Replay and regeneration

From the repository root on Linux with C++23, SQLite and Zstandard, run

```sh
week=bench/deterministic/week
p="$week/recovery/strike/ten-g3"
tmp=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$tmp/bin"
bash "$p/replay.sh" "$tmp/bin"
bash "$week/recovery/pawn/nh4/build.sh" "$tmp/bin" "$tmp/white"
bash "$p/compact.sh" "$tmp/white" "$tmp/dag"
```

The two independent rule implementations replay 95 full-history trees with 179,758 nodes in total. The script also enumerates the legal moves at the seven checkpoints. The [22 earlier siblings](siblings.zst) came from the checked book. To repeat the searches for the other 73 trees, run

```sh
JOBS=2 bash "$p/regenerate.sh" "$tmp/bin" "$tmp/white/shared/split" "$tmp/search"
bash "$p/extension.sh" "$tmp/bin" "$tmp/white/shared/split" "$tmp/further"
bash "$p/seed.sh" "$tmp/bin" "$tmp/white/shared" "$tmp/seed"
```

[Primary trials](search.tsv) and [extension trials](extension.tsv) include budgets, proof numbers, reuse counts, expansions and per-process elapsed times under concurrent load. The initial 13...Kb5 trial appears in both recipes. These are the trials used to regenerate the certificates. Exploratory work and independent replay are excluded. Unfinished searches have no game value assigned.

The final command is a controlled test of proof reuse. It reserves separate tags for shared search entries and imported proofs. At 500,000 slots with profile 16, scale 4 and extraction depth 1, an empty search after 12...Kb6 proved 15 of 23 White replies for Black. Loading the 22 known wins recovered all 22 and left only 13.Bh3. That measures recovery of prior work. It supplies no evidence of a faster first discovery.
