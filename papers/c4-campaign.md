# What is left to prove after 1.c4?

**Campaign checkpoint, 25 December 2026.** The result of 1.c4 remains unknown here. The [Solution Explorer](https://antichess.onrender.com/#pgn=c4) also lists the move with a question mark. A partial database is not evidence of novelty. The contributions below are independently checkable additions to this repository. We have no priority claim for the positions.

## Two proof directions

A White strategy must cover every legal first reply. A Black strategy needs just one first reply, followed by coverage of every White defense. That distinction determines which results can be lifted toward the root.

| Question | What the repository establishes | Next experiment |
|---|---|---|
| White wins after 1.c4? | [Four of 20 first replies](../proving-c4/) lose for Black. | Resolve another first reply completely. |
| Black wins with 1...b5 2.cxb5 d6? | Twelve of 22 White moves lose. The [countersearch](../proving-c4/priority/) eliminates 22 of 27 Black replies to 3.a4. | Close the five gaps after 3.a4 or identify a winning Black defense. |
| What happens after 2...e6 3.Nc3 d5 4.Nxd5 Qxd5 5.Qc2? | Two queen captures led to tractable subproblems below. | Resolve all responses to one complete line before promoting a result. |

### 5...Qxa2

Follow the [full prefix](../proving-c4/) through 12.Rxb2. White wins against 12 of the 13 Black moves. The remaining candidate 12...a5 led us to 13.Qxe6 fxe6 14.e4 a4 15.Rb3 axb3. Here a White win requires 16.b6 cxb6 17.Ba6. Black has three captures. The bishop loses, and the rook and knight remain open.

After 17...Nxa6 seven of eight White moves lose. The surviving 18.Ne2 meets 18...b2. Now **17 of 18 replies lose**, including [19.Ra1](../proving-c4/nxa6/rook/). The latter strategy has 1,359,661 distinct states and lasts at most 152 plies. Two provisional tablebase leaves were replaced with explicit subproofs. The C++ replay needs no external data.

**Black can avoid losing after 15...axb3**, assuming the published giveaway table values. After 19.Rc1, every promotion forces 20.Nxc1. The [direct proof](../proving-c4/rc1/direct/) gives a draw after 20...e5 with 21.g4. Black covers all White replies with 123 distinct table positions. White needs five to hold against that specific move. The exact value before 20...e5 remains open.

A [second strategy](../proving-c4/rc1/) uses 20...Bd7 21.Ne2 Rc8. Black can avoid losing in both surviving knight lines. The first reaches 22.Ng1 Ba4 23.h4 Rf8 24.h5 Rf1, a conditional draw. In the second, 22.Ng3 Rf8, [23.Nh1 loses](../proving-c4/rc1/nh1/) and both [23.e5](../proving-c4/rc1/e5/) and [23.h4](../proving-c4/rc1/h4/) admit Black non-loss strategies. These results do not prove a Black win.

Moving back to [14...a4](../proving-c4/fifteen/), nine of 20 White choices lose without tables. Excluding 15.Rb3 conditionally leaves ten candidates for a White win. An alternative at move 15 can bypass the entire knight ending.

### 5...Qxd2

The [third Swiss checkpoint](../bench/knight/third/) verifies 7,634 paths, including a complete White strategy against 15...e4 via 16.Rc2. It accounts for every Black reply after 17.Rxc5 with 298,473 distinct positions in the composite proof from 15...e4. An earlier [king sacrifice](../bench/knight/ke4/) made a different branch tractable. White has exactly one winning move there, 26.Ke4. These results leave 11...g5 open.

## What helped the search?

1. **Check and share solved subtrees.** The [16-position diagnostic](../proving-c4/rc1/) recovered one proof cold, ten with a frozen strategy pool and thirteen after also changing pool indexing. Restricting quiet moves to favor sacrifices lost most of this gain. The sample is small and was selected from failures.
2. **Minimize before export.** A [king-ending strategy](../proving-c4/king/) exceeded the checker's 64-bit expanded count. Considering alternative legal moves inside the visited graph produced a finite strategy that passed the unchanged verifier.
3. **Keep king promotions in regression tests.** In [six pawn races](../proving-c4/rc1/promotions/), all 24 ordinary promotions have explicit Black refutations. The original paired searches missed all six king promotions. [Graph reduction](../proving-c4/rc1/promotions/kings/) produced self-contained proofs for all six. No timeout is treated as a draw.

[Watkins's proof](https://doi.org/10.3233/ICG-170017) settles the initial game by 1.e3. The [opening survey](../bench/OPEN-QUESTIONS.md) separates published information from local coverage. For human practice, [one forced script](../human/) suffices against both 1.e3 d5 and 1.e3 d6. The forced line is easier to memorize than a large move tree. Its usefulness against other replies is untested.

## Resources and reproduction

Four GB10 systems ran disjoint searches and verification. This opening campaign used native CPU workers and Rust tablebase probes. It adds no new GPU speed measurement. In the [architecture experiments](architectures.md) CPU DFPN led the tested individual openings, while CUDA completed the 295 four-piece retrograde classes in 6.93 seconds versus 23.60 for multicore Rust. These results apply to the specified workloads.

Four [logged batches](../proving-c4/rc1/waves.csv) alone covered 308 jobs, 16.90 billion expansions and 2.12 summed solver hours. The third Swiss checkpoint reports a further 9.51 worker-hours. These are partial resource counts. They exclude many explorations, preparation and verification. No campaign-wide energy total or defensible time-to-solution estimate is available.

Run the following from the repository root for offline replay of the main evidence and third checkpoint.

```sh
bash proving-c4/verify.sh
bash bench/openhunt/build.sh
bash bench/knight/white-dag.sh
bash bench/knight/replay.sh bench/knight/third
```

The optional [conditional check](../proving-c4/rc1/conditional/check.sh) and [king-promotion probes](../proving-c4/rc1/conditional/kings.sh) download external tables. Explicit strategy counts, conditional reductions and public WDL labels are separate categories. Do not sum nested proof sizes or use branch fractions to estimate completion time.

For the two Black non-loss strategies, run `bash proving-c4/rc1/direct/verify.sh` and `bash proving-c4/rc1/coverage.sh`. These require Cargo and public table files. See the [cache instructions](../proving-c4/rc1/).
