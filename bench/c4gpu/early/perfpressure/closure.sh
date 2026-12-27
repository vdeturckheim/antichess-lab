#!/usr/bin/env bash
# Recover strategies from a read-only copy of one worker, then count only
# changes that survive destination replay and a full graph rebuild.
set -euo pipefail
export LC_ALL=C OMP_THREAD_LIMIT=1
umask 077
if [[ -n ${MISSING_LIMIT:-} && ! $MISSING_LIMIT =~ ^([1-9]|[12][0-9]|3[0-2])$ ]];then exit 2;fi
p=$(cd "$(dirname "$0")" && pwd)
repo=${REPO_ROOT:-$(cd "$p/../../../.." && pwd)}
src=$(realpath "${1:?worker}")
out=$(realpath -m "${2:?new private output directory}")
[[ $out != "$src" && $out != "$src"/* && ! -e $out ]] || exit 2
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir "$out"
cd "$tmp"
mkdir trees
snapshot(){
    local files=("$src/seed" "$src/all.tsv" "$src/trees/certificates.tsv")
    stat -c '%i %s %y' "${files[@]}" >before || return 1
    cp "$src"/{seed,all.tsv} . || return 1
    cp "$src/trees/certificates.tsv" trees/ || return 1
    stat -c '%i %s %y' "${files[@]}" >after || return 1
    cmp -s before after || return 1
    for f in seed all.tsv trees/certificates.tsv;do
        [[ $(tail -c 1 "$f"|wc -l) == 1 ]] || return 1
    done
}
snapshot || { sleep 4;snapshot; } || { sleep 6;snapshot; } || exit 75
sha256sum all.tsv seed trees/certificates.tsv >"$out/inputs.sha256"
flags=(-O3 -std=c++20 -I"$repo" -I"$p/..")
if [[ $(uname -m) == aarch64 ]];then flags+=(-mcpu=native);fi
"${CXX:-g++}" "${flags[@]}" "$p/../harvest.cpp" -o harvest
"${CXX:-g++}" "${flags[@]}" "$p/../perflift/lift-fast.cpp" -DLIFT_MAPPED -DLIFT_MEMO -l:libcrypto.so.3 -o lift
"${CXX:-g++}" "${flags[@]}" "$repo/tests/replay.cpp" -o replay
echo 'stage,wall_s,user_s,system_s,rss_kib' >"$out/times.csv"
measure(){
    local stage=$1
    shift
    /usr/bin/time -a -o "$out/times.csv" -f "$stage,%e,%U,%S,%M" "$@"
}
measure baseline ./lift trees joined seed <all.tsv
mv joined previous
awk -F'\t' 'FILENAME==ARGV[1]{active[$2];next}
  $2==0 && ($7 in active){print $1"\t"$7}' previous/todo.tsv previous/status.tsv >targets
measure harvest ./harvest all.tsv targets trees/certificates.tsv >hits
mkdir joined
cp previous/lift.memo joined/
cat hits >>trees/certificates.tsv
measure rebuild ./lift trees joined seed <all.tsv
cp joined/status.tsv current-status
bash "$p/assess.sh" "$out"
if [[ -n ${MISSING_LIMIT:-} ]];then
    mv previous initial
    mv joined previous
    mkdir "$out/missing"
    "${CXX:-g++}" "${flags[@]}" "$p/bridges.cpp" -o bridges
    measure select_missing ./bridges previous "$MISSING_LIMIT" >"$out/missing/buckets.csv"
    : >targets
    for ((n=1;n<=MISSING_LIMIT;++n));do cat "open-$n.tsv" >>targets;done
    if [[ ! -s targets ]];then echo "No eligible unregistered targets";exit 0;fi
    cat all.tsv targets >expanded.tsv
    measure missing_harvest ./harvest expanded.tsv targets trees/certificates.tsv >hits
    awk -F'\t' 'FILENAME==ARGV[1]{found[$1];next}$1 in found' hits targets >extra
    [[ $(wc -l <extra) == "$(wc -l <hits)" ]]
    cat extra >>all.tsv
    cat hits >>trees/certificates.tsv
    mkdir joined
    cp previous/lift.memo joined/
    measure missing_rebuild ./lift trees joined seed <all.tsv
    awk -F'\t' 'FILENAME==ARGV[1]{added[$1];next}!($1 in added)' extra joined/status.tsv >current-status
    bash "$p/assess.sh" "$out/missing"
fi
