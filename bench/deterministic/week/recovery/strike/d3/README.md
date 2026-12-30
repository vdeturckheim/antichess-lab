# Testing the 17.d3 interposition

The line [through 6.Na3 and 8.c5](../../knight6/) reaches **16...Kxe7 17.d3**.
Mandatory captures force **17...Rxd3 18.exd3**. Black now has 24 legal moves.
The [prior search](../) supplies nine checked White wins there. No winning Black
choice has been established here. **17.d3 remains open.**

## What the witnesses prove

[white.zst](white.zst) adds 49 White strategies with 1,610,593 replayed tree
nodes. Each strategy starts after one more Black move in the indicated line.
The counts below belong to different positions. They cannot be added to
obtain an opening percentage.

| Position after 18.exd3 | White wins / legal Black moves | Black moves still to check |
|---|---:|---|
| No further moves | 9 / 24 inherited | 15 in [open.keys](open.keys) |
| 18...Ba6 19.f4 Bxd3 20.Bxd3 | 20 / 24 | e5, Rc8, Rh3, Rh7 |
| 18...Re8 19.g4 | 14 / 16 | Bd7, Rh8 |
| 18...Rh3 19.Nxh3 | 5 / 13 | c6, Ba6, Bd7, Kd6, Kd7, Kd8, Ke8, Kf7 |
| 18...Rh3 19.Nxh3 c6 20.Be2 | 10 / 12 | Kd8, Ke8 |

For example, two of the larger strategies after 20.Be2 beat **20...Bb7**
(932,607 nodes) and **20...Kf8** (591,542). They leave both ...Kd8 and
...Ke8 to investigate before 20.Be2 can be certified. A remaining gap could
be a White win, a Black win or a draw. No timeout or search exclusion
receives a game-theoretic label.

Build the [week CPU tools](../../../) and run on Linux from the repository
root. Use fresh output directories. Verification needs no external tables.

```sh
p=bench/deterministic/week/recovery/strike/d3
w=$PWD/build/cluster-bin
bash "$p/replay.sh" "$w" build/d3-check
```

The script checks the forced captures, expands each position to recover its
denominator, extracts the nine starting witnesses from the adjacent archives,
and replays all 58 strategies on their full histories with both `check` and
`bits`. It requires the archived wins and the sorted unanswered histories to
partition the actual moves exactly.

## A CPU search experiment

The [shared DFPN baseline](../../../alternatives/d5/) reuses incomplete
positions immediately after an irreversible move. The experimental binary
also reuses a matching board when both paths have the same number of
reversible plies since a pawn move, capture or search start. The default
limit is 16 such plies. A reversible edge increases this counter. Captures
and pawn moves cannot return to a prior board. The owner flag and counter
share the existing generation field. Set `QUIET=0` to restrict incomplete
reuse to the baseline condition.

An identical counter does **not** mean an identical set of ancestors. A
line permissible through one path may repeat a board through the other.
This method is a search heuristic. Full-prefix replay, including repetition
and draw checks, remains mandatory. Discarded alternatives and internal
proof numbers cannot establish a draw or a win for the other player.

```sh
bash "$p/build.sh" "$w" build/d3-tools
bash "$p/compare.sh" "$w" build/d3-tools build/d3-small kd6
bash "$p/compare.sh" "$w" build/d3-tools build/d3-panel
```

[cases.tsv](cases.tsv) lists label, experiment, full history, target color,
slot cap, profile and scale. The extraction height is 10. The six
`quiet` pairs use identical limits. In [trials.tsv](trials.tsv), `base/split`
is the original algorithm and `split` adds reversible sharing. On **18...Re8
19.g4 Kd6** the baseline left one gap after 50,553,197 expansions. With
sharing, 26,623,469 expansions yielded a complete 53,563-node White strategy.
Neither variant finished any of the other five roots. Some frontiers grew.
This is one useful rescue on a selected panel, with no general speedup claim.

The timer in each solver log covers search and extraction. The two independent
replays run afterwards. Times are single observations on a shared GB10 CPU,
with up to four separate jobs running concurrently. `kept` counts extracted
subtrees and `gaps` counts deferred paths in that attempt. The final column
is the size of a dual-checked strategy for the exact requested history.
A zero in that column means unresolved.

## Optional endgame filter

The three `wdl` pairs are difficult descendants chosen from the 20...Bb7
line. At 34.9 million slots apiece the plain `split` reached its limit on all
three. With the existing [table filter](../../../bridge/wdl_filter.hpp),
`wsplit` produced complete strategies of 22,680, 10,387 and 10,660 nodes.
The tables guide pruning only. These are separate diagnostic reruns and
the witnesses inside the large archived tree can differ.

The [table checksums](tables.sha256) identify the 750 WDL files used in
this run. They include local copies of [Lichess antichess
tables](https://tablebase.lichess.ovh/tables/antichess/). The repository
does not distribute them. For exact reruns use a directory containing just
those files. Other subsets can change which lines the search visits.

```sh
cargo build --locked --release --manifest-path bench/cluster/leaf/Cargo.toml \
    --target-dir "$PWD/build/d3-rust"
GUIDE_LIB="$PWD/build/d3-rust/release/libleaf_guide.a" \
    bash "$p/build.sh" "$w" build/d3-guided
export WDL=/absolute/path/to/local/wdl
hashes=$PWD/$p/tables.sha256
(cd "$WDL" && sha256sum --quiet --strict -c "$hashes")
bash "$p/compare.sh" "$w" build/d3-guided build/d3-wdl b1
```

Replace `b1` with `b2` or `b3` to test the other pairs, or omit the final
argument to run all nine with the optional filter available.
