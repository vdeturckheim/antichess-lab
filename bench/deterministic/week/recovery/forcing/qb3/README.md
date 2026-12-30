# Nine histories on seven boards after 1.c4 Nc6 2.Qb3

**2.Qb3 remains unresolved.** This is a sufficient Black strategy with nine
missing continuations. It combines 24 already verified Black wins and two
pairs of transpositions. All seven remaining boards have Black to move.
A checked Black strategy covering each history would prove this White move
loses after 1.c4 Nc6. It would leave the other White second moves to solve.

The main line is **2...Nb4 3.Qxb4 d5 4.cxd5 Qxd5 5.Qxb7 Qxg2**.
One open history ends at **6.Qxc7**. The other eight begin with
**6.Qxa8 Qxh2**. Four of those eight share two boards after the captures
are played in a different order. The full FENs including clocks agree.
Each history still has its own prefix for repetition and draw checks.

This cut uses a round-24 Qb3 proposal and a later local book. Re-evaluating
the proposal with zero search steps selected the ...d5 route. For four
open branches we moved the cut two plies deeper and checked the four
off-path replies. The final 24 trees contain 211,752 replay nodes. These
are conditional subproofs. The frozen artifacts suffice to audit the cut
without the original mutable book.

| File | Contents |
|---|---|
| `open.keys` | Nine full UCI histories, each starting with `x` |
| `leaders` | Seven histories for scheduling independent search jobs |
| `alias` | Duplicate history followed by the representative history |
| `support.tsv.gz` | Twenty-four tab-separated full histories and JSON certificates |

## Check the frozen evidence

Run from the repository root on Linux with Bash, gzip, GNU coreutils and a
C++23 compiler. No GPU or private database is needed for verification.

```sh
s=bench/deterministic/week/recovery/forcing/qb3
bash "$s/replay.sh"
```

The replay compares the array and bitboard verifiers, reconstructs the
paths from the root, and regenerates legal moves. Each Black decision
picks one move. Each White decision covers every legal reply via a
checked tree or another edge leading to the open frontier. It then
regenerates both the representative list and the transposition map.

## Assemble additional proofs

Build the week tools once, with SQLite and Zstandard development files.
The baseline run confirms the same seven remaining board gaps.

```sh
t=$(mktemp -d)
bash "$s/../../../build.sh" "$t/bin"
bash "$s/assemble.sh" "$t/bin" "$t/base"
cmp "$s/leaders" "$t/base/next.keys"
```

Use any combination of the following input forms. Each output directory
must be new. `--proof` takes a full history and one Black move stream in
the bridge DAG format. `--dag` takes a manifest of full histories and
availability flags (0 or 1), plus the directory containing the corresponding
`1.dag`, `2.dag`, etc. Numbering includes unavailable rows.
`--json` takes TSV rows containing the full history and its JSON proof.
Both stream files and TSV inputs may be plain, gzip or Zstandard compressed.

```sh
key=$(head -n1 "$s/leaders")
bash "$s/assemble.sh" "$t/bin" "$t/single" --proof "$key" trial/1.dag
bash "$s/assemble.sh" "$t/bin" "$t/joined" \
    --dag trial/manifest trial/dag --json more.tsv.gz
```

The assembler checks each input with both verifiers before joining the
strategy. Only a complete root checked independently by both DAG verifiers
creates **VERIFIED** in the output directory, alongside `manifest` and
`dag/1.dag`. An incomplete but valid invocation exits successfully with
`gaps.tsv` and `next.keys` for further work. The latter excludes unsafe
prefixes. A failing invocation must be discarded. A valid result on a
representative alone never certifies the alternate history.
