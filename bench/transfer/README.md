# Does a search change transfer to other openings?

This CPU benchmark compares two DFPN sibling costs. Divisor 1 adds all costs. Divisor 3 keeps the largest cost and adds one third of the rest, rounded up. The [solver](../hard-search/discount.cpp) adjusts search thresholds consistently. The question is whether discounting overlapping work finds more independently replayed Black strategies at the same arc limit.

Each seed selects one legal White second move for every Black first reply in seven openings. The paths are three plies long. Each opening contributes 20 positions. White's second move may be forced. Seeds can overlap. These samples estimate behavior on shallow descendants, with no claim about solving entire openings.

## Reproduction

Run from the repository root on Linux with Bash, GNU date and C++23.

```sh
bash bench/transfer/run.sh > /tmp/pairs.csv
awk -f bench/transfer/pairs.awk /tmp/pairs.csv
SEED=20261226 bash bench/transfer/run.sh > /tmp/repeat.csv
awk -f bench/transfer/pairs.awk /tmp/repeat.csv
```

The runs used one low-priority process on a shared GB10. Every position gets a fresh solver process with 350,000 arc slots, a local closed-position cache, move order 27, depth parameter 24, scale 6 and slack 2. No imported proof pool or endgame tables are used. The first divisor alternates between positions. Use CAP to change the arc budget. The generator uses the repository's [move enumeration](../../tests/replies.cpp) and a seeded Mersenne Twister. Paths are concatenated UCI moves.

The ms column includes process startup, search, certificate export and independent replay on success. Failed searches consume time too. The paired summary compares elapsed time only where both produced proofs. Timing is noisy on a shared host. The main measure is the number of verified wins at fixed work limits. A missing strategy is unknown. A rejected stream aborts the benchmark. The temporary proof files are discarded after replay and can be regenerated from each seed. These are method measurements, not an opening proof archive.

[Run one](results.csv) · [Pairs](summary.csv) · [Repeat](repeat.csv) · [Repeat pairs](repeat-summary.csv) · [Method decisions](../../papers/methods-log.md)
