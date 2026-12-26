# The 23.h4 defense after 22...Rf8

Black can force **at least a draw** by 23...Nb4, conditional on the listed giveaway tablebase entries. Against this move, 24.Nf5 also secures a non-loss for White. The two bounds imply a draw after that Black reply. Black may have a better move.

The position after 23.h4 is `5r2/3b4/np2p3/8/4P2P/6N1/6P1/8 b - - 0 23`. The checker derives it from the standard opening, including the knight promotion at c1. The last move resets the clock. The double step creates no legal en passant capture.

Across the 25 legal Black choices, the certificates establish 14 unconditional White wins, ten draws conditional on tablebases and one additional conditional Black non-loss. Only 23...Ba4 can still be a Black win. An absent strategy carries no result.

## Reproduction

Run `bash verify.sh` from this directory with Bash, a C++23 compiler, Cargo, curl and a SHA-256 utility. The script fetches 266 files totaling 9,702,472,288 bytes into temporary storage. Alternatively set `ANTICHESS_TABLES` to the absolute path of an existing flat directory of tables. Only the named files are made visible to the probe. Hashes refer to the [Lichess giveaway and pawnless tables](https://tablebase.lichess.ovh/tables/antichess/). No table data is distributed.

The C++ verifier independently replays the prefix and the finite strategy in each file. A .dag stream lists UCI choices on the named side's turns and ends at terminals. In a .cut stream every new nonterminal has an entry, a UCI choice for the named side, a dash for all opponent replies in UCI order, or an asterisk at an explicitly adjourned table position. Every edge into an adjournment must reset the clock. For the .dag and .cut formats the checker shares exact positions, rejects cycles and en passant repetition hazards, and permits at most 99 consecutive quiet plies. It enforces mandatory captures, five promotions including king, non-royal kings, no castling and victory when a player has no pieces or legal moves.

The Rust probe checks the resulting frontier with Shakmaty Antichess. It expresses each WDL entry from the named beneficiary's perspective. There are 9,835 distinct beneficiary and FEN pairs, 4,594 wins, 5,236 draws, four cursed wins and one blessed loss (the latter two categories treated only as draws under the 100-ply rule). Only this step depends on external table files. All counts in results.csv start immediately after the listed Black reply and stop at terminals or the first table entry. A dash in a strategy denotes universal branching, never a draw adjudication.

## Non-loss by a closed strategy graph

Both non-losses after 23...Rf1 and the Black non-loss after 23...Rf3 use .hold streams. The stream syntax matches .cut. Every beneficiary decision chooses a legal move, every opponent decision includes all legal moves, every reached terminal is a beneficiary win, and all edges into the table frontier explicitly reset the clock. The verifier accepts returns to an active state only in this format. It checks each vertex in full, including opponent replies that follow a back-edge in traversal order.

Following the strategy, a finite play must reach a winning terminal, a non-losing table leaf or a rule draw. Infinite play is also harmless for a non-loss claim. Captures and pawn advances can occur only finitely often. Any endless continuation would eventually consist entirely of quiet moves, triggering the draw limit. A draw by repetition likewise cannot cause a loss. Thus a back-edge can support a non-loss bound but never a winning proof. The 31 and 14 depth-first back-edges for Black after Rf1 and Rf3, and the four for White after Rf1, are traversal statistics. The expanded counts and path lengths are intentionally blank.
