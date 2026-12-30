# A final certificate for the 1.c4 b5 2.cxb5 d6 strategy

**Current coverage is [13 of 22](a3/)** after a verified win against 3.a3 with 3...Bh3. The instructions below use the original 12 as a reproducible starting point. Run `bash bench/deterministic/week/final/a3/replay.sh WEEK_TOOLS NEW_DIRECTORY` for the combined report.

**The public baseline covers 12 of 22 White third moves.** Ten remain unknown in this set. The [baseline report](baseline.tsv) replays eleven archived Black strategy DAGs and the separate 3.f3 JSON proof, totaling 799,519 expanded nodes. These are established results. The count describes coverage of this particular strategy and says little about how much search remains.

Black can refute 1.c4 by choosing 1...b5, meeting the sole legal White move 2.cxb5 with 2...d6, then winning against every White third move. The assembler independently regenerates the forced capture and all 22 third moves. Each input must establish the result **after a White third move**, with Black to play. A White win at such a root refutes this proposed Black strategy. Other defenses to 1.c4 remain possible.

## Replay the public arms

Use Linux, a C++23 compiler with `<spanstream>`, GNU coreutils, tar and gzip. Run from the repository root. The tests were run with GCC 13.3 on a GB10 worker.

```sh
set -euo pipefail
d=$PWD/bench/deterministic/week/final
work=$(mktemp -d)
c++ -O3 -std=c++23 "$d/assemble.cpp" -o "$work/assemble"
bash "$d/prepare.sh" "$work/arms"
"$work/assemble" report "$work/arms" >"$work/status.tsv"
cmp "$d/baseline.tsv" "$work/status.tsv"
bash "$d/test.sh"
```

[prepare.sh](prepare.sh) extracts only the eleven relevant entries listed in the [legacy manifest](../../../openhunt/results0/certificates.tsv) and decompresses [3.f3](../../../c4root/f3.json.gz). It requires a fresh directory. The `report` command succeeds with partial coverage so an experiment can record progress. A malformed strategy causes an error. The headerless TSV gives the full UCI key, outcome (`black`, `white`, `unknown`), encoding, expanded nodes and unique DAG states. The four trunk nodes are excluded from these rows.

## Add evidence and assemble

Use one file per missing key, named `<key>.json` or `<key>.dag`, in the arms directory. Keys start with `x` and include the full move history. The JSON dialect is the [independent replay format](../../../../tests/replay.cpp). A DAG is the existing [depth-first Black choice stream](../../../hard-search/check-dag.cpp). Both are checked again at their exact histories. Keep unrelated files outside the arms directory.

Alternatively, pass a final optional argument to `report` or `build` containing a newline-terminated, uncompressed `key<TAB>JSON` book. The reader selects only the 22 exact keys. It ignores descendants and unrelated keys. Duplicate sources for any arm are an error. For example, query the [weekly book](../book.cpp) for the unresolved keys, assuming `week` is the compiled binary directory and `db` is a populated database.

```sh
awk -F '\t' '$2=="unknown"{print $1}' "$work/status.tsv" >"$work/wanted"
"$week/book" "$db" probe <"$work/wanted" >"$work/additions.tsv"
"$work/assemble" report "$work/arms" "$work/additions.tsv" >"$work/progress.tsv"
```

Only run the following with a full candidate set. The public baseline alone fails this step. Omit the final TSV argument if all new evidence is in separate files.

```sh
"$work/assemble" build "$work/arms" "$work/c4.bundle" "$work/additions.tsv"
"$work/assemble" verify "$work/c4.bundle"
```

The output must be a new path on a filesystem supporting hard links. The assembler copies candidate bytes into a private staging file in 64 KiB blocks, replays that file, then links it to the requested name only after all checks pass. A verifier needs only the bundle and executable. It never needs the database, the source directory, a CUDA runtime or any search scores.

## Verification and storage

The first line is `antichess-black-v1<TAB>xc2c4b7b5c4b5d7d6`. Each of 22 records in ascending key order starts with `key<TAB>dag|json<TAB>payload_bytes<LF>` followed by exactly that many bytes. Missing, repeated, reordered or extra records fail verification. No separator follows a payload. An embedded strategy may have its own final newline.

Each branch is independent. Sharing a board across two policies without preserving their histories can introduce cycles. The verifier reconstructs the prefix with [the square-board checker](../../check.cpp), carries the actual quiet clock into each arm and rejects repeated prefix boards even if en passant rights changed. DAG replay checks reachable positions and their longest quiet runs, validates all White moves and one legal Black choice, and counts the expanded tree without constructing it. The JSON reader checks the compact text in place. Only one payload is memory mapped at a time. Memory for the DAG state table scales with distinct positions in that arm. The conservative draw and 512-ply path guards apply. A 128-bit expanded count overflow rejects the certificate.

The complete total would include four additional positions, starting just after 1.c4 and ending just after 2...d6. The root of a successful certificate is a Black win after 1.c4.

## Regression coverage

The [smaller success fixture](fixture.cpp) uses a real branch after 3.d3 Nc6 4.bxc6 g5 5.Bxg5 Bg7 6.Bxe7 Bxb2. It assembles both legal White moves using mixed JSON and DAG inputs and checks the 118-node result. Replacing the loose JSON with a TSV row produces identical bytes. The production verifier rejects this smaller bundle as an opening proof.

The suite also checks a genuine White counterstrategy, a missing arm, damaged and swapped records, an interrupted payload, duplicate sources, all five promotions, compulsory and expired en passant, prefix repetitions, DAG cycles and quiet-clock rejection.
