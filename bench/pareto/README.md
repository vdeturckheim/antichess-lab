# How much of the opening can four cards cover?

The [book](../../book/) and [paper](../../papers/how-to-statistically-win-at-antichess.md) use the [Lichess open database](https://database.lichess.org/#variants), released under CC0. The public artifacts contain aggregate counts only. The native analysis ran on a GB10 CPU.

## Design

Pick four of the 20 positions by descending frequency in September and October 2026. For Black these are White's starts. For White they are Black's replies after 1.e3. At each position choose the most frequently recorded answer among movers with pregame rating at least 2000, breaking ties lexicographically. The [November holdout](coverage.csv) asks whether those four positions cover at least 80% of the relevant games. It answers yes for White after 1.e3, no for Black overall. These frequencies are game-weighted. A frequent player can contribute many games.

The [flow table](flow.csv) reports sequential exclusions. We use all events in the rated antichess archive, including tournaments, and all time controls. Rows require no BOT title on either side, a standard start, two recorded plies, a known result and both ratings. The parser targets this export format, including its brace comments. It is not a general PGN parser.

- [coverage.csv](coverage.csv) gives training frequency, study move, frequency of that move by players rated 2000 and up, and cumulative test coverage. Divide cumulative_test by test_total. Coverage includes games ending before a second White move.
- [rates.csv](rates.csv) reports outright wins from the studying side's perspective. Draws count in games. A rate with zero games is undefined even though the numeric export stores zero. Played 1 means the selected answer, 0 another answer. White move comparisons require a recorded second White move. Close means a rating gap of at most 50 points inclusive. Rating bands use the mover's rating within the close sample. Normal restricts close games to the Normal termination tag.
- Fixed rows compare 1.e3 to all other starts, the three Black drills to alternatives against the same opening set, or the four study moves to other answers within the four selected positions. The two coverage indicators group games by entry into the relevant exercise. White-Qg4 compares second moves after 1.e3 d5 or 1.e3 d6.
- [paired.csv](paired.csv) limits each comparison to accounts appearing on both sides of that comparison in close games. Each contributes one mean for each group. This reduces domination by prolific accounts. The opponent, time control and position can still differ. We did not randomly assign training or track readers.
- [lines.csv](lines.csv) is a follow-up drill selection restricted to 1.e3 b5. It tabulates prefixes through ten plies occurring at least 200 times in training, with counts in close November games. The single-token e3 row also conditions on ...b5. [progress.csv](progress.csv) counts exact SAN-prefix matches to the shared d-pawn script after the opening pair. A resignation or alternative win can interrupt a match.

An independent pass over November agreed on 420,442 eligible games, including 99,494 within 50 rating points, and on the d-pawn opportunities and three Black drills. The primary comparisons are descriptive. Repeated players, opponent selection, clock settings and experience preclude causal interpretation.

## Reproduce on Linux

Use Bash, curl, zstd, sha256sum and a C++23 compiler. Run from the repository root. The compressed files take about 271 MB. Keep them outside version control.

```bash
set -euo pipefail
src=$PWD/bench/pareto
work=$(mktemp -d)
cd "$work"
while read -r hash name; do
  curl -fSL --retry 3 "https://database.lichess.org/antichess/$name" -o "$name"
done <"$src/SHA256SUMS"
bash "$src/run.sh"
for file in flow coverage rates paired lines progress breadth branches; do
  diff -u "$src/$file.csv" "$file.csv"
done
```

The [manifest](SHA256SUMS) pins the three archives using [Lichess checksums](https://database.lichess.org/antichess/sha256sums.txt). The runner verifies the files before streaming them in chronological order.

## How long does opening recognition last?

[depth.cpp](depth.cpp) reuses the original reader and emits the original six reports alongside two new ones. In [breadth.csv](breadth.csv), rank exact SAN sequences independently at each length by descending September–October game count, then by ascending text. Each November column counts close games that reached that length and matched the top k. The unseen column counts games whose sequence never appeared in training. A transposition by a different move order is a different sequence.

[branches.csv](branches.csv) breaks down the next move at training prefixes with at least 300 opportunities. A blank prefix means the starting position. The count is conditional on the next move being recorded. Black wins equal nov_close minus wins_white minus draws. These are exploratory follow-ups on the same held-out month. No new intervention was tested.
