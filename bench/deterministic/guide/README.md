# Optional deterministic antichess hints

This Linux adapter asks a local [Fairy-Stockfish](https://github.com/fairy-stockfish/Fairy-Stockfish) binary for one move from each FEN. It rejects engines that do not advertise antichess, fail to confirm the 8×8 variant, or return a move absent from this project's independent antichess generator. No engine, weights or tablebases are bundled.

From the repository root, with FISH set to the executable path, run the following.

```bash
d=bench/deterministic/guide
c++ -O3 -std=c++20 -I. "$d/guide.cpp" -o /tmp/guide
/tmp/guide "$FISH" 10000 <tasks.tsv >hints.tmp && mv hints.tmp hints.tsv
bash "$d/test.sh" "$FISH"
```

Each input row is a nonempty key, tab, then a six-field antichess FEN with no castling rights. The output preserves both fields verbatim and appends a tab and the legal UCI move. Terminal positions including stalemates get a dash. On failure discard the entire temporary output and continue with the native ordering. The adapter never returns a score or a proof. A consumer should still validate each move against its own legal moves and search all required defenses. The FEN lacks a repetition history, so only independent full-history replay can establish a campaign result.

The engine runs one thread and one PV, with a 16 MiB hash, NNUE disabled and Syzygy probing disabled. Each nonterminal row gets a new-game reset, hash clear and fixed `go nodes` limit. A frozen hint file avoids regenerating work and pins the ordering if the engine changes.

## Repetition check

On one GB10 host, [Fairy-Stockfish revision 4779441](https://github.com/fairy-stockfish/Fairy-Stockfish/commit/4779441312a5ddfbee5e340ce46a6b95d23cd421) produced identical output on all 20 opening positions twice and in reverse order at 10,000 requested nodes per position. Two timed forward passes took 0.23 s and 0.24 s including process startup and excluding compilation. The full output SHA-256 with the test's x-prefixed keys was `19214f3a7dd8f2745442ce7360a1d3264665d346ae1b6d7910bbc120724afa34`. The script also checks mandatory en passant, promotion, adjacent nonroyal kings, terminal play, wrong variant and illegal output. This establishes repeatability for the tested build and positions. Changes to engine version, compiler or hardware may change the suggestions.

The [existing Maia probe](../../../proving-c4/kd8/candidates/README.md) uses an ordinary-chess human move predictor, omits promotions and leaves prior history blank. Its antichess scores are uncalibrated. If Fairy-Stockfish is unavailable, use the native deterministic ordering and keep Maia outside the proof decision.
