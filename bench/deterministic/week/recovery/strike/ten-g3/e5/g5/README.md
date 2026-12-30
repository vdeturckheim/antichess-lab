# 15...g5 loses to 16.h4

**White has a verified win** after 13.Bh3 e5 14.Bxc8 Rxc8 15.e3 g5 in the [10.g3 branch](../../). This removes one of Black's 23 legal replies to 15.e3. Other replies remain under investigation in the [13...e5 study](../). The proof starts from the exact history in [manifest](manifest).

## How the sacrifice works

White plays **16.h4**, forcing 16...gxh4. White has two mandatory captures, 17.gxh4 and 17.Rxh4. The proof uses **17.Rxh4**. That activates the rook for a second sacrifice. All 21 Black replies are covered.

The last branch to close went through the following moves.

```text
17...Kb5 18.Rxh7 Rxh7 19.cxb5 Rh3 20.Nxh3 Ne7
21.b6 axb6 22.f4 exf4 23.exf4 Nc6 24.Kc3
```

After 18.Rxh7 Black can take the pawn with 18...Kxc4 or take the rook. Against 18...Rxh7 White has only one legal move. **19.cxb5 captures Black's king.** In antichess a king has no special immunity, and its capture does not end the game. After 21.b6 the pawn forces one of Black's two neighboring pawns to capture. The line above follows the a-pawn. After 23.exf4 the final problem was to cover 23...Nc6 alongside fourteen other legal replies. The strategy plays 24.Kc3 there.

The other two difficult defenses at move 17 also illustrate the role of compulsory capture. Both reach an en passant capture.

```text
17...Nf6 18.Rxh7 Nxh7 19.e4 Kb5 20.cxb5 a5 21.bxa6 e.p.
17...Nh6 18.Rxh6 Kb5 19.Rxh7 Rxh7 20.cxb5 a5 21.bxa6 e.p.
```

The [four example lines](lines.uci) use UCI coordinates. The replay script tests each one against the actual proof.

## Discovery and compression

The [111 native CPU trials](search.tsv) used shared proof-number search and previously verified White subtrees. The first split after 15...g5 left the three replies above. Merging the next two rounds produced frontiers of 23 and 84 positions. The final round searched those 84 separately. These four recorded rounds total 1,540,023,400 expansions and 177.58 summed process wall seconds on shared hardware. They exclude other attempts, the endgame searches, stitching, and independent replay. Counts can include repeated work.

Search used [public giveaway tablebases](https://tablebase.lichess.ovh/tables/antichess/) to prune adverse outcomes at six pieces or fewer. Deferring favorable exits until three or four pieces often made it easier to construct explicit strategies. A separate pass converted each useful exit into legal moves with distance-to-zeroing hints or bounded search. It enumerated all replies and rejected incomplete strategies. No table data are in the archive.

One example of search sensitivity came after 17...Nh6 in the line above, continuing 21...Rxh4 22.gxh4 Re8 23.Rb2 Rf8. The [two logged attempts](planner.tsv) used identical table thresholds. Profile 16 at scale 4 exhausted 30 million slots. Profile 14 at scale 0 found the 24.Rb1 plan in 567 slots. Both the profile and scale changed, so this observation cannot isolate their effects.

The search produced 71 individually checked sibling strategies along the path to 23...Nc6. The remaining board required a different plan. Starting with 24.Kc3, a pilot search with profile 14, scale 4 and a 21-million-slot budget produced 631 candidate histories in 7,648,073 expansions. After enumerating Black responses and merging shared states, the assembler reached 562 four-piece positions. A second pass using 100,000 slots per position, profile 16 and scale 4 pushed 527 of these into smaller endings. The residual tables were replaced by moves. This yielded a checked 3,111,184-state strategy for the last branch. Merging all 72 strategies and reselecting moves on shared boards gave the final certificate.

## Independent replay

The [archive](proofs.zst) contains White's UCI choices in traversal order. Both native verifiers reconstruct all Black moves from the complete prefix and independently check legality, termination, cycles and draw safety. The [result](sign.tsv) is **3,442,498 distinct states**, 2,134,698 White choices, and at most 188 additional plies. Expanding the shared graph as a tree would visit 134,559,399,393,594,383,513,528 nodes. This last number counts repeated subtrees.

Run from the repository root. No GPU, tablebase or search cache is needed.

```sh
week=bench/deterministic/week
tmp=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$tmp/bin"
bash "$week/recovery/pawn/nh4/build.sh" "$tmp/bin" "$tmp/white"
bash "$week/recovery/strike/ten-g3/e5/g5/replay.sh" "$tmp/white"
```
