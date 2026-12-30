#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2"
cd "$2"
bash "$p/../../routes/test-deep.sh" "$w"
"$w/check" --positions <"$p/boundary" >boundary.fen
"$w/check" --positions <"$p/requested" >positions
awk 'length($1)!=205{exit 1}END{if(NR!=39)exit 1}' boundary.fen
[[ $(wc -l <positions) == 98 ]]
zstd -qdc "$p/proofs.zst" >proofs
"$w/check" <proofs >sign
"$w/bits" <proofs |cmp - sign
awk 'FILENAME==ARGV[1]{a[$1]=$3;next}
    length($1)<=209 || !($1 in a) || $2!=(a[$1]=="b"?1:-1){exit 1}
    {n++;v+=$3}END{if(n!=7||v!=4071)exit 1}' positions sign
# Exercise an actual request beyond the previous GPU selection cutoff.
k=$(head -1 "$p/requested")
"$w/repair" fresh.db "$k" black 0 1 16 4102444800 trial
echo "$k"|cmp - trial/gaps
printf 'Verified %s long histories\n' "$(wc -l <sign)"
