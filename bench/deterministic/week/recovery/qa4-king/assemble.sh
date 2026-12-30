#!/usr/bin/env bash
# Assemble after 6.Kd1, then replay the two full opening histories separately.
set -euo pipefail
export LC_ALL=C
unset WDL JOIN_SELECT JOIN_COUNTER JOIN_SKIP JOIN_LOG_SKIP JOIN_REOPEN JOIN_MATERIAL
umask 077
[[ $# == 2 ]] || { echo 'usage: assemble.sh BIN NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2";cd "$2"
bash "$d/replay.sh" "$w"
key=$(cat "$d/root")
other=xc2c4b8c6d1a4d7d5c4d5d8d5a4c6b7c6g2g4c8g4e1d1
printf '%s\n' "$key" "$other" >roots
zstd -qdc "$d/../qa4-c6/proofs.zst" | awk -v p="${key}g4e2" '
    index($1,p)==1 && length($1)<=77 {print}
' >support
zstd -qdc "$d/proofs.zst" "$d/f4.zst" >>support
test "$(wc -l <support)" = 275
cut -f1 support >paths
cat "$d/f4.open" >>paths
mkdir leaves
awk '{print $1,1}' "$d/f4.open" >leaves/manifest
for n in 1 2 3 4 5;do
    zstd -qdc "$d/endings/$n/1.zst" >"leaves/$n.dag"
done
echo "$key" |JOIN_SELECT=1 /usr/bin/time -f '%e\t%M' -o merge.time "$w/join" --forest "$key" paths support final leaves/manifest leaves >table
cat table
awk -v k="$key" 'NF!=3||$1!=k||$2!=1||$3!=0{exit 1}END{if(NR!=1)exit 1}' table
test -s final/1.dag
ln final/{1,2}.dag
awk '{print $1,1}' roots >final/manifest
for tool in verify-dag verify-dag-bits;do
    /usr/bin/time -f '%e\t%M' -o "$tool.time" "$w/$tool" final <final/manifest >"$tool.tsv"
    awk 'NF!=6||$2!=1{exit 1}END{if(NR!=2)exit 1}' "$tool.tsv"
    cut -f1 "$tool.tsv" |cmp - roots
    cat "$tool.tsv"
done
cmp verify-dag{,-bits}.tsv
touch COMPLETE
