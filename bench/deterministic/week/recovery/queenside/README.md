# Six capture orders after 2.Qa4

**7.Rb1 loses to 7...Qb8.** This resolves one of the six histories
left in the [earlier strategy](../../alternatives/qa4/open.txt).
**2.Qa4 is still open.** Both results concern antichess with compulsory
captures and non-royal kings.

```
1.c4 Nc6 2.Qa4 b5 3.Qxb5 Nb4 4.Qxd7 Bxd7
5.Nc3 Nxa2 6.Nxa2 Nh6 7.Rb1 Qb8
```

A frozen worker cache supplied a 13,046-node Black win against 7.Rb1.
Using its first move, independent CPU search rebuilt an 8,669-node tree
including the root. Searching each of White's 19 legal replies separately
and combining the selected wins reduced the tree to **8,595 nodes**.
Both replay engines check the entire result, exported as `rb1.tsv`.
The worker cache is unnecessary for replay or regeneration. The search
provides no minimality guarantee.

## Two shared positions after 5.g4

After **5.g4 Bxg4**, Black has verified wins against 16 of 19 White
choices. The three remaining moves here are **6.a4, 6.Na3 and 6.Nc3**.
The last is particularly useful for testing strategy reuse.

After 6.Nc3 Black can offer the queen on d2 (Q), bishop on e2 (B)
and knight on a2 (N) in all six orders. For example, try QBN.

```
6...Qxd2 7.Kxd2 Bxe2
    8.Bxe2  Nxa2 9.Nxa2 g5  10.Bd3
    8.Ngxe2 Nxa2 9.Nxa2 Nf6 10.c5 Kd7 11.b3
```

These are the **only two holes** under 6.Nc3 for this Black strategy.
Other legal White responses, including captures with different pieces,
have Black winning certificates. The two holes remain unproved with
Black to move.

Switching the order of the sacrifices reaches the same two full FENs
at move nine, six times each. The script transplants the subsequent
winning siblings and checks each entire history. Three of the orders
allow an extra branch through Rxa2 that reaches the same third
unresolved board after 12.bxa3. That branch is avoidable in QBN.

| Black order after 6.Nc3 | Verified siblings from 2.Qa4 | Nodes across siblings | Open histories |
|---|---:|---:|---:|
| QBN | 172 | 134,614 | 8 |
| BQN | 173 | 167,432 | 8 |
| BNQ | 173 | 167,513 | 8 |
| QNB | 196 | 137,785 | 9 |
| NBQ | 198 | 171,563 | 9 |
| NQB | 197 | 138,723 | 9 |

QBN has the smallest retained tree total. Its [eight open keys](open.keys)
include 5.Na3, three deep positions reached by 5.Nc3 and 7.c5, the two
short gaps after 5.g4 and the two lines above. The previous strategy
stopped at 5.g4 itself. Counts at different depths do not measure
percentage solved or remaining work.

## A counterexample with en passant

Revisit the earlier [two paths to move nine](../../alternatives/qa4/joins.txt).
After 9...Ng4 10.hxg4 f5 11.gxf5, Black loses with either 11...e5 or
11...e6. White must capture on e6, using en passant against e5. Each
of the four full histories has a 27-node White win in `white.tsv`.

## Reproduce

Use Linux, Bash, GNU coreutils, awk, gzip and a C++23 compiler.
Run from the repository root with a fresh output directory.

```bash
d=bench/deterministic/week/recovery/queenside
tmp=$(mktemp -d)
bash "$d/replay.sh" "$tmp/checked"
bash "$d/replay.sh" "$tmp/rebuilt" --rerun
```

The first command replays [206 seed rows](pieces.tsv.gz), computes the
legal siblings of each partial strategy and checks every transported
or composed result. The [507 additional Black certificates](expected.sign)
contain 589,645 nodes summed across histories, including repeated
positions and overlapping subtrees. The 81 inherited certificates
are also checked. The replay requires exact agreement on the outcome
and node count from two native rule implementations.

The second command rebuilds the seeds byte for byte with no database
and repeats the checks. The [72 retained CPU jobs](trials.tsv) expanded
74,304,919 nodes in 16.729 summed search seconds under concurrent load.
This excludes exploration, compilation, composition and replay. Columns
are job ID, full history, target side, slot limit, profile, scale,
extraction depth, expansions, used slots, emitted proofs, unresolved
frontier count and search seconds. Frontier entries carry no verdict.

To add Black wins at any subset of the eight QBN gaps, use a TSV file
with one full history, a tab and a proof JSON object per line.

```bash
bash "$d/assemble.sh" "$tmp/checked" new-proofs.tsv "$tmp/next"
```

The assembler rejects unexpected histories, checks both signs and
writes remaining keys to `remaining`. A nonempty `qa4.tsv` requires
independent verification from 2.Qa4. An empty input file is a useful
negative control and leaves all eight gaps open.
