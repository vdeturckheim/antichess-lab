#!/usr/bin/env bash
# Compare independent builds against a private frozen directory. Keep CPU
# assignment explicit, e.g. nice -n 15 taskset -c "$core" bash compare.sh "$snapshot".
set -euo pipefail
export LC_ALL=C OMP_THREAD_LIMIT=${OMP_THREAD_LIMIT:-1}
p=$(cd "$(dirname "$0")" && pwd)
repo=${REPO_ROOT:-$(cd "$p/../../../.." && pwd)}
src=$(realpath "${1:?frozen worker directory}")
rounds=${2:-1}
[[ $rounds =~ ^[1-9][0-9]*$ ]] || exit 2
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
mkdir trees
files=("$src/all.tsv" "$src/seed" "$src/trees/certificates.tsv")
stat -c '%i %s %y' "${files[@]}" >before
cp "$src"/{all.tsv,seed} .
cp "$src/trees/certificates.tsv" trees/
stat -c '%i %s %y' "${files[@]}" >after
cmp -s before after || exit 75
sha256sum seed all.tsv trees/certificates.tsv >&2
flags=(-std=c++20 -O3 -fopenmp -I"$repo" -I"$p/.." -DLIFT_MAPPED -DLIFT_MEMO)
if [[ $(uname -m) == aarch64 ]];then flags+=(-mcpu=native);fi
"${CXX:-g++}" "${flags[@]}" "$p/../lift.cpp" -l:libcrypto.so.3 -o ref
"${CXX:-g++}" "${flags[@]}" "$p/lift-fast.cpp" -l:libcrypto.so.3 -o fast
"${CXX:-g++}" -std=c++20 -O2 "$repo/tests/replay.cpp" -o replay
echo 'sample,phase,build,threads,wall_s,user_s,system_s,rss_kib,verified,joins,paths,fens,active,memo_hits,replays'
sample=0
run(){
    local bin=$1 phase=$2
    ((++sample))
    if [[ -d $bin.out ]];then
        mv "$bin.out" joined
    fi
    /usr/bin/time -f '%e,%U,%S,%M' -o measure "./$bin" trees joined seed <all.tsv 2>log
    mv joined "$bin.out"
    awk -v prefix="$sample,$phase,$bin,$OMP_THREAD_LIMIT,$(cat measure)" '
      /^memo hits /{hits=$3;replays=$5}
      /^verified /{print prefix","$2","$4","$6","$8","$10","hits","replays;ok=1}
      END{if(!ok)exit 1}
    ' log
    if [[ -d fast.out && -d ref.out ]];then
        diff -qr --exclude=lift.memo ref.out fast.out >&2
    fi
}
run ref cold
run fast cold
for ((n=1;n<=rounds;++n));do
    for bin in fast ref ref fast;do run "$bin" warm;done
done
# Check every materialized join with the standalone executable. Aliases
# may share a join, so select exactly one row for each canonical path.
awk -F'\t' '$6=="joined/"$1".json"{print $1"\t"$2"\t"$7}' fast.out/status.tsv >joins
checked=0
while IFS=$'\t' read -r path sign fen;do
    result=$(./replay "$fen" "fast.out/$path.json")
    case "$sign,${result%%,*}" in 1,win|-1,loss) ;; *) exit 1;; esac
    ((++checked))
done <joins
[[ $checked == "$(find fast.out -maxdepth 1 -name '*.json' | wc -l)" ]]
echo "Standalone checks passed for $checked joins" >&2
(cd fast.out; sha256sum status.tsv todo.tsv children.tsv) >&2
