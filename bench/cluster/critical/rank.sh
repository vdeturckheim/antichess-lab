#!/usr/bin/env bash
set -euo pipefail
if [[ $5 == */todo.tsv ]];then export CASCADE_STATUS=latest.tsv;fi
if [[ ! -s shared.owner ]] || (( $2 % 4 == 0 ));then
  exec ./selector "$@"
fi
# Give each bishop worker a distinct common destination, with periodic
# unrestricted waves to preserve alternatives and recovery from a slow peer.
owner=$(cat shared.owner)
[[ $owner == a3 || $owner == c1 ]]
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
awk -F'\t' -v owner="$owner" -v dir="$tmp" '
  substr($1,42,8)~/^g7(a1a3a1|c3a3c3)$/ &&
  substr($1,54,4)~/^(a1|c3)(a3|c1)$/ {
      if(substr($1,56,2)==owner)print > (dir"/shared")
      next
  }
  {print > (dir"/other")}' "$5"
if [[ ! -s $tmp/shared || ! -s $tmp/other ]];then
  ./selector "$@"
  exit
fi
./selector "$1" "$2" "$((($3+4)/5))" "$4" "$tmp/shared" "${@:6}" >"$tmp/picks"
./selector "$1" "$2" "$3" "$4" "$tmp/other" "${@:6}" >>"$tmp/picks"
awk -F'\t' -v n="$3" '!seen[$2]++&&n>0{print;--n}' "$tmp/picks"
