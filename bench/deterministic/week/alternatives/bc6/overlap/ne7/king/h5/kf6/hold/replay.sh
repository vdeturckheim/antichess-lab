#!/usr/bin/env bash
# Rebuild two White strategies from one set of nine source streams.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIRECTORY' >&2; exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$d/../../../../../../../..")
repo=$(realpath "$week/../../..")
pilot=$week/recovery/strike/ten-g3/pilot
w=$(realpath "$1")
mkdir "$2"
out=$(realpath "$2")
white=${WHITE_DAG_BIN:-$w/white}
if [[ ! -x $white/verifybits || ! -x $white/join ]]; then
    white=$out/white
    bash "$week/recovery/pawn/nh4/build.sh" "$w" "$white"
fi
white=$(realpath "$white")
for p in "$pilot/ranks" "$d/merge"; do
    "${CXX:-g++}" -std=c++23 -O3 -march=native -I"$repo" -I"$week" -I"$pilot" \
        "$p.cpp" -o "$out/${p##*/}"
done
cd "$out"
k=$(grep 'f7f6$' "$d/../../open")
[[ $k == "$(cat "$d/../../root")g3g4h5g4h2h3g4h3h1h3f7f6" ]]
r=${k}g1e2f6f7
[[ $r == "$(cut -f1 "$d/f7.tsv")" ]]
printf '%s\t1\n' "$r" >manifest
echo "${r}e2d4e5d4e3d4" | "$w/check" --positions | "$w/expand" | cut -f1 | sort >legal
[[ $(wc -l <legal) == 9 ]]
cut -f1 "$d/parts.tsv" | sort | cmp - legal
mkdir nine
zstd -qdc "$d/all.zst" >ranks.bin
exec 3<ranks.bin
i=0
while IFS=$'\t' read -r key bytes;do
    i=$((i+1))
    head -c "$bytes" <&3 | ./ranks decode white "$key" >"nine/$i.dag"
    printf '%s\t1\n' "$key" >>nine/manifest
    printf '%s\tnine/%s.dag\n' "$key" "$i" >>inputs
done <"$d/parts.tsv"
[[ $(wc -c <&3) == 0 ]]
exec 3<&-
check(){
    for v in verify verifybits; do
        "$white/$v" "$1" <"$1/manifest" >"$1/$v"
        cmp "$2" "$1/$v"
    done
}
check nine "$d/donors.tsv"
./merge "$r" first <inputs
cp manifest first/
check first "$d/first.tsv"
"$white/join" "$r" /dev/null /dev/null joined nine/manifest nine >gaps
[[ ! -s gaps ]]
cp manifest joined/
check joined "$d/f7.tsv"
cat first/verify joined/verify
