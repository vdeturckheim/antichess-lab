#!/usr/bin/env bash
# Run from lane/share on all four ranks with matching epochs and private RDMA HOSTS.
set -euo pipefail
umask 077
ulimit -c 0
rank=$1 start=$2 end=$3
[[ $rank =~ ^[0-3]$ && $start =~ ^[0-9]+$ && $end =~ ^[0-9]+$ && -n $HOSTS ]]
exec 8>share.lock
flock -n 8
round(){
  for attempt in {1..15};do
    (( $(awk '/MemAvailable/{print $2}' /proc/meminfo)>40000000 )) && break
    sleep 1
  done
  (( $(awk '/MemAvailable/{print $2}' /proc/meminfo)>40000000 ))
  (( $(df -Pk . | awk 'END{print $4}')>30000000 ))
  # A private, append-only source. Ignore an incomplete final journal record.
  cp ../all.tsv positions
  ./build positions ../trees/certificates.tsv
  work=$(mktemp -d round.XXXXXXXX)
  # lift truncates and refills todo.tsv. Reject empty or changing snapshots.
  ready=0
  for attempt in {1..10};do
    before=$(stat -c '%s %y' ../trees-joined/todo.tsv)
    cp ../trees-joined/todo.tsv "$work/targets"
    if [[ -s $work/targets && $before == "$(stat -c '%s %y' ../trees-joined/todo.tsv)" &&
          $(tail -c1 "$work/targets"|wc -l) == 1 ]];then
      ready=1
      break
    fi
    sleep 1
  done
  ((ready))
  ln -s ../index.bin "$work/index.bin"
  cd "$work"
  timeout 180 ../exchange "$rank" "$port" ../../trees/certificates.tsv
  cat peer?
  # Only complete proof JSON already replayed by exchange can enter the queue.
  mkdir stage
  awk -F'\t' '
    NF!=4 || $1!~/^x[a-h1-8nrbqk]+$/ || length($1)>216 || ($2!=1&&$2!=-1){exit 1}
    ($1 in signs) && signs[$1]!=$2{exit 1}
    {signs[$1]=$2;if(!($1 in sizes)||length($4)<sizes[$1]){
       sizes[$1]=length($4);f="stage/"$1".json";print $4>f;close(f)
    }}
    END{print length(signs),"checked candidates"}' hits?
  # Publish complete files atomically. A queued copy may already exist.
  if [[ -x ../boundary ]];then
    ln -sf ../trees/certificates.tsv ../certificates.tsv.next
    mv -Tf ../certificates.tsv.next ../certificates.tsv
    # Resolve relative to the index directory. Use full replay before publication.
    ../boundary .. "$(readlink -f ../../archive)" 3 <targets >found
    awk -F'\t' '{f="stage/"$1".json";print $2>f;close(f)}' found
    rm found
  fi
  shopt -s nullglob
  for candidate in stage/*.json;do
    target=../../incoming/${candidate##*/}
    if ln "$candidate" "$target" 2>/dev/null || [[ -s $target ]];then
      rm "$candidate"
    else
      return 1
    fi
  done
  # Keep counters, retain source proofs in the worker journal.
  rm -f hits{0,1,2,3} targets
}
for ((i=0,t=start;t+300<end;i++,t+=600));do
  [[ ! -e STOP ]] || break
  wait_for=$((t-$(date +%s)))
  if ((wait_for>0));then sleep "$wait_for";fi
  [[ ! -e STOP ]] || break
  (( $(date +%s)<t+60 )) || continue
  port=$((38400+i))
  echo "round $i $(date +%s)"
  set +e
  (set -e;round)
  status=$?
  set -e
  echo "status $status"
done
