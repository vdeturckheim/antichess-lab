#!/usr/bin/env bash
# Compose independently verified Black strategies. Run after beasley.sh.
set -euo pipefail
export LC_ALL=C
bench/hard-search/beasley-select.sh
fen=$(sed -n 6p tests/harder.fen)
d=build/beasley
mkdir -p "$d"
echo 'prefix,status,expanded,positions,choices,height,quiet' >"$d/verified.csv"
: >"$d/choices.uci"
compose() {
  local name p
  name="$d/$(IFS=-;echo "$*")"
  p=$(build/paths fen "$fen" "$@")
  awk -v k="$*" '{
    path=substr($0,length($1)+2)
    if(path==k||index(path,k" ")==1){
      if($1=="?")exit 1
      print $1,substr(path,length(k)+2)
    }
  }' build/ash.plan >"$name.plan"
  build/join-dag "$p" <"$name.plan" >"$name.dag"
  printf '%s,' "$*" >>"$d/verified.csv"
  build/check-dag "$p" "$name.dag" >>"$d/verified.csv"
  cat "$name.dag" >>"$d/choices.uci"
}
siblings() {
  local except=$1 key
  shift
  while read -r key;do
    if [[ $key != "$except" ]];then compose "$@" "$key";fi
  done < <(build/paths moves "$fen" "$@")
}
while read -r key;do
  if ! awk -v k="$key" '$3==k{found=1}END{exit !found}' build/ash.todo;then
    compose g8h6 "$key"
  fi
done < <(build/paths moves "$fen" g8h6)
# Independent certificates for complete siblings of the outstanding c3 line.
siblings d1a4 g8h6 c2c3 b8a6
siblings a4b4 g8h6 c2c3 b8a6 d1a4 a6b4
siblings b4b6 g8h6 c2c3 b8a6 d1a4 a6b4 a4b4 b7b6
siblings f2f3 g8h6 c2c3 b8a6 d1a4 a6b4 a4b4 b7b6 b4b6 c7b6
siblings h3h4 g8h6 c2c3 b8a6 d1a4 a6b4 a4b4 b7b6 b4b6 c7b6 f2f3 e7e6
compose g8h6 f2f3 e7e6 b2b4 f8b4 g2g4
gzip -nc9 "$d/choices.uci" >"$d/choices.uci.gz"
cat "$d/verified.csv"
