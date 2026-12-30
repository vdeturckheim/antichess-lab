# The rook transfer that rules out 15...Nf6

**White wins with 16.e4 under both capture histories.** This closes one Black reply in the [11.Na3 line](../). It leaves 15 other Black moves at 15.Kf2 to investigate. Neither 11.Na3 nor 3.a4 nor 1.c4 has a verdict here.

```text
1.c4 b5 2.cxb5 d6 3.a4 Bh3 4.Nxh3 Nc6 5.bxc6 g5
6.Nxg5 Qb8 7.Nxf7 Qxb2 8.Bxb2 Kxf7 9.Bxh8 e5
10.Bxe5 dxe5 11.Na3 Bxa3 12.Rxa3 e4 13.f3 exf3
14.gxf3 a6 15.Kf2 Nf6
```

The other [history](../tips.txt) goes through **13.f4 exf3 en passant**. Both reach the left position. The diagram on the right shows a key choice later in the winning strategy.

```text
After 15...Nf6            After 19.Qxa4
8 r . . . . . . .         8 . . . . . . . .
7 . . p . . k . p         7 . . p . . k . p
6 p . P . . n . .         6 . . P . . . . .
5 . . . . . . . .         5 . . . . . . . .
4 P . . . . . . .         4 Q . . . P . . .
3 R . . . . P . .         3 R . . . . . . .
2 . . . P P K . P         2 . . . P . K . P
1 . . . Q . B . R         1 . . . . . . . R
  a b c d e f g h           a b c d e f g h
White to move             Black to move
```

## Joining the proof

After **16.e4 Nxe4 17.Bxa6**, White beats both knight captures, on d2 and f2. **17...Rxa6 18.fxe4** gives Black two rook captures. **18...Rxc6** loses quickly. **18...Rxa4 19.Qxa4** requires ten answers.

* The [previous proof](../) covers **19...Ke7**. The move-ordering experiment below supplies **19...Ke8**. Direct searches cover **...Ke6, ...Kf6, ...Kf8, ...Kg8, ...h5 and ...h6**.
* **19...Kg6 20.Rd3** and **19...Kg7 20.Rg3** each allow nine replies. In the first line **20...Kg7 21.Rg3** reaches the same placement and turn as the second, with four quiet plies instead of two. The final replay checks that the common strategy is safe along both paths.
* After **19...Kg7 20.Rg3 Kg8 21.Rxg8**, capturing the king is compulsory. Black can play **...h5** or **...h6**. White wins both.

The [21 component graphs](components/) contain 22,544,155 states counted with multiplicity. The joiner reuses continuations and can discard competing choices. The [combined graph](top.zst) contains **3,809,186 states**, **2,442,263 White decisions** and a longest continuation of **206 plies**. The much larger third field in [both replay records](both) counts visits if the graph were unfolded into a tree. No tablebase or search score is accepted as a proof leaf. The two rules implementations check legality, all opposing choices, terminal results, repetition and clock limits.

## When to use a proposed move

We took seven hard replies to 19.Qxa4. A first search stopped at five or six remaining pieces and supplied [candidate move sequences](results/). We then reran four-piece search three ways, with the same 46.8 million slot cap, profile 13, scale 4 and completion budget of 135 million. All times are seconds through both verifiers. A dash means the search returned no verified win. It says nothing about the result of the position.

| Reply | Direct | Force suggested White moves | Try them first |
|---|---:|---:|---:|
| Kg7 | — | — | — |
| h6 | 69.80 | — | 57.24 |
| Kg8 | 43.35 | — | 46.03 |
| h5 | 34.33 | — | 38.09 |
| Kf8 | 63.93 | — | 60.34 |
| Ke8 | — | — | 50.61 |
| Kg6 | — | — | — |
| Verified wins | 4/7 | 0/7 | 5/7 |

The useful change was **one extra win against 19...Ke8**. Forcing the hints failed on every case at this budget. Ordering was faster twice and slower twice on shared successes. Use it as a retry. Four busy Linux GB10s each ran their own positions with direct search first, then fixed choices and then ordering. A single pass in that order cannot establish a general speedup. The [timings](timings.tsv) include the selected seed generation time once per guided result. They exclude unsuccessful seed attempts, parameter selection, transfers, compression and the later joins.

[The guide](guide.hpp) replays every input path. Keys compare both colors, all piece types, turn and en passant square. Only the owner's moves can be reordered or restricted. We apply the same permutation when regenerating deferred siblings. No outcome or proof number is imported. A failed guided run cannot establish a loss.

## Reproduce on Linux

Use Bash, C++23, Cargo, zstd, gzip, GNU time and coreutils from the repository root. The proof checks require no CUDA service or table files.

```bash
set -euo pipefail
w=bench/deterministic/week
d=$w/routes/na3/guide
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/week"
bash "$w/recovery/strike/ten-g3/pilot/build.sh" "$t/pilot"
bash "$d/replay.sh" "$t/pilot/white" "$t/week" "$t/replay" --assemble
bash "$d/check-extras.sh" "$t/week" "$t/extra"
bash "$d/summarize.sh" | cmp - "$d/timings.tsv"
```

Omit `--assemble` for the quick check of the two final claims. With the option enabled, [assembly](assemble.sh) rechecks all 21 graphs and eight supporting trees and requires a byte-identical final strategy. The [full run](test1.time) took 107.69 seconds on one shared worker, including compilation of the move decoder. GNU time fields are elapsed seconds, user seconds, peak KiB and exit code.

The [extra audit](check-extras.sh) checks 193 initial survey trees, 11 additional small trees and 297 trees from the move-15 search. The last set is checked again under en passant. In that search four CUDA workers divided the 19 moves and 531 subsequent replies among them, with a 7.34 million budget per input. The only immediate wins for White in those files are **15...Rb8, ...Rd8 and ...Ne7**. The separate 15...Nf6 graph raises the total to **4 of 19**. Nested trees can overlap and include wins for either side.

For optional rediscovery, point `WDL` to absolute antichess table directories separated by colons. Missing tables or alternate probe settings can change the search. The seven archived seeds let the test skip the proposal step. This means a fresh `run.sh` timing excludes seed generation.

```bash
export WDL=/path/to/antichess/tables
bash "$d/build.sh" "$t/pilot" "$t/guided"
bash "$d/test.sh" "$t/guided" "$t/test"
bash "$d/run.sh" "$t/pilot" "$t/guided" f7e8 order "$t/ke8"
```

For comparisons use `direct`, `follow` (force) or `order`, and the move from [timings.tsv](timings.tsv). Each invocation needs a new output directory. The negative tests reject bad prefixes, illegal moves, conflicting choices, empty choices and unknown modes.

Each raw `results/*/search.tsv` row contains rank, move, method, seed setting, seed expansions and seconds, pilot proof and disproof numbers, expansions, used slots, reuses, probes, hits, pilot elapsed seconds, user seconds, peak KiB and status, three elapsed and peak KiB pairs for completion and each checker, then states, White decisions and height. The seed setting denotes the piece cutoff. `6-11` used profile 11. The other seeds used profile 13. The files named `survey`, `cuda` and `king.tsv` record CUDA search rounds at 8.5, 34 and 7.34 million respectively.
