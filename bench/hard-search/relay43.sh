#!/usr/bin/env bash
# Replay compact fragments from independent work on the final Ba3 gaps.
set -euo pipefail
s=bench/hard-search
d=build/connected-relay43
mkdir -p "$d"
for packed in "$s"/proofs/relay43/*.gz;do
  name=${packed##*/}
  i=${name%%.*}
  file=$d/${name%.gz}
  read -r row line < <(sed -n "${i}p" "$s/stageb43u.lines")
  read -r -a path <<<"$line"
  fen=$(build/paths fen "$(sed -n "${row}p" tests/harder.fen)" "${path[@]}")
  gzip -dc "$packed" >"$file"
  if [[ $file == *.dag ]];then
    build/check-dag "$fen" "$file" >"$d/$i.replay"
  else
    build/replay "$fen" "$file" >"$d/$i.replay"
  fi
  grep '^win,' "$d/$i.replay"
  echo "$file $line" >"$d/$i.row"
done
