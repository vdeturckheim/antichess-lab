#!/usr/bin/env bash
# Optional lift wrapper for one private adaptive worker. Only the worker writes.
set -euo pipefail
if [[ $1 == "$PWD/trees" && -s latest.tsv && -d incoming ]]; then
  shopt -s nullglob
  candidates=(incoming/x*.json)
  if (( ${#candidates[@]} ));then
    # Only accept registered, unresolved paths. lift.base checks every file.
    while IFS= read -r key;do
      [[ $key =~ ^x[a-h1-8nrbqk]+$ && ! -e $1/$key.json ]] || continue
      mv -n "incoming/$key.json" "$1/$key.json"
    done < <(printf '%s\n' "${candidates[@]}" | awk -F'\t' '
      NR==FNR{sub(/^incoming\//,"");sub(/\.json$/,"");a[$0]=1;next}
      ($1 in a)&&$2==0{print $1}' - latest.tsv)
  fi
fi
if [[ ${2:-} == --stage-only ]];then exit 0;fi
exec ./lift.base "$@"
