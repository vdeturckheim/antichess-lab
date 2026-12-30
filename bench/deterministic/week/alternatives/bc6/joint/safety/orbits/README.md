# Does increasing the symmetry threshold help?

**Keep four men as the default on this evidence.** The larger Black
safety policy after [21.Nxh3](../) was byte-identical at all three
thresholds. Two small tests selected for symmetry did shrink slightly.

These are **safety** results. A successful replay shows that the
designated side can avoid losing from each listed history. Cyclic play
is permitted. No forced win or draw follows from a one-sided policy.

## Counts from independent replay

| Starts | Owner | Four men | Recoded at five | Recoded at six | New proposal at six |
|---|---|---:|---:|---:|---:|
| [21.Nxh3](../key) | Black | 9,545,302 | 9,545,302 | 9,545,302 | Unmeasured |
| [Two five-man starts](pair/roots) | White | 28,789 | 28,401 | 28,401 | 28,378 |
| [Two six-man starts](six/roots) | Black | 30,672 | 30,534 | 30,503 | 30,442 |

Each count is the union of states visited on one policy, including
terminals. The two smaller cases deliberately start on symmetry-related
boards. Their reductions of 1.35% and 0.55% after recoding at six
cannot establish an average savings for other material. A fresh
proposal may choose different moves. Its size includes both effects.

The [five-man pair](pair/roots) starts with Black to play and consists
of a White bishop and two knights against two Black knights. The
positions are related by a half-turn. Both have White safety policies.
The [six-man pair](six/roots) adds a Black king and has White to play.
These boards are related by diagonal reflection. Both have Black safety
policies. The legal histories were selected from exploratory walks
after the b-pawn reached b2 on the [bishop route](../README.md).
They serve as controls for merging histories. Results are confined to
the supplied histories.

The [full counts](counts.tsv) include owner choices, replies and
terminals. The [large control](sizes.tsv) requires 6,289,211 choices
and 2,909,204 bytes after single-threaded zstd 1.5.5 at level 3 for
every threshold. [Timing and maximum RSS](times.tsv) are single,
ordered runs on shared Linux AArch64 hardware with GCC 13.3 and
background work. They are unsuitable for a speedup claim. The two
recodings are additional work when starting with an existing policy.

## Why the transformations are legal

With pawns, only the identity and file reflection preserve forward
motion, captures and promotion ranks. Without pawns, all eight
symmetries of the square are available. Boards with an en passant
marker always keep their literal orientation. These rules require
antichess without castling. Kings are ordinary capturable pieces.

Each engine checks the entire history independently before enqueuing
a board. A policy byte always indexes UCI moves of the actual first
representative. Each legal response is generated. A transformed future
visit can follow the strategy on the representative by applying the
inverse transformation. A repetition or a quiet-clock draw along that
route is compatible with the safety claim.

The [recoder](recode.cpp) first records the old choices. For boards
collapsed by the original four-man rules it saves the transformed
from/to squares and the promotion type. The second pass starts a new
queue and locates the corresponding move in each actual board's
sorted legal list. A missing choice fails. The two independent
checkers must still accept the resulting bytes.

Under the six-man rule the two-bit tag including turn and six
ten-bit piece/square codes occupy at most 62 bits. Literal entries
have a nonzero occupancy field. The proposal table compares full
keys, and seeded move indices are kept under their literal board,
since a reflection can change the index. Increasing symmetry can add
comparison and queue overhead even if the state count falls.

## Replay without tables

Run on Linux with C++23, zstd and GNU time from this directory.
Use new output directory names.

```bash
bash ../bundle/build.sh bundle
bash build.sh bundle orbits
bash test.sh bundle orbits tests
bash compare.sh bundle orbits control
cmp control/sizes.tsv sizes.tsv
```

The test checks both original streams and all recoded and fresh
policies. It also exercises the shared prefix, cycle and malformed
input cases. The control separately replays the large policy, then
re-encodes and replays it at both thresholds.

To extract a subset, supply a second full history file. The old stream
must use the four-man rule. `POLICY_TARGETS` requires the selected
starting boards to occur in its traversal, up to the old four-man
symmetries. This is a candidate export. Both target replays are needed
even for the same board reached in a different order.

```bash
head -1 six/roots >target
POLICY_TARGETS=target orbits/recode six/roots 6 black <six/four.bin >selected
orbits/6/mail target black <selected >selected.mail
orbits/6/bits target black <selected >selected.bits
cmp selected.mail selected.bits
```

Use threshold 4 for identical rules and the original bundle checkers.
Omit `black` from all three calls for a White policy. Set
`POLICY_STATES` high enough for each pass. The recoder retains
both visited tables, about 45.4 bytes per allowed state plus queues.
An interrupted stream cannot be used as a certificate.

## Optional fresh proposals

The [search inputs](six/hints.zst) contain only untrusted candidate
moves. The five-man case uses empty seed files. No third-party tables
are distributed. The 17 files in [the hash list](tables.sha256) were
sufficient for byte-for-byte regeneration with the stock pilot library.
The table directory should be local and contain the listed pawnless
antichess WDL files.

```bash
bash ../../../../../recovery/strike/ten-g3/pilot/build-policy.sh policy-bin
bash ../bundle/propose.sh policy-bin search
bash propose.sh policy-bin search search-orbits
export WDL=/path/to/local/wdl
bash regenerate.sh search search-orbits generated
```

The same threshold must be used for proposal and verification. Switch
thresholds only by recoding and checking the new stream.
