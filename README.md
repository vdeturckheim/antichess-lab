# Antichess Lab

An open research project on **finding and checking winning strategies in antichess**. The C++ and CUDA engines search from a position. The Rust tools probe endgame tables and check results against independent data.

**[Read the book](book/)** · [Practice proven openings](human/) · [Research papers](papers/README.md) · [Experiments and raw data](bench/README.md) · [Solver reference](papers/reference.md) · [Contributing](CONTRIBUTING.md)

## What have we learned?

| Question | Result | Evidence |
|---|---|---|
| Which opening is easiest to practice? | After 1.e3, one script wins against both ...d5 and ...d6. For Black, 1.d4 e5 requires the fewest distinct decisions among seven measured strategies. | [Opening census](papers/scripts.md) · [Practice](human/) |
| Where does CUDA help? | On a GX10, CPU search finished first on six solved single-position tests. CUDA generated all 295 pawnless four-piece tables in 6.93 s versus 23.60 s on CPU, summing per-class medians. | [CPU, CUDA and hybrid search](papers/architectures.md) |
| How much does a draw clock change? | A fresh 100-ply clock turns 56,285,028 decisive five-piece positions into draws. Most of those positions can still reach a favorable first capture in time. | [Endgame distances and clock safety](papers/endgames.md) |
| Can any subset of ten promotion captures win? | Yes. With a lone Black pawn and two to six White non-pawns, every one of the 1,024 patterns occurs. Exactly six White men are necessary for 196 patterns. | [Minimum examples](bench/pawn/captures/ordered.csv) · [Proof](bench/pawn/captures/MIXED.md) |
| Is 1.c4 solved? | **Still open in this project.** White has checked strategies against four of 20 Black replies. Black covers 15 of 22 White moves after 1…Nc6 and [13 of 22 after 1…b5 2.cxb5 d6](bench/deterministic/week/final/a3/). | [1…Nc6 certificates](bench/deterministic/week/alternatives/) · [Four-worker proof search](bench/deterministic/week/) · [Proving 1.c4](proving-c4/) · [11...Kd8 study](papers/kd8.md) · [Opening research](papers/c4.md) · [Direct coverage](bench/c4root/README.md) |

These are results under stated rules and budgets. The opening work builds on
[Watkins's proof that 1.e3 wins](https://doi.org/10.3233/ICG-170017)
and [published opening analyses](bench/OPEN-QUESTIONS.md). We distinguish
reproductions, gaps in public coverage and candidate results. We make no
claim of historical priority.

## Search any opening

Use the [cluster command](bench/deterministic/week/bridge/CLUSTER.md) to distribute an opening across Linux CPU and CUDA workers. The controller caches verified strategies, resumes completed batches and attempts to assemble a root proof. After setting up a private worker list, for example, run

```sh
./proof --engine parallel --run knight black c2c4 b8c6
./proof --status knight
```

[Recover and resume unfinished CUDA searches](bench/deterministic/week/recovery/) with `--engine recover` and `--from`. The [2.Qc2 report](bench/deterministic/week/recovery/FINISH.md) shows exactly which continuations are missing.

The [compact endgame study](bench/deterministic/week/bridge/) verifies a complete 8.f3 strategy under 1.c4 Nc6 2.g4. The opening remains unresolved.

The [deterministic solver](bench/deterministic/) accepts complete legal move histories, reuses checked strategies and can ask Fairy-Stockfish for move ordering. [Measured runs](bench/deterministic/RESULTS.md) compare all 20 first moves and 219 positions under 1.c4. See also the [four-worker scheduling experiments](bench/cluster/critical/OPTIMIZATION.md).

## Replay a proof on CPU

From the repository root, use CMake 3.22 or later, a C++23 compiler, Bash and gzip.
The archived strategy starts after **1.Nc3**. Black wins with **1…d5**.
The independent checker reconstructs every legal White defense.

```sh
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTING=ON
cmake --build build --target antichess replay ranked -j
gzip -dc bench/results/pressure/Nc3.json.gz > build/Nc3.json
build/replay "$(head -1 tests/harder.fen)" build/Nc3.json
# win,119483
```

The result is relative to the player to move. The second number counts
nodes in the expanded strategy tree, including repeated subtrees. You can
also search from scratch after 1.e4, without books, tables or saved answers.

```sh
head -1 tests/openings.fen | build/antichess dfpn prove 20000000 2 > build/e4.json
build/replay "$(head -1 tests/openings.fen)" build/e4.json
```

See the [CUDA build and regression checks](papers/reference.md#build-and-reproduce),
[backend settings](papers/reference.md#search-architectures) and
[ranked batch instructions](papers/reference.md#screen-many-positions-on-cpu).

## Rules and scope

Captures are compulsory, including en passant. A player may choose among
available captures. Kings are ordinary pieces, castling is disabled and
promotion includes kings. Having no pieces or no legal move wins.

For a finite win the proof must provide a winning choice and withstand
**every** legal defense. The original opening verifier starts with the FEN
clock and no earlier history. It conservatively rejects repeated board
layouts with the same side to move and nonterminal clocks of 99 or more.
A cutoff, an unsafe history or an exhausted budget can return `unknown`.
Only separate endgame and safety analyses establish draws. The
[tablebase studies](papers/endgames.md) specify when infinite play draws
and when a quiet-move clock applies. A ply is one move by one player.

## Explore the evidence

**Play through a strategy.** Find the [unique winning rook sacrifice](bench/fourpaths/puzzle/README.md),
try the [clock puzzle](bench/endgame-study/FIVE.md), or open the
[offline stalemate study](bench/minimum/study.html) in a browser after
cloning. Its [minimum 23-node proof](bench/minimum/README.md) improves an
[earlier 25-node strategy](bench/EXTENDED-AUDIT.md). See also the
[76 drills and sacrifice heuristics](bench/minimum/PLAY.md).

**Reproduce an opening.** [Material weighting](bench/PRESSURE.md) solved
1.Nc3. [Compact CPU search](bench/hard-search/README.md) reproduced the
losses after 1.Nf3, 1.f4 and 1.h4. The [complete 1.b4 strategy](bench/hard-search/FOCUS.md)
used opening guidance and endgame hints. Compare [proof sizes](bench/hard-search/TRADEOFFS.md),
[594 child wins](bench/frontier/README.md) and
[matched batch benchmarks](bench/frontier/MATCH.md).

**Probe an endgame.** Start with [Atlas 1](data/README.md) or
[Atlas 2](data/FOUR.md). The [five-piece census](bench/five/README.md)
contains results, hashes, example lines and regeneration instructions.
The [seven-piece](bench/seven/README.md) and [eight-piece](bench/seven/EIGHT.md)
tables cover restricted material families. Studies include
[clock thresholds](bench/endgame-study/THRESHOLDS.md),
[32 promotion sets](bench/pawn/masks/), [promotion verification](bench/cross-check/PROMOTIONS.md#eight-man-extension),
[183 certified draws and stalemate](bench/fortress/README.md),
[a seven-rook cycle](bench/seven/rare/) and [bishop endings](bench/seven/bishops/README.md).

**Follow the campaign.** [Interim log](bench/INTERIM.md) ·
[First report](bench/FINAL.md) · [Follow-up](bench/ROUND2.md) ·
[Six openings, the last queen and tempo records](bench/ROUND3.md) ·
[Candidate discoveries](bench/CANDIDATES.md) · [Prior work](papers/reference.md#prior-work)
