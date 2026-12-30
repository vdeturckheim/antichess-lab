# Black wins after 17.Kd1

The missing branch from [6.Na3](../../knight6/) has a verified answer.
**17...Rf3 wins for Black.** The proof covers every legal White
continuation from this position. It leaves the other 17th moves and the
8.Ra1 branch to separate searches.

```text
1.c4 Nc6 2.Qc2 f5 3.Qxf5 b5 4.Qxb5 Nb4 5.Qxd7 Kxd7
6.Na3 Nxa2 7.Rxa2 e6 8.c5 Bxc5 9.b3 Bxa3 10.Rxa3 Qh4
11.Rxa7 Rxa7 12.Ba3 Qxh2 13.Rxh2 Rxa3 14.Rxh7 Rxb3
15.Rxg7 Ne7 16.Rxe7 Kxe7 17.Kd1
```

[The manifest](manifest) uses the full move history so each checker
reconstructs the side to move, draw clock and previous boards. Both
replays give [the same result](sign).

| Tree visits if unfolded | Distinct states | Black choices | Longest line from 17.Kd1 |
|---:|---:|---:|---:|
| 10,087,354 | 209,025 | 94,390 | 76 plies |

## Why change the rook sacrifice?

The [two rook orders on h3](../README.md) both leave 19.Nxh3 to solve.
Offering a rook on **f3** first changes the pawn structure. The direct
answers 18.Nxf3 and 18.exf3 each lose in an 11-node tree. After **18.gxf3
Rh3**, 19.Bxh3 loses in a nine-node tree. After **19.Nxh3 e5** White has
12 legal moves. The last two to complete were 20.f4 and 20.Ng1.

* **20.f4 exf4 21.Nxf4 Be6 22.Nxe6 Kxe6** gives White 11 choices.
  The two largest remaining search targets began with 23.Kc2 and
  23.Kc1 c5 24.Kc2.
* **20.Ng1 Kd6 21.d4 exd4** lets Black answer both 22.Kc2 and 22.Kd2
  with 22...d3. After 23.Kxd3 the plans meet. The continuation
  23...Bf5 24.e3 Bxd3 25.Bxd3 Kc5 26.Bb5 Kxb5 27.e4 c5 supplied the
  final six-piece subproof.

## Reproduce the result without tablebases

From the repository root on Linux, use the [week tools](../../../),
Bash, GNU coreutils, gzip and zstd. Allow about 200 MiB of scratch disk.
The initial replay loop checks just the compact certificate.
The replay script also verifies the components and reconstructs the
same move stream from them.

```bash
week=bench/deterministic/week
p=$week/recovery/strike/kd1
tmp=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$tmp/w"
mkdir "$tmp/direct"
gzip -dc "$p/proof.gz" >"$tmp/direct/1.dag"
for check in verify-dag verify-dag-bits; do
    "$tmp/w/$check" "$tmp/direct" <"$p/manifest" | cmp - "$p/sign"
done
bash "$p/replay.sh" "$tmp/w" "$tmp/replay"
```

The [97 JSON certificates](evidence.zst) cover siblings and smaller
exits. Array and bitboard checkers independently validate them against
[evidence.sign](evidence.sign). [Three larger subproofs](cuts/) are
already in DAG form and undergo the same two implementations of full
history replay. Reassembly uses the checked strategies and an empty file
of additional move hints. The final root must have zero gaps.

## Extracting a finite strategy

A zero proof number in the shared depth-first proof-number search did
not suffice. A first-visit choice could select a cycle even though
another occurrence of the position had a finite exit. On the 23.Kc2
branch, merging exact boards alone left a repeated board after the
en passant opportunity expired.

[rank.cpp](rank.cpp) retains the union of solved Black moves. When a
double pawn step offers no legal en passant capture, the rank calculation
treats the board like the same position with that marker cleared. It
propagates from terminals, accepting one finite successor for Black and
requiring all successors for White. Any cycle without an exit remains
unranked. Emission follows the original histories and en passant markers.
The independent checkers still enforce the repetition and clock limits.
They read only the Black choices, with no proof numbers or table values.

## Optional search replication

The native CPU [trial log](trials.tsv) includes 267 exploratory calls
and 4,088,238,145 reported expansions, with overlapping work and failed
attempts included. It excludes verification, table probes outside the
solver and reruns of the extractor. A zero count of kept trees can
reflect failed extraction. No time limit or failed attempt assigns a
draw. The [three final searches](cuts/search) used the following settings.

| Line | Slots | Profile | Scale | Expansions | Verified unique states |
|---|---:|---:|---:|---:|---:|
| 23.Kc2 | 20,400,000 | 13 | 4 | 17,264,169 | 77,824 |
| 23.Kc1 c5 24.Kc2 | 38,100,000 | 14 | 4 | 10,248,729 | 98,810 |
| 27...c5 | 42,800,000 | 16 | 4 | 34,492,410 | 61,227 |

To regenerate these three pieces from scratch, use the same shell as
above, a current Rust toolchain and a local [Lichess antichess
tablebase](https://tablebase.lichess.ovh/tables/antichess/) collection.
The [inventory](tables.txt) names all WDL files visible during the run.
It includes unused tables. A different subset can change the solver's
pruning decisions, node counts or chosen moves. No tables are included.

```bash
export WDL=/path/to/local/table/directory
bash "$p/build.sh" "$tmp/w" "$tmp/tools"
bash "$p/search.sh" "$tmp/w" "$tmp/tools" "$tmp/search"
```

The build accepts an existing `GUIDE_LIB` pointing to `libleaf_guide.a`
from [the Rust bindings](../../../../../cluster/leaf/). The table path
can list multiple directories separated by colons. The script checks
the regenerated streams byte for byte and then validates both replays.
[The counters](cuts/counters) record each prefix, proof and disproof
numbers, expansions and occupied slots. The following line gives the
number of vertices in the rank graph and the emitted move count.
