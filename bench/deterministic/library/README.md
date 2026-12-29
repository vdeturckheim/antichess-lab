# A verified opening book

Build a local BOOK file from this repository's strategy certificates. The [human portfolio](../../../human/README.md) supplies 1.d3, 1.d4 and 1.e4. The [pressure search](../../PRESSURE.md) and [compact CPU search](../../hard-search/README.md) supply 1.Nc3, 1.Nf3, 1.f4 and 1.h4. The [1.b4 strategy](../../hard-search/TRADEOFFS.md) is verified in its graph format and contributes bounded descendant trees. This build requires no downloads or external books.

## Use on Linux

From the repository root, use new output directories. The script compiles its own checker, graft tool and DAG importer. It needs a C++20 compiler, Bash, gzip and GNU coreutils.

```sh
set -euo pipefail
d=bench/deterministic
bash "$d/library/build.sh" build/opening-library
bash "$d/build.sh" build/deterministic
BOOK="$PWD/build/opening-library/book.tsv" \
    bash "$d/solve.sh" build/deterministic "$d/openings.txt" build/with-book 2000000 2
```

The last command also searches the openings missing from the book. For a reuse-only test run just the library build. It verifies each full JSON tree from the initial board, looks up all 20 possible opening moves plus 1.e4 b5, checks the eight expected hits, and compares the complete book with [its checksum](book.sha256). A failed run never exposes the final book.tsv.

## Contents and limits

| Item | Count |
|---|---:|
| Complete opening trees in BOOK | 7 |
| Complete 1.b4 descendant trees in BOOK | 97 |
| Nodes in those descendants, including overlap | 499,999 |
| Replay nodes across all 104 rows | 2,716,486 |
| Uncompressed BOOK bytes | 151,094,921 |

The [expected opening rows](roots.tsv) give key, sign relative to the mover and expanded proof size. Output verified.tsv covers every imported row. The separate b4-report.tsv records the graph-level verification. The regression requests and their independently replayed hits appear in targets.tsv and reused.tsv.

A full JSON expansion of the archived 1.b4 strategy would contain **558,846,056,518 nodes**. The [importer](b4.cpp) first calls the existing [compact verifier](../../hard-search/check-dag.cpp). It checks all legal defenses and the strategy stream, including cycles and clock safety. The verified graph has 6,194,494 states and 2,732,232 Black choices. Only after that verification does a breadth-first walk collect complete subtrees with at most 100,000 nodes each. The walk examines at most 100,000 distinct states. Selection favors short keys, then larger trees, then lexical keys. At most 256 rows and 500,000 expanded nodes are exported. Each subtree is replayed from its original history. The file omits the full xb2b4 root, so the generic JSON solver will still search it when requested.

One low-priority ARM Linux run took 13.24 seconds including compilation and replay. Maximum process resident memory measured by GNU time was 1,097,856 KiB. These are setup costs, separate from any search-time comparison. The generated TSV stays local.
