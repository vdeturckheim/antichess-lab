#!/usr/bin/env bash
# Exercise repeated append-only updates and idle memory on synthetic graphs.
set -euo pipefail
export LC_ALL=C OMP_THREAD_LIMIT=${OMP_THREAD_LIMIT:-1}
p=$(cd "$(dirname "$0")" && pwd)
repo=${REPO_ROOT:-$(cd "$p/../../../.." && pwd)}
tmp=$(mktemp -d)
pid=
cleanup(){
    if [[ -n $pid ]];then kill "$pid" 2>/dev/null || true;fi
    rm -rf "$tmp"
}
trap cleanup EXIT
cd "$tmp"
mkdir trees
: >trees/certificates.tsv
patch -s -o resident.cpp "$p/lift-fast.cpp" "$p/resident.patch"
flags=(-std=c++20 -O3 -fopenmp -I"$repo" -I"$p/.." -DLIFT_MAPPED -DLIFT_MEMO)
if [[ $(uname -m) == aarch64 ]];then flags+=(-mcpu=native);fi
"${CXX:-g++}" "${flags[@]}" "$p/../lift.cpp" -l:libcrypto.so.3 -o reference
"${CXX:-g++}" "${flags[@]}" resident.cpp -l:libcrypto.so.3 -o resident
"${CXX:-g++}" -std=c++20 -O2 -I"$repo" "$p/cases.cpp" -o cases
"${CXX:-g++}" -std=c++20 -O2 "$repo/bench/frontier/expand.cpp" -o expand
./cases >roots
head -1800 roots >seed
cp seed live.tsv
./expand <seed | split -l 256 -a 4 -d - batch.
coproc ENGINE { exec ./resident updated seed live.tsv 2>resident.log; }
pid=$ENGINE_PID
input=${ENGINE[1]}
output=${ENGINE[0]}
echo 'turn,wall_s,cpu_s,maxrss_kib,verified,joins,paths,seen,idle_rss_kib'
repeat=()
for ((i=0;i<10;++i));do repeat+=(/dev/null);done
for part in /dev/null batch.* "${repeat[@]}";do
    cat "$part" >>live.tsv
    echo trees >&"$input"
    read -r result <&"$output"
    idle=$(awk '$1=="VmRSS:"{print $2}' "/proc/$pid/status")
    ./reference trees rebuilt seed <live.tsv 2>reference.log
    diff -qr --exclude=lift.memo rebuilt updated >&2
    echo "$result,$idle"
done
exec {input}>&-
wait "$pid"
pid=
