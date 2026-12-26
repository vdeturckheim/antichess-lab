#!/usr/bin/env bash
# Paired test with and without a fixed snapshot. A worker runs both arms serially on one CPU.
# Alternate first arm. Distinct odd keys avoid identical permutation seeds.
set -euo pipefail
export LC_ALL=C
unset WHITE_POOL
s=bench/knight
d=build/knight
fen='6n1/P3k3/8/2P2p2/3K4/7N/6PR/5B2 w - f6 0 26'
read -ra cores <<<"${CORES:-0 1}"
limit=${PAIR_CAP:-62000000}
out="$d/paired-$limit"
if [[ ${PAIR_POOL:-0} == 1 ]];then
  out="$d/paired-pool-$limit"
  export WHITE_POOL="$d/pool4"
fi
if [[ ${1:-} == worker ]];then
  id=$2
  order=$3
  arms=(baseline bounded)
  if (( id%2==0 ));then arms=(bounded baseline);fi
  for method in "${arms[@]}";do
    f=$out/$id-$method
    if [[ -s $f.csv ]];then continue;fi
    start=$(date +%s%N)
    /usr/bin/time -f %M -o "$f.rss" taskset -c "${cores[slot]}" \
      "$d/only-$method" "$limit" 21 "$order" 1 1 1 "$f" \
      <<<"$fen" >"$f.out" 2>"$f.log"
    result=unresolved
    stats=0,0,0,0,0
    if [[ -s $f.out ]];then
      read -r path more <"$f.out"
      if [[ "$path" == "$f-1.dag" && ! $more ]] &&
          replay=$(taskset -c "${cores[slot]}" "$d/check" "$fen" "$path") &&
          [[ $replay == win,* ]];then
        result=verified
        stats=${replay#win,}
      else
        result=rejected
      fi
    fi
    elapsed=$(($(date +%s%N)-start))
    read -r tag expanded stored generated visits <"$f.log"
    [[ $tag == '#search' ]]
    cuts=$(awk '$1=="#cuts"{print $2}' "$f.log")
    echo "$id,$order,$method,$limit,$expanded,$stored,$generated,$visits,${cuts:-0},$result,$stats,$elapsed,$(cat "$f.rss")" >"$f.part"
    mv "$f.part" "$f.csv"
  done
  exit
fi
mkdir -p "$out"
for method in baseline bounded;do
  src="$s/harvest.cpp"
  if [[ $method == bounded ]];then src="$d/bounded.cpp";fi
  # Exclude the common harvesting phase on incomplete parents.
  sed '/std::vector<Plan> plans;/i\  return 0;' "$src" >"$d/only-$method.cpp"
  c++ -O3 -std=c++23 "${ARCH_FLAGS:--mcpu=native}" -I"$s" -Ibench/hard-search \
      "$d/only-$method.cpp" -o "$d/only-$method"
done
printf '%s\n' 9 117 593 823 43 211 317 461 701 937 1051 1201 1373 1543 1709 1873 \
   |awk '{print NR,$1}' >"$out/list"
xargs -r -P "${#cores[@]}" --process-slot-var=slot -L1 "$0" worker <"$out/list"
{
  echo 'pair,order,method,capacity,expanded,stored,generated,visits,cuts,status,nodes,positions,choices,height,quiet,elapsed_ns,peak_search_kib'
  while read -r id order;do cat "$out/$id-baseline.csv" "$out/$id-bounded.csv";done <"$out/list"
} >"$out/measurements.csv"
