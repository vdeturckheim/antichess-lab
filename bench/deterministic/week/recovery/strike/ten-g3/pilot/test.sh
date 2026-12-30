#!/usr/bin/env bash
# The default test is table-free. Regeneration needs example.sha256.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 || ( $# == 3 && $3 == --regenerate ) ]] || {
    echo "usage: test.sh BIN NEW_DIRECTORY [--regenerate]" >&2; exit 1
}
export PILOT_SIDE=white PILOT_SIGN=1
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
    # The presence bit in the replay manifest is always one. The expected
    # result switches sign after Black's initial move, with the same winner.
    k=$(cut -c1-97 "$p/../../../forcing/g4/key")f1h3
    export PILOT_SIDE=black
    bash "$p/run.sh" "$bin" "$k" "$out/large" 4 2100000 1100000 14 0
    [[ $(head -1 "$out/large/verified/1.dag") == e6d5 ]]
    [[ $(cut -f2- "$out/large/verified/sign") == $'1\t15\t15\t7\t14' ]]
    PILOT_SIGN=-1 bash "$p/run.sh" "$bin" "${k}e6d5" "$out/against" 4 2100000 1100000 14 0
    [[ $(cut -f2- "$out/against/verified/sign") == $'-1\t14\t14\t6\t13' ]]
    tail -n +2 "$out/large/verified/1.dag" |cmp - "$out/against/verified/1.dag"
    for trial in 'white 1' 'black -1' 'black 0' 'red 1';do
        read -r side sign <<<"$trial"
        if PILOT_SIDE=$side PILOT_SIGN=$sign bash "$p/run.sh" "$bin" "$k" "$out/$side.$sign" 4 \
             >"$out/$side.$sign.log" 2>&1;then exit 1;fi
        [[ ! -e "$out/$side.$sign/verified" ]]
    done
    export PILOT_SIDE=white
    printf '%sz9z9\n' "$key" >"$out/illegal.plan"
    if "$bin/finish" "$key" "$out/illegal.plan" 500 "$out/illegal" >"$out/illegal.log" 2>&1; then
        echo "illegal pilot move accepted" >&2; exit 1
    fi
fi
