# Reusing a forced strategy on a different board

A losing certificate supplies a winning continuation after **every** legal move of the side to move. If a different position has the same legal moves, the old continuations might still work. In particular, a mandatory capture can make many differences elsewhere on the board irrelevant. Equality of moves by itself proves nothing. New legal moves can appear on a later turn.

[shape.cpp](shape.cpp) indexes requests by turn, number of men and the sorted list of legal moves including promotion pieces. Each requested position is indexed both directly and after each legal move. As source proofs are replayed, the program tests losing subtrees that match these signatures on **different piece layouts**. A checked loss after a legal move also gives a one-move winning witness at the requested position. Every candidate and its enclosing strategy must pass full-history replay. No neural evaluation or estimated sign is accepted. The pass ignores positions below 24 men, stops after 5,000 attempts per target and retains the first accepted proposal. Input order can affect the results.

[reduce.sh](reduce.sh) first tries ordinary [subtree reuse](../../reuse/), then the move-set match, then bottom-up composition and a final independent opening replay. It emits a remaining plan and one search representative per identical FEN. Keep every alias in the plan. A miss on a representative can leave other histories worth trying and even a successful proof must be replayed at each destination.

## Fixed public corpus

On the 109 third-reply roots, the 846 published source rows supplied 76 ordinary matches among 21,380 targets. The move-set pass then recovered **40 more White wins** after particular Black fourth moves, totalling 2,081 replay nodes. The [40 candidates](extra.tsv.gz) were absent from that pass's exact hits. Other searches may already know these positions. No extra third-reply root closed.

## Deeper experiment

We ran the planner on the [29 last defenses](../../results/last.txt), expanding them through White's fifth move and Black's response. The first frontier had 499 White moves and 5,143 Black replies. Two of the 29 pairs of moves reached the same FEN through ordinary capture and en passant. The original path histories were retained throughout.

To generate a source set, we queried a local live subtree index and a frozen archive on one worker. We supplemented those matches with public subtree transfers, previously checked search evidence and bounded native CPU probes. In one fifth-reply batch, 213 paths with just one uncovered defense per plan reduced to 171 exact FENs. A 1.6M-slot search per representative with one profile gave 54 direct proofs in 70.26 seconds on one CPU thread. Another targeted series used two profiles at 13M slots. All input strategies are included as [130 verified records](sources.tsv.gz). The live snapshots are not required to replay this set.

| Stage | Count |
|---|---:|
| Exact root and subtree hits | 143 |
| Additional move-set hits | 3 |
| Distinct keys after composition | 207 |
| White fifth moves with a verified Black response | 70 |
| Remaining fifth-reply tasks | 4,923 |
| Exact FEN representatives of remaining tasks | 4,740 |

The 207 paths comprise 70 wins for Black after White's fifth move, 70 losses for White after a specific response, and 67 wins for White after a specific response. The total of 707,759 replay nodes counts overlapping trees. On **3.f4 Nh6 4.g4 Bxg4**, 17 of 22 White fifth moves have verified winning responses for Black. The remaining five were still unknown after another 28M-slot search for Black. No last defense or opening was resolved.

## Reproduce from the repository root

```bash
set -eo pipefail
d=bench/deterministic
r=$d/experiments/reuse
w=$(mktemp -d)
bash "$d/build.sh" "$w/bin"
bash "$r/verify.sh" "$w/bin"
bash "$d/reuse/d6.sh" "$w/archive"
bash "$r/reduce.sh" "$w/bin" "$d/d6-open.txt" "$w/archive/corpus.tsv" "$w/public"
gzip -dc "$r/extra.tsv.gz" | cmp - "$w/public/shape.tsv"
gzip -dc "$r/sources.tsv.gz" >"$w/source"
bash "$r/reduce.sh" "$w/bin" "$d/results/last.txt" "$w/source" "$w/deeper"
```

For a separate live probe, [sweep.cpp](sweep.cpp) requires two compact, 256 MiB, four-entry-bucket indices built with the same native hash implementation. Each directory must contain its matching index.bin and certificates.tsv. Use isolated snapshots or append-only journals. Supply headerless full opening keys, one per line. The program only reads the index and bounded journal ranges. It limits each run to 512 MiB of candidate reads, each proof to 8 MiB at lookup and each root to 5,000 node visits. En passant changes are only proposals. It searches to a chosen depth plus at most eight additional forced plies, then checks any result at its requested opening history.

```bash
g++ -O3 -std=c++20 -I. "$r/sweep.cpp" -o "$w/sweep"
"$w/sweep" "$BOOK" "$ARCHIVE" 3 <keys.txt >"$w/probed"
"$w/bin/check" <"$w/probed"
```
