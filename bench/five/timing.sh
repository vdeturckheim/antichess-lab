#!/usr/bin/env bash
set -euo pipefail
echo material,implementation,trial,edges,build_s,solve_s,verify_s,wall_s,maxrss_kib,sha256
for f in build/matched/*.log build/comparison/*.log;do
  base=${f%.log}
  name=${base##*/}
  IFS=- read -r mat trial mode <<<"$name"
  if [[ -z $mode ]];then mode=$trial;trial=0;fi
  wall=,
  if [[ -e $base.wall ]];then wall=$(tr ' ' , <"$base.wall");fi
  hash=$(cat "$base.hash")
  cmp "$base.hash" "build/comparison/$mat-five.hash"
  cmp "$base.csv" "build/comparison/$mat-five.csv"
  awk -v mode="$mode" -v trial="$trial" -v wall="$wall" -v hash="$hash" '
    BEGIN{OFS=","}
    {for(i=2;i<=NF;i++){split($i,p,"=");v[p[1]]=p[2]}
    print $1,mode,trial,v["edges"],v["build_s"],v[mode=="cpu"?"cpu_s":"gpu_s"],v["cpu_verify_s"],wall,hash}' "$f"
done
