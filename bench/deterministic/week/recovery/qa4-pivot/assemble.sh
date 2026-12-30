#!/usr/bin/env bash
# Transfer a Black win to its twin and recheck both before composing.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo 'usage: assemble.sh WEEK_BIN INPUT_TSV NEW_DIRECTORY' >&2;exit 1; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
input=$(realpath "$2")
bash "$d/replay.sh" "$w" "$3"
cd "$3"
for arm in a4c6b7c6 a4a7c6a7 a4a7a8a7;do
  paste - - <"$arm.open"
done >twins
awk '$1~/g2g4$/{print $1 "d5a2a1a2c8g4a2a7", $2 "d5a2a1a2c8g4a2a7"}' twins >deep
cat twins deep >allowed
awk 'FILENAME==ARGV[1]{copy[$1]=$2;next}
  !($1 in copy) || seen[$1]++ {exit 1}
  {print; print copy[$1] substr($0,length($1)+1)}' allowed "$input" >extra
if [[ -s extra ]];then
  "$w/check" <extra >extra.sign
  "$w/bits" <extra |cmp - extra.sign
  awk '$2!=1{exit 1}' extra.sign
fi
cat *.parents >targets
awk '{for(i=37;i<length;i+=4)print substr($1,1,i)}' forced >>targets
cat all extra >supplied
"$w/combine" targets supplied >result
if [[ -s result ]];then
  "$w/check" <result >result.sign
  "$w/bits" <result |cmp - result.sign
  awk '$2!=(length($1)%8==1?-1:1){exit 1}' result.sign
fi
awk '$1=="xc2c4b8c6d1a4"' result >qa4.tsv
if [[ -s qa4.tsv ]];then
  grep '^xc2c4b8c6d1a4[[:space:]]' result.sign
else
  echo 'OPEN'
fi
