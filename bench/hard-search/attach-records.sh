#!/usr/bin/env bash
set -euo pipefail
{
  echo 'packet,branch,id,calls,verified_nodes,relative_prefix'
  for tag in a b;do
    for move in c1a3 d2d3;do
      d=build/connected-$tag-$move
      while IFS=, read -r i calls cost path;do
        if ((cost>0));then test "$(cat "$d/$i.replay")" = "win,$cost";fi
        echo "$tag,$move,$i,$calls,$cost,$path"
      done <"$d/data"
    done
  done
} >build/attach.csv
{
  echo 'packet,branch,input_states,gaps,final_states,peak_rss_kib,seconds'
  for tag in a b;do
    for move in c1a3 d2d3;do
      d=build/connected-$tag-$move
      echo "$tag,$move,$(awk -F, '$1=="initial"{print $2","$3}' "$d/status"),$(awk -F, '$1=="final"{print $2}' "$d/status"),$(cat "$d/time")"
    done
  done
} >build/attach-summary.csv
