# The 23.h4 defense after 22...Rf8

Black wins by **23...Ba4**, conditional on the listed giveaway tablebase entries. In the resulting position the strategy handles every legal White reply, including the critical 24.h5 Rc8. The separate 23...Nb4 24.Nf5 line is a draw conditional on tablebases.

The position after 23.h4 is `5r2/3b4/np2p3/8/4P2P/6N1/6P1/8 b - - 0 23`. The checker derives it from the standard opening, including the knight promotion at c1. The last move resets the clock. The double step creates no legal en passant capture.

Across the 25 legal Black choices, the certificates establish 14 unconditional White wins, ten draws conditional on tablebases and one conditional Black win. Thus 23...Ba4 is the only winning choice for Black under these assumptions.

## Reproduction

Run `bash verify.sh` from this directory with Bash, a C++23 compiler, Cargo, curl and a SHA-256 utility. The script fetches 338 files totaling 13,660,857,760 bytes into temporary storage. Alternatively set `ANTICHESS_TABLES` to the absolute path of an existing flat directory of tables. Only the named files are made visible to the probe. Hashes refer to the [Lichess giveaway and pawnless tables](https://tablebase.lichess.ovh/tables/antichess/). No table data is distributed.

The C++ verifier independently replays the prefix and the finite strategy in each file. A .dag stream lists UCI choices on the named side's turns and ends at terminals. In a .cut stream every new nonterminal has an entry, a UCI choice for the named side, a dash for all opponent replies in UCI order, or an asterisk at an explicitly adjourned table position. Every edge into an adjournment must reset the clock. For the .dag and .cut formats the checker shares exact positions, rejects cycles and en passant repetition hazards, and permits at most 99 consecutive quiet plies. It enforces mandatory captures, five promotions including king, non-royal kings, no castling and victory when a player has no pieces or legal moves.

The Rust probe checks the resulting frontier with Shakmaty Antichess. It expresses each WDL entry from the named beneficiary's perspective. There are 13,918 distinct obligation and FEN pairs, 8,696 wins, 5,217 draws, four cursed wins and one blessed loss (the latter two categories treated only as draws under the 100-ply rule). Only this step depends on external table files. All counts in results.csv start immediately after the listed Black reply and stop at terminals or the first table entry. A dash in a strategy denotes universal branching, never a draw adjudication.

## Non-loss by a closed strategy graph

Both non-losses after 23...Rf1 and the Black non-loss after 23...Rf3 use .hold streams. The stream syntax matches .cut. Every beneficiary decision chooses a legal move, every opponent decision includes all legal moves, every reached terminal is a beneficiary win, and all edges into the table frontier explicitly reset the clock. The verifier accepts returns to an active state only in this format. It checks each vertex in full, including opponent replies that follow a back-edge in traversal order.

Following the strategy, a finite play must reach a winning terminal, a non-losing table leaf or a rule draw. Infinite play is also harmless for a non-loss claim. Captures and pawn advances can occur only finitely often. Any endless continuation would eventually consist entirely of quiet moves, triggering the draw limit. A draw by repetition likewise cannot cause a loss. Thus a back-edge can support a non-loss bound but never a winning proof. The 31 and 14 depth-first back-edges for Black after Rf1 and Rf3, and the four for White after Rf1, are traversal statistics. The expanded counts and path lengths are intentionally blank.

## Winning strategy

The stream `streams/d7a4-black.cut` covers all seven White decisions at move 24. The combined finite graph has 23,101 states, 10,704 Black choices and 4,109 distinct table frontiers. Every one of these frontiers must be a strict win for Black. The Rust verifier uses a separate `mustwin` obligation and rejects cursed wins as well as draws and losses. The winning stream cannot use the cyclic format. The longest path before a terminal or table entry has 55 plies, and the longest consecutive quiet segment has 29 plies. Both lengths exclude 23...Ba4 itself, which raises the clock to one. No distance to a terminal beyond an external table entry is claimed.

The replay checks `ba4.csv` directly against the shared strategy. Each row starts after a White move, counts the resulting Black-to-move position and measures expanded play through terminals or fresh table entries. Repeated subgraphs count again on each visit in this expanded measure.

| White | Black | Expanded positions | Maximum plies |
|---|---|---:|---:|
| e5 | Rd8 | 4,746 | 45 |
| Ne2 | Rf4 | 7 | 6 |
| Nf1 | Rf1 | 91 | 15 |
| Nf5 | exf5 | 4 | 3 |
| Nh1 | b5 | 1,106 | 22 |
| Nh5 | Rf4 | 7 | 6 |
| h5 | Rc8 | 109,632 | 54 |

The search split the h5 line again immediately after Rc8. It solved the six White replies independently with CPU depth-first proof-number search and giveaway WDL lookups, then combined the resulting strategies by exact position. Exporting solved choices in child-before-parent order helped avoid circular dependencies when several search layers assigned different moves to the same position. The replay checks the combined graph independently of this heuristic. These are upper bounds on proof size. No minimality or priority claim is made.
