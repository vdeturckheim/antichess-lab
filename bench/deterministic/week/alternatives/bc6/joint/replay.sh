#!/usr/bin/env bash
# Reconstruct both 8...c6 wins under their complete opening histories.
set -euo pipefail
export LC_ALL=C
unset JOIN_COUNTER JOIN_SKIP JOIN_LOG_SKIP JOIN_SELECT JOIN_MATERIAL JOIN_REOPEN
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=$(cd "$d/../../.." && pwd)
w=$(realpath "$1")
mkdir "$2";cd "$2"
white=${WHITE_DAG_BIN:-$w/white}
if [[ ! -x "$white/verifybits" ]];then
    white=$PWD/white-tools
    bash "$week/recovery/pawn/nh4/build.sh" "$w" "$white"
fi
bash "$d/../verify.sh" "$w" >earlier
u=xc2c4b8c6b2b4c6b4d1a4b4a2a4a7a8a7a1a2a7a2c1b2a2b2
a=${u}e2e3b2d2e1d2c7c6c4c5
b=${u}c4c5b2d2e1d2c7c6e2e3
verify(){
    local dir=$1 expected=$2
    for v in verify verifybits;do
        "$white/$v" "$dir" <"$dir/manifest" >"$dir/$v.tsv"
        cmp "$dir/$v.tsv" "$expected"
    done
}
mkdir cuts
zstd -qdc "$d/qa5.zst" >cuts/1.dag
zstd -qdc "$d/qc7.zst" >cuts/2.dag
printf '%s\t1\n' "${a}d8a5f1a6a5c5a6b7c8b7b1a3c5e3" "${a}d8c7f1a6c7h2h1h2b7a6h2h7h8h7" >cuts/manifest
cut -f1,2 "$d/cuts.sign" |cmp - cuts/manifest
verify cuts "$d/cuts.sign"
# Only keep siblings of the chosen White strategy. The earlier archive
# also tests a losing 11.Bxb7 after ...Qxh2.
gzip -dc "$d/../dfpn.tsv.gz" |grep "^$a" |grep -v 'd8c7f1a6c7h2a6b7' >siblings
for tag in a b;do
    k=${!tag}
    sed "s/^$a/$k/" siblings >"$tag.siblings"
    sed "s/^$a/$k/" cuts/manifest >"$tag.cuts"
    root=${k%????}
    "$white/join" "$root" /dev/null "$tag.siblings" "$tag.merged" "$tag.cuts" cuts >"$tag.gap"
    test ! -s "$tag.gap"
    printf '%s\t1\n' "$root" >"$tag.merged/manifest"
    grep "^$root" "$d/parents.sign" >"$tag.expected"
    cut -f1,2 "$tag.expected" |cmp - "$tag.merged/manifest"
    verify "$tag.merged" "$tag.expected"
    cat "$tag.expected"
done
