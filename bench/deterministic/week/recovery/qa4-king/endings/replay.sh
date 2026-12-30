#!/usr/bin/env bash
# Verify a compact endgame proof, then derive and verify a new earlier root.
set -euo pipefail
export LC_ALL=C
unset WDL JOIN_SELECT JOIN_COUNTER JOIN_SKIP JOIN_LOG_SKIP JOIN_REOPEN JOIN_MATERIAL
umask 077
[[ $# == 3 && $3 =~ ^[1-5]$ ]] || { echo 'usage: replay.sh BIN NEW_DIR INDEX' >&2;exit 2; }
w=$(realpath "$1")
d=$(cd "$(dirname "$0")" && pwd)
n=$3
s=$d/$n
[[ -s $s/parent.tsv ]]
mkdir "$2";cd "$2"
bash "$d/../replay.sh" "$w"
sed -n "${n}p" "$d/../f4.open" >key
cmp key <(cut -f1 "$s/request.tsv")
zstd -qdc "$d/../f4.zst" >support
cut -f1 support >paths
replay(){
    local where=$1 ref=$2
    "$w/verify-dag" "$where" <"$where/manifest" >"$where/sign"
    "$w/verify-dag-bits" "$where" <"$where/manifest" |cmp - "$where/sign"
    cmp "$ref" "$where/sign"
    awk 'NF!=6||$2!=1{exit 1}END{if(NR!=1)exit 1}' "$where/sign"
}
mkdir leaf
awk '{print $1,1}' key >leaf/manifest
zstd -qdc "$s/1.zst" >leaf/1.dag
replay leaf "$s/sign"
# Targets 4 and 5 share the 16.Bf3 prefix, so compose each only to move 17.
len=125
if ((n>=4));then len=133;fi
root=$(cut -c1-"$len" key)
echo "$root" |JOIN_SELECT=1 "$w/join" --forest "$root" paths support parent leaf/manifest leaf >table
awk '$2!=1||$3!=0{exit 1}END{if(NR!=1)exit 1}' table
mv table parent/manifest
replay parent "$s/parent.tsv"
cat leaf/sign parent/sign
touch COMPLETE
