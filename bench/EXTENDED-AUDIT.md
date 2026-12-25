# Extended opening audit and a 25-node study

On 25 December 2026 the [extended screen](frontier/results/ext/results.csv)
returned **357 verified wins for the side to move** from 766 inputs.
White won 278 and Black won 79. The other 409 remained unknown.
All 357 [certificates](frontier/results/ext/proofs.tar.gz) passed a second
replay against their [FENs](frontier/results/ext/input.tsv). Each win
refutes the preceding move from a named position. This screen alone
left at least one unanswered move at each parent.

## The pawn that gives White stalemate

The smallest certificate in this run starts in the
[Two Knights Attack](https://antichess.onrender.com/openings/#pgn=e3_e6_Ba6_Nxa6_b4_Bxb4_Nh3_Bxd2_Nxd2)
after **1.e3 e6 2.Ba6 Nxa6 3.b4 Bxb4 4.Nh3 Bxd2 5.Nxd2 g6**.
White has 13 pieces and 29 legal moves. Every Black reply in the
following strategy is the **only legal move**. This makes the 24-ply
line plus its starting node a complete proof.

| Moves | Why they work |
|---|---|
| 6.Qh5 gxh5 7.g4 hxg4 8.c4 gxh3 | The g-pawn takes the queen, pawn and knight. From h3 it now blocks White's h2 pawn. |
| 9.c5 Nxc5 10.Ne4 Nxe4 11.Bb2 Nxf2 | White brings the a6 knight across the board, feeding it three pieces. |
| 12.Bxh8 Nxh1 13.Kf2 Nxf2 | White must capture on move 12. Taking the rook leaves the knight alive. The other legal move is Kxf2. On move 13 White offers the non-royal king. |
| 14.e4 Nxe4 15.Bc3 Nxc3 16.Rc1 Nxa2 17.Rxc7 Qxc7 | White's only remaining piece is the blocked h2 pawn, with nothing to capture on g3. White wins by stalemate. |

This demonstrates a winning strategy. The screen did not prove that
24 plies is the shortest possible win. Replay from the repository root
after building the C++ tools.

```sh
bash bench/frontier/replay.sh ext
d=bench/frontier/results/ext
k=e2e3e7e6f1a6b8a6b2b4f8b4g1h3b4d2b1d2g7g6
tar -xOzf "$d/proofs.tar.gz" "$k.json" > build/stalemate.json
build/replay "$(awk -F '\t' -v k="$k" '$1==k{print $2}' "$d/input.tsv")" build/stalemate.json
# win,25
```

## Other candidates for review

These examples are outside the prior results found in the checks below.
The opening links identify the **parent**, and the final column counts
nodes in the replayed strategy for the indicated continuation.

| Parent | Losing choice and winning response | Nodes |
|---|---|---:|
| [Computer Attack](https://antichess.onrender.com/openings/#pgn=e3_c5_Ba6_Nxa6_b4_cxb4_d3) | 4...b5 5.Nc3 | 330,969 |
| [Brazilian Bishop Attack](https://antichess.onrender.com/openings/#pgn=e3_e6_Ba6_Nxa6_b4_Bxb4_Qg4_Bxd2_Bxd2) | 5...Ke7 6.Qxe6 | 246,504 |
| [Liardet Attack](https://antichess.onrender.com/openings/#pgn=e3_e6_Ba6_Nxa6_Qf3) | 3...c6 4.Qxc6 | 163,602 |

The Liardet position is especially attractive for follow-up. In this
snapshot 28 of its 30 legal replies allowed verified White wins. Only
3...b6 and 3...Qg5 remained unknown.

## Offline comparison

The 357 wins have distinct piece placements with side to move. We used
that deliberately broad identity for overlap detection, ignoring clocks
and en passant. It can overstate prior coverage. Proof reuse still needs
the full rules and history.

* No match occurred among the 620 nonempty prefixes from the
  [334-entry opening dataset](https://huggingface.co/datasets/Lichess/antichess-chess-openings/tree/b1da9cfda4c815fd8b2f2905336c5ee5e4f38e9f).
  We also reconstructed the targets of 132 cached [Solution Explorer](https://antichess.onrender.com/)
  links and 33 cached [Watkins](https://antichess.onrender.com/watkins/)
  links. None matched. Those pages were sampled for the [earlier audit](OPEN-QUESTIONS.md),
  with limited coverage of the deeper 1.e3 branches.
* The earlier [campaign](results/campaign.tar.gz) and [weighted-search](results/pressure/raw.tar.gz)
  records yielded three matches. The campaign recorded wins after
  1.c3 e6 2.d4 and 1.e3 e6 2.c3, the latter also reached via 1.c3 e6 2.e3.
  The scale experiment covered 1.e3 c5 2.Qf3 d6.
* We compared all 357 roots against every node of 647 local certificates,
  excluding self-matches. This included the 357 extended trees,
  [173 earlier children](frontier/results/children/proofs.tar.gz),
  [109 openings](frontier/results/openings/proofs.tar.gz), five
  [campaign proofs](results/proofs/), [1.Nc3](results/pressure/Nc3.json.gz)
  and two proofs from the weighted-search archive. The 3,638,001 node
  visits produced one additional overlap. The board after 1.c3 e6 2.a4
  occurs after 1.a4 e6 2.c3. The raw en passant fields differ.

That leaves **353 candidate gaps in the checked material**. We did not
exhaustively query the complete Watkins proof, other public repertoires
or private work. Absence from these samples does not establish a first
discovery. This audit refers to the results CSV with SHA-256
`b4ccefc9f4a4ed9ec53b14624640976a5f4b07b3b148ccd02fc25bd3293b2691`.
