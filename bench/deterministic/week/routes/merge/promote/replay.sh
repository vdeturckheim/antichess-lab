#!/usr/bin/env bash
# Use only public native verifiers. Table files and seed moves are unnecessary.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WHITE_DAG_TOOLS NEW_DIRECTORY' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "${REPLAY_ROOT:-$d/../../../../../..}" && pwd)
w=$repo/bench/deterministic/week
white=$(realpath "$1")
mkdir -- "$2"
cd "$2"
cc=("${CXX:-g++}" -O3 -std=c++23 -I"$repo" -I"$repo/bench/hard-search")
# Black has just moved 13...Rg8. White may pick any ONE promotion.
q=xc2c4b7b5c4b5d7d6d1a4c8h3g2h3b8c6b5c6g8h6a4a7a8a7a2a3a7a3b2a3h6g4h3g4f7f5g4f5e7e6f5e6e8f7e6f7d8d7c6d7h8g8
k=${q}f7g8b
wins=(d6d5 c7c6 g7g5 h7h6 h7h5 f8e7)
safe=(c7c5 g7g6)
printf 'black\t%sf7g8%s\n' "$q" n "$q" r "$q" q "$q" k | sort >promotions
for m in "${wins[@]}" "${safe[@]}";do
    [[ $m == f8e7 ]] || printf 'white\t%s%s\n' "$k" "$m"
done | sort >replies
for v in mail bits;do
    opt=()
    if [[ $v == bits ]];then opt=(-DBITBOARD);fi
    "${cc[@]}" "${opt[@]}" "$w/recovery/forcing/g4/rh3/siblings.cpp" -o "path-$v"
    # Check the chosen promotion and the exact four alternatives.
    "./path-$v" "$q" "$k" | sort | cmp - promotions
    # Traverse ...Be7 Bxh7. The seven other Black moves must match,
    # and a second White move after ...Be7 would produce an extra row.
    "./path-$v" "$k" "${k}f8e7g8h7" | sort | cmp - replies
    "${cc[@]}" "$w/recovery/strike/nxh3/kd8/$v.cpp" -o "safe-$v"
done
i=0
for m in "${wins[@]}";do
    key=$k$m
    if [[ $m == f8e7 ]];then key+=g8h7;fi
    printf '%s\t1\n' "$key" >>manifest
    i=$((i+1))
    zstd -qdc "$d/data/$m.zst" >"$i.dag"
done
for v in verify verifybits;do
    "$white/$v" . <manifest >"$v.tsv"
    cmp "$d/wins.tsv" "$v.tsv"
done
awk 'NF!=6 || $2!=(NR==6?-1:1){exit 1} END{if(NR!=6)exit 1}' verify.tsv

for m in "${safe[@]}";do
    key=$k$m
    zstd -qdc "$d/data/$m.zst" >"$m.policy"
    for v in mail bits;do
        # The default owner for each safety verifier is White.
        "./safe-$v" "$key" <"$m.policy" >"$m.$v"
    done
    cmp "$m.mail" "$m.bits"
    printf '%s\t%s\n' "$key" "$(cat "$m.mail")" >>safety.tsv
done
cmp "$d/safety.tsv" safety.tsv
cat verify.tsv safety.tsv
echo '14.fxg8=B covers all 8 Black moves. White can avoid defeat after 13...Rg8.'
