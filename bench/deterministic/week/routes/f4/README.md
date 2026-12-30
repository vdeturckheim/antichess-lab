# White wins after 3.f4 a6 and 3.f4 a5

The line starts with **1.c4 b5 2.cxb5 d6 3.f4**. After 3...a6 White must play 4.bxa6. After 3...a5 the same move is an en passant capture. Each move leaves the same board with Black to move. The two histories have different earlier positions, so both need full replay.

[The original proof](proof.tsv.gz) is a win for White after 3...a6. It contains 241,795 nodes. The same tree works after 3...a5. Both independent programs agree on the [two outcomes](signs). This rules out two choices of Black's third move. It leaves twelve other replies unclassified in the 3.f4 row.

Worker D's [six CPU repair runs](history.tsv) used 110 [bounded searches](steps.tsv). Their counters total 1,581,766,985 node visits. The winning run finished in 14 steps on wave 31. It used a shared library that includes other CPU and GPU work, so those visits do not account for the entire cost of discovery. Historical priority is unknown.

History columns are the full path, desired winner, steps, mover-relative result, certificate size, open positions, graph size, library hits, inserts, wave and initial missing replies. Step columns are wave, full path, allocation, profile, scale, split depth and expanded nodes, retained proofs, pending positions and cumulative library hits reported by [repair](../../repair.cpp).

Run the [opening replay](../../replay.sh) with a compiled week binary directory. It starts from a clean database, imports only the first f4 proof and then uses [the production transfer](../transfer.sh) to extract subtrees and replay them at unresolved fourth moves. Settlement checks every legal reply before promoting the result. The test requires the second win, validates the counters and recomputes the 114/105 opening census.
