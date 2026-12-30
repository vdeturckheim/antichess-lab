#!/usr/bin/env bash
# Only the scratch mini server uses a four-node certificate slice.
set -euo pipefail
export LC_ALL=C OMP_NUM_THREADS=2
unset FRONTIER_TT
here=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
b=$(realpath "$2")
test -x "$b/server.mini-overflow"
mkdir "$3"
cd "$3"
mkdir .frontier
cp "$b/request" .
"$b/server.mini-overflow" >server.log 2>&1 &
pid=$!
trap 'kill "$pid" 2>/dev/null || :; wait "$pid" || :' EXIT
for i in {1..120};do [[ ! -S .frontier/socket ]] || break;sleep .05;done
[[ -S .frontier/socket ]]
head -48 "$here/roots.tsv" >tasks
cut -f1 tasks |"$w/check" --positions |cmp - tasks
for run in first second;do
    mkdir "$run"
    PROOFS="$run" SCORES="$run/scores" ./request 240000 0 negamax128 .
    cp out "$run/out"
    [[ $(wc -l <"$run/scores") == 48 ]]
    : >"$run/json"
    while read -r k pn dn expanded result;do
        if [[ $result == 0 ]];then
            [[ ! -e $run/$k.json ]]
        else
            printf '%s\t' "$k" >>"$run/json"
            cat "$run/$k.json" >>"$run/json"
        fi
    done <"$run/scores"
    "$w/check" <"$run/json" >"$run/sign"
    "$w/bits" <"$run/json" |cmp - "$run/sign"
    awk '$5!=0{print $1"\t"$5}' "$run/scores" |cmp - <(cut -f1,2 "$run/sign")
    kill -0 "$pid"
    tail -1 "$run/out"
done
cmp first/sign second/sign
grep -q '^repacked root [1-9]' server.log
grep -q '^unresolved oversized root ' server.log
awk '/repacked/{n++} /oversized/{m++} END{print "repacked",n,"oversized",m}' server.log
