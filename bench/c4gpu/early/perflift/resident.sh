#!/usr/bin/env bash
# No arguments runs a synthetic append, rollback and rejection test.
# Two arguments run the same protocol on earlier and later frozen snapshots.
set -euo pipefail
export LC_ALL=C OMP_THREAD_LIMIT=${OMP_THREAD_LIMIT:-1}
p=$(cd "$(dirname "$0")" && pwd)
repo=${REPO_ROOT:-$(cd "$p/../../../.." && pwd)}
if [[ $# == 2 ]];then
    first=$(realpath "$1")
    second=$(realpath "$2")
elif [[ $# != 0 ]];then exit 2;fi
tmp=$(mktemp -d)
pid=
cleanup(){
    if [[ -n $pid ]];then kill "$pid" 2>/dev/null || true;fi
    rm -rf "$tmp"
}
trap cleanup EXIT
cd "$tmp"
mkdir treesA treesB single.out resident.out
patch -s -o resident.cpp "$p/lift-fast.cpp" "$p/resident.patch"
if [[ ${INCREMENTAL:-0} == 1 || ${HOT:-0} == 1 ]];then
    patch -s "$tmp/resident.cpp" "$p/incremental.patch"
fi
flags=(-std=c++20 -O3 -fopenmp -I"$repo" -I"$p/.." -DLIFT_MAPPED -DLIFT_MEMO)
if [[ ${HOT:-0} == 1 ]];then
    patch -s resident.cpp "$p/hot.patch"
    extra=(-DREUSE_PREFIX)
else
    extra=()
fi
if [[ $(uname -m) == aarch64 ]];then flags+=(-mcpu=native);fi
if [[ ${SANITIZE:-0} == 1 ]];then
    flags+=(-O1 -g -fsanitize=address,undefined -fno-sanitize-recover=all -fno-omit-frame-pointer)
fi
"${CXX:-g++}" "${flags[@]}" "$p/lift-fast.cpp" -l:libcrypto.so.3 -o single
"${CXX:-g++}" "${flags[@]}" "${extra[@]}" resident.cpp -l:libcrypto.so.3 -o resident
"${CXX:-g++}" -std=c++20 -O2 "$repo/tests/replay.cpp" -o replay
if [[ $# == 2 ]];then
    cmp "$first/seed" "$second/seed"
    cp "$first"/{seed,all.tsv} .
    cp "$second/all.tsv" latest.tsv
    cp "$first/trees/certificates.tsv" treesA/
    cp "$second/trees/certificates.tsv" treesB/
    head -c "$(stat -c '%s' all.tsv)" latest.tsv | cmp all.tsv -
    head -n "$(( $(wc -l <all.tsv) + 2400 ))" latest.tsv >append.tsv
else
    printf 'x\t8/8/8/8/8/1rr5/1K6/8 w - - 0 1\n' >seed
    cat seed seed >all.tsv
    sed 's/^x/xa/' seed >>all.tsv
    cp all.tsv append.tsv
    printf 'xb2b3\t8/8/8/8/8/1Kr5/8/8 b - - 0 1\n' >>append.tsv
    printf 'xb2b3c3b3\t8/8/8/8/8/1r6/8/8 w - - 0 2\n' >>append.tsv
    cp append.tsv latest.tsv
    printf 'xb2c3\t8/8/8/8/8/1rK5/8/8 b - - 0 1\n' >>latest.tsv
    printf 'xb2c3b3c3\t8/8/8/8/8/2r5/8/8 w - - 0 2\n' >>latest.tsv
    : >treesA/certificates.tsv
    printf '%s\t{"outcome":"win","children":[]}\n' xb2b3c3b3 xb2c3b3c3 >treesB/certificates.tsv
fi
sha256sum seed all.tsv append.tsv latest.tsv trees{A,B}/certificates.tsv >&2
coproc ENGINE { exec ./resident joined seed live.tsv 2>resident.log; }
pid=$ENGINE_PID
input=${ENGINE[1]}
output=${ENGINE[0]}
echo 'method,source,graph,turn,wall_s,cpu_s,maxrss_kib,verified,joins,paths,seen,idle_rss_kib'
turn=0
for event in A:all B:all B:append A:append B:latest A:latest B:latest;do
    ((++turn))
    src=${event%:*}
    graph=${event#*:}
    cp "$graph.tsv" live.tsv
    if ((turn%2));then order='single resident';else order='resident single';fi
    for method in $order;do
        mv -T "$method.out" joined
        if [[ $method == resident ]];then
            echo "trees$src" >&"$input"
            read -r result <&"$output" || { tail -10 resident.log >&2;exit 1; }
            idle=$(awk '$1=="VmRSS:"{print $2}' "/proc/$pid/status")
        else
            idle=0
            /usr/bin/time -f '%e %U %S %M' -o time ./single "trees$src" joined seed <live.tsv 2>log
            result=$(awk -v step="$turn" 'NR==1{wall=$1;cpu=$2+$3;rss=$4}
                  /^verified /{print step","wall","cpu","rss","$2","$4","$6","$10}' time log)
        fi
        mv -T joined "$method.out"
        echo "$method,$src,$graph,$result,$idle"
    done
    diff -qr --exclude=lift.memo single.out resident.out >&2
    # Old files can remain in joined after a result changes. The current
    # status file determines which joins are live, once per canonical path.
    awk -F'\t' '$6=="joined/"$1".json"{print $1"\t"$2"\t"$7}' resident.out/status.tsv >joins
    count=0
    while IFS=$'\t' read -r path sign fen;do
        answer=$(./replay "$fen" "resident.out/$path.json")
        case "$sign,${answer%%,*}" in 1,win|-1,loss) ;; *) exit 1;; esac
        ((++count))
    done <joins
    [[ $count == "$(awk '/^verified /{print $4}' log)" ]]
    echo "Turn $turn replayed $count joins" >&2
done
# A rewritten prefix must stop the session. Never reuse its partial output.
sed -i '1s/^x/xx/' live.tsv
echo treesA >&"$input"
if read -r result <&"$output";then exit 1;fi
if wait "$pid";then exit 1;else rc=$?;fi
pid=
[[ $rc == 2 ]]
grep -q 'changed graph prefix' resident.log
if [[ $# == 0 ]];then
    mkdir corrupted
    sed 's/win/loss/' treesB/certificates.tsv >corrupted/certificates.tsv
    if printf 'treesB\ncorrupted\n' | ./resident final seed latest.tsv >done 2>error;then exit 1;fi
    test "$(wc -l <done)" = 1
    grep -q 'wrong terminal result' error
fi
echo 'Resident differential, replay and rejection checks passed.' >&2
