#!/usr/bin/env bash
# Single writer, called from the ranking stage of adaptive.sh.
set -euo pipefail
wave=$2
if [[ -s policy.offset ]];then read -r OFFSET <policy.offset;fi
dir=methods
mkdir -p "$dir"
if [[ $5 == */children.tsv && ! -e $dir/$wave ]];then
  now=$(date +%s)
  if [[ -s $dir/current ]];then
    read -r last arm start <"$dir/current"
    if [[ $last -lt $wave && -f waves/$last/complete && -s $dir/open ]];then
      # Credit only previously open exact FENs, counted once. Cost includes
      # service contention, graph lift, checkpoints and deliberate sleep.
      awk -F'\t' -v w="$last" -v arm="$arm" -v sec="$((now-start))" -v width="$1" '
        FILENAME==ARGV[1]{open[$1]=1;next}
        $2!=0 && ($1 in open) && !seen[$7]++ {
          n++; if($6~/trees-joined\//)joined++
          if(length($1)<=width+4)near++
          if(length($1)<=width)seed++
        }
        END{if(sec>0)print w,arm,sec,n+0,joined+0,near+0,seed+0}' "$dir/open" latest.tsv >>"$dir/rewards"
    fi
  fi
  touch "$dir/rewards"
  # Rolling optimistic allocation by four-wave budget class. Each policy
  # gets an initial pass per class, and a deterministic exploration floor.
  arm=$(tail -96 "$dir/rewards" | awk -v wave="$wave" -v offset="${OFFSET:-0}" '
    $1%4==wave%4{n[$2]++;cost[$2]+=$3;gain[$2]+=$4*0.02+$5+10*$6+100*$7;total++}
    END{
      best=-1
      for(i=0;i<4;i++){
        j=(i+offset+int(wave/4))%4
        s=n[j]?log(1+60*gain[j]/cost[j])+sqrt(2*log(1+total)/n[j]):1e6
        if(s>best){best=s;pick=j}
      }
      if(int(wave/4)%6==0)pick=(int(wave/24)+offset)%4
      print pick+0
    }')
  awk -F'\t' '!$2{print $1}' latest.tsv >"$dir/open.tmp"
  mv "$dir/open.tmp" "$dir/open"
  echo "$wave $arm $now" >"$dir/$wave.tmp"
  mv "$dir/$wave.tmp" "$dir/$wave"
  cp "$dir/$wave" "$dir/current"
fi
if [[ ! -s $dir/$wave ]];then exec ../rank "$@";fi
read -r _ arm _ <"$dir/$wave"
# The d6 loop uses this exact four-wave budget cycle. Fill a single
# preallocated GPU arena. Existing split files are never changed.
if [[ $5 == */todo.tsv && $1 == 21 && $3 == 120 && -f fill-arena &&
      ${RESIDENT_SLOTS:-0} == 1800000000 ]];then
  budgets=(10000000 4000000 7000000 15000000)
  rows=$((RESIDENT_SLOTS / budgets[wave%4]))
  set -- "$1" "$2" "$rows" "$4" "$5" "$6"
fi
rank_policy(){
case $arm in
  0) exec ../rank "$@";;
  1) exec ./attack "$@";;
  2) PRESSURE=1 exec ./attack "$@";;
  3) CLOSURE=1 exec ./attack "$@";;
  *) exit 2;;
esac
}
if [[ $5 == */todo.tsv && -x ./refill && ! -e refill.stop ]];then
  rank_policy "$@" | ./refill "$1" "$wave" "$5" 2>>methods/refills
else
  rank_policy "$@"
fi
