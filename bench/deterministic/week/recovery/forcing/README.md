# Count quiet moves in antichess

Compulsory captures reduce material. A long sequence of captures can be much cheaper to enumerate than a short line with many quiet choices. [layer.cpp](layer.cpp) spends one unit of depth each time a player may play a quiet move. At depth zero it still follows every required capture, including en passant and promotion choices. Finding a winning move allows early termination. Establishing a loss requires covering every legal move.

The [2.g4 experiment](g4/) and [2.Qb3 experiment](qb3/) show how to use the remaining positions to build a smaller set of jobs. Both moves remain open. [The endgame guide](guide/) converts promising small positions into complete strategies that can be checked without the original tables.

## Build and test on Linux

Use the [week tools](../../README.md), a C++23 compiler and the SQLite and Zstandard development packages. The test builds the executable, checks a forced recapture and the limits, rejects a malformed history, reuses 24 witnesses and verifies a two-level composition with both rule implementations.

```sh
p=bench/deterministic/week/recovery/forcing
w=$PWD/build/cluster-bin
tmp=$(mktemp -d)
bash "$p/test.sh" "$w" "$tmp/test"
bash "$p/qb3/assemble.sh" "$w" "$tmp/qb3"
bash "$p/g4/assemble.sh" "$w" "$tmp/g4"
"$w/book" "$tmp/book.db" check
"$tmp/test/layer" "$tmp/book.db" 1 50000 "$tmp/next" 12 <"$p/g4/seven"
for rows in "$tmp/next/used" "$tmp/next/raised"; do
    if test -s "$rows"; then
        "$w/check" <"$rows" >"$tmp/check"
        "$w/bits" <"$rows" |cmp - "$tmp/check"
    fi
done
wc -l "$tmp/next/fringe"
```

## Interface

`layer BOOK QUIET_MOVES LIMIT FRESH_DIR [MAX_PLY]` reads unique full histories on standard input. LIMIT caps visits per root. MAX_PLY defaults to 256 and can also interrupt a capture sequence. Each summary row gives the root, result for the mover (+1 win, −1 loss, 0 unknown), visits, proof hits, newly composed proofs, frontier count and omissions.

- `fringe` lists history, material count, legal move count, side (1 for Black) and a flag marking the first representative of that position in this batch. This last field only reduces scheduling work. Every strategy must pass at the intended history.
- `used` contains book proofs. `raised` contains candidate compositions. Replay both before adding to a shared book.
- `parents` records expanded histories. `omitted` records cutoffs and unsafe prefixes. Repetition risk, move clocks, depth limits and resource limits cannot establish a draw.
