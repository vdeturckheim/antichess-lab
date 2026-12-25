# Independent outcome checks for five-piece antichess

The [five-piece census](../five/) records a maximum-distance example
for each material class and turn. This audit asks whether a separate
engine, using independently generated public tables, agrees on the
winner. It also replays the example lines, including every legal move
at each decision point.

The [separate promotion audit](PROMOTIONS.md) uses the same cache to check
winning promotion sets from positions with a Black pawn.

## Results

All **1,750** [starting positions](../five/results/results.csv) and all
[recorded lines](../five/results/lines.tsv) agreed with the independent
unclocked outcome check. The [report](results.csv) records each starting
position by material and turn.

| Syzygy result for the player on move | Roots | Visits along lines |
|---|---:|---:|
| Win | 879 | 38,368 |
| CursedWin | 15 | 547 |
| Draw | 0 | 0 |
| BlessedLoss | 15 | 562 |
| Loss | 841 | 37,459 |

The check covered 76,936 visits including roots and terminal boards,
and 1,033,787 legal moves from the visited positions. These counts
include repeated visits across different lines. The roots alone had
26,674 legal moves. All examples were selected for decisive outcomes.

## What the check establishes


[probe.rs](probe.rs) uses Shakmaty's antichess implementation and the
[public pawnless Syzygy files](https://tablebase.lichess.ovh/tables/antichess/2-3-4-5-pawnless/).
The verifier is a standalone Rust crate. It has no dependency on the
project's solver, move generator or table index.

* Independently generate the 875 unordered material classes by choosing
  multisets of non-pawn piece types for White and Black in the 4+1 and
  3+2 splits. Require each class exactly once per turn. Check material,
  turn, clock, witness FEN and declared result against the trace.
* At every visited board read the outcome for the player to move. Compare
  its unclocked sign with the winner implied by the line. The side to
  move wins a terminal position, so even distances are wins and odd
  distances losses. Check that no board and turn recur along the line.
* At every nonterminal position, independently generate **all** legal
  moves. Probe the position after each move and negate the child's sign.
  The maximum must equal the current sign. Require the supplied move to
  be legal and preserve the winner. Check the number of plies, the longest
  run without a capture and termination at the final position.

These tests do not verify the exact distances independently. The WDL
files cannot distinguish two moves that win in different numbers of
plies. A legal outcome-preserving line of length *d* does not prove that
*d* is optimal or maximal. The comparison samples selected positions
and their immediate alternatives. The [exhaustive rank checks](../five/#index-and-verification)
are a separate layer of evidence.

### Rules and clock

In antichess, captures are compulsory, kings can be taken and having no
pieces or no legal move wins. The files use the `.stbw` suffix. The
[generator author explained in 2016](https://talkchess.com/viewtopic.php?t=61832)
why suicide and giveaway tables coincide without pawns, and
[Shakmaty accepts this extension for pawnless antichess](https://github.com/niklasf/shakmaty/blob/4588149aaa94396330eb196151c97551b0a7599b/shakmaty-syzygy/src/types.rs#L72-L96).
No castling or en passant rights are present.

The [probe](https://github.com/niklasf/shakmaty/blob/4588149aaa94396330eb196151c97551b0a7599b/shakmaty-syzygy/src/tablebase.rs#L243-L255)
asks about each position with a **fresh** move clock. We keep the
[five-valued root labels](https://github.com/niklasf/shakmaty/blob/4588149aaa94396330eb196151c97551b0a7599b/shakmaty-syzygy/src/types.rs#L219-L230)
and compare their unclocked signs. `CursedWin` counts as a win and
`BlessedLoss` as a loss. Both admit a draw under the tablebase's
50-move convention. The trace checks do not simulate the running clock
or adjudicate earlier repetitions outside the FEN.

For example, the NBBKvK example `6BN/8/8/8/8/8/7B/k2K4 w - - 0 1`
has an unclocked win in 160 plies. Syzygy reports `CursedWin`, consistent
with the unclocked result. The recorded line has a run of 119 quiet
plies. That run alone would not establish that every winning strategy
faces a clock problem.

## Reproduction

From the repository root, use Bash, curl 7.84 or newer, md5sum,
sha256sum and Rust 1.95 or newer. A full replay may keep more than
1,260 files open. Set the descriptor limit to at least 1,536.

```sh
bash bench/cross-check/fetch.sh
bash bench/cross-check/verify.sh
```

[fetch.sh](fetch.sh) reads the [public checksum list](https://tablebase.lichess.ovh/tables/antichess/2-3-4-5-pawnless/2-3-4-5-pawnless.stbw.md5)
and checks its SHA-256 against the observed snapshot. It caches
1,260 compressed outcome files totaling 722,809,984 bytes under
`build/cross-check/tables/`. It uses serial file downloads at up to
two requests per second. Reruns retain files matching the published
checksums. This uses no live per-position service. The repository
redistributes no third-party tables.

[verify.sh](verify.sh) checks the files, runs the Rust tests, builds
the pinned crate, then writes `build/cross-check/results.csv`. Pass
`--roots` for a shorter run that checks the initial positions and
their immediate alternatives without reading the lines. To run the
small tests alone, without the table files, use

```sh
CARGO_TARGET_DIR=build/cross-check/target cargo test --release --locked \
  --manifest-path bench/cross-check/Cargo.toml
```
