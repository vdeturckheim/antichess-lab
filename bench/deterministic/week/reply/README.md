# Which Black replies still work after 1.c4 b5 2.cxb5 d6?

The six archived surveys cover **4,474 distinct move histories**. At each target Black is to play. Two replay engines agree on 753 Black wins and 148 White wins. The other 3,573 histories are unresolved here. These counts include overlapping subtrees and positions reached by different move orders.

The useful unit of progress is a complete defense against every legal White answer. In stages 2–6 the survey examined 519 possible Black moves. **White can refute 81 of those moves** using the supplied certificates. None of the 519 has a Black win proved against every answer in this archive. The remaining 438 moves are undecided. This is a snapshot of selected lines in the [2...d6 investigation](../final/README.md). It does not decide 1.c4.

## Survey design

Each stage starts from the same opening through 2...d6. A seed in stages 2–6 is a selected history ending in a White move. From every such seed we generated all legal Black moves, then all compulsory or otherwise legal White answers. Starting a new stage involved selecting seeds from the previous stage. Counts therefore describe local coverage.

| Stage | Seed selection | Seeds | Black moves | Surveyed histories | Black wins | White wins | Refuted Black moves | Search cap |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| 1 | Previously unresolved fourth moves by White | — | — | 709 | 0 | 0 | — | 480,000 |
| 2 | Every stage 1 history with 3...Nc6 | 8 | 184 | 2,362 | 620 | 39 | 32 | 270,000 |
| 3 | 3...Nc6 4.bxc6 Bb7 5.cxb7 | 7 | 147 | 907 | 52 | 64 | 19 | 1,750,000 |
| 4 | 5...Qd7 6.bxa8=Q after 3.a3, 3.Na3, 3.b3, 3.b4 or 3.f4 | 5 | 125 | 285 | 53 | 6 | 6 | 3,350,000 |
| 5 | 3.f4 line through 6...Qc8 7.Qxc8 | 1 | 17 | 40 | 1 | 1 | 1 | 29,500,000 |
| 6 | Each White capture after 7...Nh6 or 7...Kd8 | 4 | 46 | 171 | 27 | 38 | 23 | 4,400,000 |

Stage 2 includes 3.Qc2 Nc6 4.Qxc6, which explains the drop to seven seeds at stage 3. Stage 6 covers 7...Nh6 8.Qxe8 or 8.Qxc7 and 7...Kd8 8.Qxd8 or 8.Qxc7. Kings can be captured in antichess.

[The survey](survey.cpp) used target 1, scale 4 and profile 16 except for profile 14 in stage 6. Of the 901 certificates, 82 came from the book and 819 were returned by search. The logged expansion count is 4,406,473,779. The 608,025,047 microseconds sum per-history intervals across parallel jobs. They cannot be used as elapsed time to proof or as a CPU versus GPU comparison. The independent verifiers visited 1,067,181 nodes across the 901 certificates.

## How stage 1 got 709 targets

1. The 109 [starting histories](../../d6-open.txt) each end with a Black third move. Expanding all legal White replies gives **1,181** fourth-move histories.
2. The [3.a3 strategies](../shortcut/automatic/) rule out 3...a5 and 3...a6. After either move White wins with the sole legal capture 4.bxa6, en passant in the first case. Removing those two Black choices leaves **107** histories and **1,179** fourth-move answers.
3. The [support archive](support.tsv.zst) supplies verified Black wins for **470** of those answers. The remaining **709** exactly match stage 1. The audit checks the full partition by key and pins the sorted selection by SHA-256.

The support archive contains only full UCI keys and compact proof JSON. To reconstruct it we checked the hashes of the exchanged proof bundles, selected fourth-move rows in the original scope, kept the shortest serialized witness per key and replayed the resulting 470 strategies with both verifiers. They contain 4,568,766 expanded nodes. This reconstructs the exclusions from saved witnesses without relying on the original book state or insertion order. Those strategies and the two earlier White wins are separate from the survey counts.

## Where one proof would suffice

For the proposed Black line **3...Nc6 4.bxc6 Bb7 5.cxb7 Qd7** there are five promotion choices on a8. After 3.a3, 3.Na3, 3.b3, 3.b4 and 3.f4, Black wins against every promotion except the unresolved queen promotion. After 3.a4 the one unknown is 6.bxa8=K. In each of these six lines a verified Black win for the missing promotion would certify that particular White third move.

Two alternatives illustrate why every capture matters.

- After 3.f4, extending the queen line with **6...Qc8** leaves 7.Qxc8 unresolved. The other White capture, 7.Qxa7, has a 114-node Black win. Following 7.Qxc8, the candidate 7...e5 fails because 8.Qxc7 has a 55-node White win. This refutes the proposed seventh move alone.
- Earlier in the same line, Black can try **5...g5**. All five promotions together have 153 verified nodes in Black's favor. White may also play 6.fxg5, which remains unresolved in the survey.

## Reproduce the audit

Run on Linux from the repository root with Bash, GNU coreutils, gzip, zstd, awk with long-record support and a C++23 compiler. Only four binaries are needed. The audit streams the support archive and uses a temporary directory. It needs no live book, search service or GPU.

```bash
set -euo pipefail
d=bench/deterministic
w=$(mktemp -d)
for src in "$d"/check.cpp "$d"/week/shortcut/bits.cpp "$d"/combine/combine.cpp bench/frontier/expand.cpp; do
    c++ -std=c++23 -O3 -I. "$src" -o "$w/$(basename "$src" .cpp)"
done
bash "$d/week/reply/audit.sh" "$w"
```

[The audit](audit.sh) regenerates all stage 2–6 denominators from the selected prefixes and compares the sorted full keys, including promotion letters. It replays every input proof with [the square-board checker](../../check.cpp) and [the bitboard checker](../shortcut/bits.cpp), composes the immediate parents with [combine](../../combine/combine.cpp), then replays every composed proof with both engines. The positive control uses the [existing 3.f3 strategy](../../../c4root/f3.json.gz). The script removes the two edges 3...Bg4 4.fxg4, rebuilds the 480,713-node proof and requires identical certificate bytes. Negative controls include a missing promotion, a winning White sibling and malformed JSON.

To inspect a proposed continuation, keep the same `w` and use a fresh output directory.

```bash
p=bench/deterministic/week/reply
gzip -dc "$p"/cohort/{A,B,C,D}/all.tsv.gz >"$w/proofs"
goal=xc2c4b7b5c4b5d7d6f2f4b8c6b5c6c8b7c6b7d8d7b7a8qd7c8a8c8
bash "$p/spine.sh" "$w" "$goal" "$w/proofs" "$w/qxc8"
cat "$w/qxc8/missing" "$w/qxc8/refuted"
```

[Spine](spine.sh) takes a full UCI history starting with `x` and ending with a White move. At each Black turn the path picks a single move. At each White turn every legal sibling must lose to Black. The report lists the third-move key, sibling count, missing count, refuted count, matched strategies and their expanded nodes. It returns success for a valid partial report. Only `VERIFIED` marks a completed, twice-replayed third-move strategy in `complete.tsv`. Missing inputs and zero signs never establish a draw.

## Archive format and reruns

Each `cohort/A` through `cohort/D` contains `all.tsv.gz` with full keys and compact JSON, `signs` with verified outcomes and node counts, and `measures.gz` with tab-separated stage, key, sign, proof number, disproof number, expansions, microseconds, state and suggested move. A sign of +1 means the side to move wins, −1 means it loses, and 0 means the survey supplied no proof. The latter includes `open`, `risk` and `unsafe`. The `totals` rows give stage, histories, cache hits, search proofs, unsigned histories, expansions and microseconds.

For a new search, [build the weekly tools](../build.sh) and use [query.sh](query.sh) with a disposable weekly book, a file of full keys and a new directory. The script adds verified proofs to that book. Set `CAP` and `PROFILE` for the stage, `SCALE=4` and `TARGET=1`. Existing book contents affect hits and timings. [targeted.sh](targeted.sh) runs longer repair attempts independently of these frozen surveys.
