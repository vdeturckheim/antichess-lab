#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIRECTORY' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$d/../../../../../..")
w=$(realpath "$1")
white=${WHITE_DAG_BIN:-$w/white}
mkdir -- "$2"
cd "$2"
if [[ ! -x "$white/verifybits" ]];then
    white=$PWD/white-tools
    bash "$week/recovery/pawn/nh4/build.sh" "$w" "$white"
fi
moves(){
    printf '%s\n' "$1" | "$w/check" --positions | "$w/expand" | cut -f1 | sort
}
line=$(cat "$d/../key")f1a6b7a6f2f4
force(){
    local k=$1 move=$2 answer=$3
    test "$(moves "$k$move")" = "$k$move$answer"
    printf '%s\n' "$k$move$answer"
}
k=$(force "$line" a6a5 b4a5)
k=$(force "$k" g7g5 f4g5)
k=$(force "$k" h6g4 h3g4)
first=$(force "$k" f7f6 g5f6)
second=$(force "$k" f8h6 g5h6)
second=$(force "$second" f7f5 g4f5)
moves "$first" >legal
test "$(wc -l <legal)" -eq 11
mkdir cuts
i=0
for m in d7e6 d7e7 f8h6;do
    grep -Fxq "$first$m" legal
    printf '%s\t1\n' "$first$m" >>cuts/manifest
    i=$((i+1))
    cp "$d/$m.dag" "cuts/$i.dag"
done
printf '%s\t1\n' "$second"'d7e6' >>cuts/manifest
zstd -qdc "$d/ke6.zst" >cuts/4.dag
for v in verify verifybits;do
    "$white/$v" cuts <cuts/manifest >"$v.tsv"
    cmp "$v.tsv" "$d/checked.tsv"
    cut -f1,2 "$v.tsv" |cmp - cuts/manifest
done
cut -f1 cuts/manifest |head -3 >excluded
comm -23 legal excluded >other
test "$(wc -l <other)" -eq 8
echo 'Three checked White wins among eleven Black choices after 25.gxf6.'
echo 'A separate White win after 24...Bh6 25.gxh6 f5 26.gxf5 Ke6.'
