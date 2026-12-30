# Shared replay for several antichess safety policies

This experimental variant certifies **avoidance of defeat on the exact
listed histories**. It cannot show a forced win, and missing roots have
no verdict. Even an empty successful move stream for terminal positions
would require a nonempty root manifest.

A useful example is the [19.Kb4 Kd7 branch](../../retreat/kb4/).
After 20.Ba6 bxa6, Black can try the following plan against 21.Ka4.

```text
21...a5 22.Kxa5 Ng4 23.hxg4 f5 24.gxf5 g5 25.fxg6
```

The knight moves 21.Na3 and 21.Nd2 admit similar sacrifice orders.
The resulting eight-man boards differ by the White knight square.
They can converge deeper in the search. This similarity motivates the
experiment and gives no right to replace one root by another.

## How to replay

From this directory, use new directory names and a C++23 Linux toolchain.

```bash
bash build.sh bundle-bin
bash test.sh bundle-bin tests
# Supply the full ordered roots file and raw policy bytes.
export POLICY_STATES=10000000
bundle-bin/mail roots black <policy >mail.stats
bundle-bin/bits roots black <policy >bits.stats
cmp mail.stats bits.stats
```

Omit the final `black` on both calls for a White policy. The
[wide verifier](../wide/) material and state caps apply. Both engines
use a fresh prefix validator on each line and insert the resulting
position into a common queue before processing the first move. Each
engine has its own queue, legal move generator, position identity and
terminal checks. Merging begins only after replay of the entire prefix.
One incoming history close to a draw cannot make another prefix legal.

* Each line of `roots` is one full x-prefixed UCI history. Empty manifests,
  blanks, duplicate lines and trailing fields are rejected.
* Order matters. The first occurrence of each board determines its
  orientation, depth in the queue and policy byte. Each owner choice is
  a zero-based index in lexicographic UCI order. Opposing legal moves
  are generated exhaustively. Both runs must exit successfully and
  produce matching statistics.
* The result applies to the supplied roots. Check the exact manifest
  against the intended histories before using it. The stream alone
  does not encode its manifest.
* The test uses two overlapping legal prefixes in both orders. Separate
  replays would visit seven and three states respectively. The shared
  replay visits seven. Other fixtures include a legal cycle and a
  repeated second prefix ending on the first board. The latter must
  fail even if no new move bytes would be required.

## Optional proposal

Use a local library directory prepared by the [pilot policy tools](../../../../../recovery/strike/ten-g3/pilot/)
with a `target/release/libleaf_guide.a` subpath. Supply local table
directories as a colon-separated `WDL` list. Neither verifier links
the guide.

```bash
bash propose.sh "$POLICY_BIN" bundle-search
bash test.sh bundle-bin proposal-tests bundle-search/propose
# Files seeds/1, seeds/2, ... correspond to lines in roots, in order.
# Each may be empty or contain full pilot histories from its own root.
WDL_PIECES=6 bundle-search/propose roots seeds 10000000 8 /dev/null black >policy
```

The indexed queue retains 16-byte exact entries. Seed moves are sparse,
so a separate dictionary holds the choice for each seeded board.
As in the single-root pilot the last seed move proposed for a board
takes precedence. A byte prefix may replace `/dev/null` for resumption
with identical roots. A missing hint, budget limit, incomplete stream
or failed replay proves nothing. Keep output from a failed run for
resumption only.
