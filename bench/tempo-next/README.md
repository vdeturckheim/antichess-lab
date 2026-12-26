# A bishop move separates two 94-ply records

Keep White's knight on g7 and king on h1, and Black's knight on h3
and king on b1. Give White a bishop on either b5 or a6. **Without a
draw clock, whoever starts wins** on both boards. With a fresh 100-ply
clock, only a6 retains that property.

| Placement | White starts, unclocked | White starts, fresh | Black starts, either rule |
|---|---:|---:|---:|
| `8/6N1/8/1B6/8/7n/8/1k5K` | Win in 146 | Draw | Win in 94 |
| `8/6N1/B7/8/8/7n/8/1k5K` | Win in 96 | Win in 96 | Win in 94 |

Each comparison starts a separate game. Kings are ordinary men,
captures are mandatory, and a player wins by having no men or no moves.
Assume no prior occurrences of a position. A capture on the last
available ply resets the clock in time.

## Win in 96 with only 12 plies until the deadline

Try **`8/6N1/B7/8/8/7n/8/1k5K w - - 88 1`**.
White must force a capture by ply 12. Each later capture restarts a
full 100-ply allowance. The optimum still takes 96 plies. With only
11 plies left the result is a draw.

| Initial halfmove count | White with Ba6 against every defense |
|---|---|
| 0–70 | Every choice among locally fastest moves wins |
| 71–78 | Some ways of breaking those ties win |
| 79–88 | A win requires departing from locally fastest play |
| 89–99 | Draw |

A locally fastest strategy minimizes unclocked distance to termination
(DTM) at every winning turn. A defender can choose a move that loses
more quickly than necessary. White can then use the time gained to
take a slower route to victory without increasing the worst-case DTM.
The [extra clock-88 proof](late.dag.gz) checks every defense through
the first capture and then uses shared subproofs.

With Bb5, even a fresh clock cannot save the White win. If only the
first capture mattered, ten plies of initial allowance would suffice.
Later resets therefore matter. Black, in contrast, can force a win
from either starting board with just eight plies to the first deadline.

The [400 observations](trace.csv) come from an instrumented rerun of
[the CUDA clock solver](../endgame-study/five-clock.cu), with all
layers checked by an independent CPU recurrence. Zero in the clocked
DTM column denotes a draw. The first-conversion flag tests disabling
the clock after the first capture. Policy bits 1 and 2 mean some and
all locally fastest policies succeed, respectively.

## How unusual is this?

The scope is [all 875 pawnless five-man classes](../five/README.md).
White has more men than Black by convention. A placement includes
piece colors, types and squares but no turn. We pair the White-start
and Black-start positions on **357,399,000,000 placements**, or
714,798,000,000 positions. Counts include reflected boards and
unreachable placements. This is a census, without weighting by
frequency in games.

Write W, D or L from the **mover's** perspective, White's turn first.
LL is reciprocal zugzwang, where either player loses by having the move.
WW means either player wins by having the move. For instance WL means
White wins on both starts. Depth for LL and WW is the shorter DTM of
the two starts, with winners minimizing and defenders maximizing.
This extends [the homogeneous study](../endgame-study/tempo/README.md).

| Pair | Unclocked placements | Fresh placements | Maximum paired depth | Placements at maximum, unclocked → fresh |
|---|---:|---:|---:|---:|
| LL | 52,805,153,032 | 52,799,053,344 | 53 | 24 → 24 |
| WW | 113,163,574,908 | 113,139,362,492 | 94 | 16 → 8 |

The clock removes 6,099,688 LL pairs and 24,212,416 WW pairs.
The three LL record orbits are NBRvNK (53 and 67 plies), NNNvNN (57
and 53) and NNQvNN (53 and 61). The two WW record orbits are the
bishop placements above. All five orbits have eight boards under
rotation and reflection. See the [representatives](records.csv),
[all nine outcome totals](summary.csv), [class counts](counts.csv),
[fresh-minus-unclocked changes](changes.csv) and
[unclocked depth distributions](spectrum.csv).

**Why the fresh maxima cannot increase.** Adding a draw cutoff cannot
create new wins. Every unclocked LL or WW pair has a shorter distance at most
94, so its shorter game fits from reset even without a capture. Its
optimal distance therefore stays fixed. The other start can retain
its distance, become slower or be drawn. A surviving pair keeps its
original minimum. The record strategies and the clock calculation
settle which record placements survive.

## Verification

* [The scanner](scan.cu) checks every signed table's SHA-256. An OpenMP
  pass enumerates valid square tuples. CUDA independently reduces
  packed pairs, skipping absent-piece slots and recovering DD by
  subtraction from the material's combinatorial size. Counts, depth
  histograms and least indices must agree. Anchors on a diagonal have
  weight four and all others eight. We divide out any duplicate
  labels for a repeated anchor. The marginal totals must match the
  original two side-to-move rows for every class.
* A clock effect needs at least one unclocked DTM of 100 or more.
  [Candidate extraction](critical.cpp) therefore considers 76 classes.
  [Shakmaty](oracle.rs) made 27,495,856 probes of public
  [antichess Syzygy tables](https://tablebase.lichess.ovh/tables/antichess/)
  across both turns of the candidate indices. Every theoretical sign
  agreed. Cursed wins and blessed losses become draws from reset.
  The resulting marginals match the earlier [independently computed
  clock census](../endgame-study/results/five-fresh.csv) on all 875
  classes. Only 22 classes change.
* The ten [record certificates](proofs/) encode a sorted legal-move
  index for each first-seen winning decision. A separate [bitboard
  verifier](verify.cpp) restores all defensive branches and rejects
  cycles. Across the ten DAGs, 1,768,718 nonterminal nodes contain
  1,108,409 decisions. The 146-ply proof is explicitly unclocked.
  [Proof statistics and example lines](proofs.csv) are separate from
  [public-table replay](lines.csv), which also checks all 8,976 legal
  alternatives along the 774 illustrated plies. Each oracle query
  assumes a reset. The actual clock claims use the layered calculation.
* A strategy certificate proves the winner and an upper bound on
  winning time. Exact optimality and global maxima rely on the
  independently checked signed ranks and the clock solver. These
  results carry no historical priority claim.

## Reproduce

Run from the repository root. For all eleven strategy replays and
the accounting checks, only C++20, Bash and gzip are needed.

```sh
src=bench/tempo-next
bash "$src/verify.sh"
bash "$src/late.sh"
```

To regenerate the rank archive, use the following driver. It skips
existing inputs and checks newly generated tables against the
published manifest. The scanner verifies every input, including
reused tables. Budget roughly 30 GiB for compressed ranks and
additional temporary space. The [cross-check instructions](../cross-check/README.md)
describe the public cache. No third-party tables are bundled.

```sh
bash "$src/archive.sh" build/tempo-archive
bash bench/cross-check/fetch.sh
bash "$src/run.sh" build/tempo-archive build/cross-check/tables
bash "$src/late.sh" build/tempo-archive
```

The full run uses CUDA, OpenMP, C++20, OpenSSL 3, zstd and libzstd,
the locked Rust dependencies, GNU utilities and a little-endian host.
Defaults target one GB10 with native ARM compilation and SM 121.
Allow at least 80 GiB shared memory for the clock calculation.
Use `NVCC` and `ARCH` to change CUDA compiler and target.

The campaign reused 609 signed tables and regenerated 266 across
two GPUs. For those missing ranks the initial generation skipped a
repeated CPU pass and required identity with the published hashes.
The supplied archive driver retains the original CPU verification.
A full rerun from the assembled archives on one GB10 took about
129 seconds ([clock pass timing](trace-runtime.txt)), including compilation, probes and record replay. This is
an end-to-end reproducibility measurement, with no speedup inference.
