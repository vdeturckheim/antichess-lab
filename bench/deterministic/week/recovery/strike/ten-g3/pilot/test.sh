#!/usr/bin/env bash
# The default test is table-free. Regeneration needs example.sha256.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 || ( $# == 3 && $3 == --regenerate ) ]] || {
    echo "usage: test.sh BIN NEW_DIRECTORY [--regenerate]" >&2; exit 1
}
p=$(cd "$(dirname "$0")" && pwd)
bin=$(realpath "$1")
mkdir -- "$2"
out=$(realpath "$2")
key=$(head -1 "$p/../ne7/g6.keys")
printf '%s\t1\n' "$key" >"$out/manifest"
head -1 "$p/sign.tsv" >"$out/sign"
zstd -qdc "$p/example.zst" >"$out/1.dag"
mkdir "$out/truncated"
head -1 "$out/1.dag" >"$out/truncated/1.dag"
for t in verify verifybits; do
    "$bin/white/$t" "$out" <"$out/manifest" |cmp - "$out/sign"
    if "$bin/white/$t" "$out/truncated" <"$out/manifest" >"$out/$t.bad" 2>&1; then
        echo "$t accepted a truncated proof" >&2; exit 1
    fi
done
cat "$out/sign"
if [[ ${3:-} == --regenerate ]]; then
    bash "$p/pin.sh" example "$out/tables"
    export WDL="$out/tables"
    unset D5_NO_SHARE PILOT_PRUNE
    bash "$p/run.sh" "$bin" "$key" "$out/first" 5
    cmp "$out/first/plan" "$p/example.plan"
    cmp "$out/first/verified/1.dag" "$out/1.dag"
    cmp "$out/first/verified/sign" "$out/sign"
    # A table exit from the pilot alone must never reach verified/.
    if bash "$p/run.sh" "$bin" "$key" "$out/short" 5 7000000 1 >"$out/short.log" 2>&1; then
        echo "a one-step limit unexpectedly succeeded" >&2; exit 1
    else
        [[ $? == 3 && -s "$out/short/plan" && ! -e $out/short/verified &&
           ! -e $out/short/candidate/1.dag ]]
    fi
    if "$bin/pilot" "$key" 7 7000000 13 6 >"$out/bad" 2>&1; then exit 1; fi
    if PILOT_PRUNE=4 "$bin/pilot" "$key" 5 7000000 13 6 >"$out/weak" 2>&1; then exit 1; fi
    if PILOT_PRUNE=7 "$bin/pilot" "$key" 5 7000000 13 6 >"$out/high" 2>&1; then exit 1; fi
    printf '%sz9z9\n' "$key" >"$out/illegal.plan"
    if "$bin/finish" "$key" "$out/illegal.plan" 500 "$out/illegal" >"$out/illegal.log" 2>&1; then
        echo "illegal pilot move accepted" >&2; exit 1
    fi
fi
