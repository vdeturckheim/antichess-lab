# Deterministic parent composition

A parent can be certified as winning from a single legal move to a losing child. Choose the witness with the fewest expanded child certificate nodes and break ties by UCI move. To certify a loss, every legal move must lead to a certified winning child. Missing evidence leaves the parent unresolved. Terminal parents are checked directly.

## Build and run

From the repository root on Linux, run

```sh
set -eo pipefail
d=bench/deterministic
w=$(mktemp -d)
c++ -O3 -std=c++20 "$d/combine/combine.cpp" -o "$w/combine"
c++ -O3 -std=c++20 "$d/check.cpp" -o "$w/check"
bash "$d/combine/test.sh"
"$w/combine" parents.txt proofs.tsv >"$w/candidates.tsv"
if test -s "$w/candidates.tsv"; then
    "$w/check" <"$w/candidates.tsv" >"$w/results.tsv"
fi
```

Parents are standard opening keys, one per line, starting with `x` followed by concatenated UCI moves. Include every intermediate key you want composed. Input proofs contain a key, a tab and a single compact JSON certificate per line. Output uses the same format, with each supported requested key emitted once in lexical order. No output is a valid result when no parents can be established.

The tool validates every supplied certificate from its full opening history and checks every newly assembled parent again. An invalid key or proof fails the batch. Distinct paths to the same board remain separate. Use the [reuse tool](../reuse/) to supply checked transpositions under new keys.

Composition visits descendants before ancestors. A parent that also has a supplied certificate retains the smaller of the supplied and assembled trees. Tied certificates for one key use lexical JSON order. The tool may emit a known parent if its children support a valid composition. Count changes against the previous verified store before reporting gains. Nothing here proves minimality over unsearched moves.

The fixture tests two mandatory Black captures after 3.a4 Qd7, missing and duplicated branches, shortest witness selection, order independence, terminal wins, repeated positions, a skipped capture and invalid proof input.
