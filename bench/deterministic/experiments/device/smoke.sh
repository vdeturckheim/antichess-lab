#!/usr/bin/env bash
# Only the two bounded, disposable mini services are launched.
set -euo pipefail
umask 077
ulimit -c 0
here=$(realpath "$(dirname "$0")")
out=$(realpath "$1")
[[ -s $LEAF_INDEX && -d $LEAF_SHARDS && $LEAF_INDEX == /* && $LEAF_SHARDS == /* ]]
unset FRONTIER_TT LEAF_QUIET
export OMP_NUM_THREADS=2
work=$(mktemp -d "$out/smoke.XXXXXX")
cd "$work"
echo "Results in $work" >&2
mkdir .frontier
head -48 "$here/roots.tsv" >tasks
cut -f1 tasks | "$out/check" --positions | cmp tasks -
pid=
stop(){
  if [[ -n $pid ]]; then
    kill "$pid" 2>/dev/null || :
    wait "$pid" || :
    pid=
  fi
}
trap stop EXIT
echo 'round,mode,slots,threads,trial,policy,verified,service_ms,expanded,hits' >service.csv
for round in 0 1 2 3; do
  case $round in 0|3) mode=mini-baseline;; *) mode=mini;;esac
  for i in {1..120}; do
    if (( $(awk '/MemAvailable/{print $2}' /proc/meminfo)>52000000 )) &&
       (( $(nvidia-smi --query-gpu=utilization.gpu --format=csv,noheader,nounits)<5 ));then break; fi
    sleep .5
  done
  (( i < 120 )) || exit 1
  rm -f .frontier/socket
  nice -n15 "$out/$mode/server.$mode" >"$round.log" 2>&1 &
  pid=$!
  for i in {1..100};do [[ -S .frontier/socket ]] && break;sleep .02;done
  for spec in warm bands counter negamax material tt;do
    policy=$spec
    [[ $spec != warm ]] || policy=negamax
    if [[ $spec == tt ]]; then export FRONTIER_TT=1; policy=counter; fi
    dir=$round.$spec
    mkdir "$dir"
    PROOFS=$dir SCORES=$dir/scores "$out/$mode/request" 240000 0 "$policy"128 .
    unset FRONTIER_TT
    cp out "$dir/response"
    tail -1 out | cut -d, -f1-8|sed "s/^/$round,$mode-$spec,/" >>service.csv
    awk '$5!=0{print $1"\t"$5}' "$dir/scores" | LC_ALL=C sort >"$dir/expected"
    for cert in "$dir"/*.json; do
      [[ -s $cert ]]
      printf '%s\t' "$(basename "$cert" .json)"
      cat "$cert"
    done | "$out/check" | cut -f1,2 | LC_ALL=C sort >"$dir/checked"
    cmp "$dir/expected" "$dir/checked"
    if [[ $spec != tt ]]; then cmp "0.$spec/checked" "$dir/checked"; fi
  done
  stop
done
cat service.csv
