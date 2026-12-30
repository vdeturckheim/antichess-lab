#!/usr/bin/env bash
# Retain the audited tree boundary. Settle only the exact gaps that pass
# both independent DAG checkers, without unfolding or trusting search labels.
set -euo pipefail
export LC_ALL=C
unset WDL ANTICHESS_TRACE_MISSING
umask 077
[[ $# == 5 ]] || { echo 'usage: replay.sh BIN PILOT JOINT_SOURCE CUT NEW_DIR' >&2;exit 2; }
w=$(realpath "$1")
pilot=$(realpath "$2")
audit=$(realpath "$3/audit")
base=$(realpath "$4")
d=$(cd "$(dirname "$0")" && pwd)
[[ -f $base/COMPLETE ]]
mkdir "$5";cd "$5"
"$audit" "$base/support" "$base/gaps" >active
"$w/check" <"$base/support" >support.sign
"$w/bits" <"$base/support" |cmp - support.sign
sort "$base/gaps" >original
check(){
    local side=$1 ref=$2 n=0
    mkdir "$side"
    zstd -qdc "$d/$side.zst" >"$side/stream"
    while read -r key _;do
        ((++n))
        ln "$side/stream" "$side/$n.dag"
        printf '%s\t1\n' "$key"
    done <"$d/$ref" >"$side/manifest"
    for v in verify verifybits;do
        "$pilot/$side/$v" "$side" <"$side/manifest" >"$side/$v.sign"
        cmp "$side/$v.sign" "$d/$ref"
    done
}
check black wins
check white prior
# Every removed history must itself be a boundary key. No prefix matching.
cut -f1 black/verify.sign |sort >settled
comm -12 original settled |cmp - settled
"$w/check" --positions <settled >settled.positions
awk 'FILENAME==ARGV[1]{b[$1]=($3=="b"?1:-1);next}
    NF!=6||!($1 in b)||$2!=b[$1]||seen[$1]++{exit 1}
    END{if(length(seen)!=2)exit 1}' settled.positions black/verify.sign
awk 'NR!=1||$2!=-1{exit 1}END{if(NR!=1)exit 1}' white/verify.sign
comm -23 original settled >gaps
"$w/check" --positions <gaps >positions
awk -F '\t' '!seen[$2]++{print $1}' positions >queue
awk '{board[$2 FS $3 FS $4 FS $5]++;fen[$2 FS $3 FS $4 FS $5 FS $6 FS $7]++}
     END{print "OPEN",NR,length(board),length(fen)}' positions
# Drop the final choice. Both independently constructed rule engines must fail.
mkdir broken
head -n -1 black/stream >broken/1.dag
head -n1 black/manifest >broken/manifest
for v in verify verifybits;do
    if "$pilot/black/$v" broken <broken/manifest >"broken/$v.out" 2>"broken/$v.err";then
        echo 'Truncated proof accepted' >&2;exit 1
    fi
done
unset JOIN_COUNTER JOIN_SELECT
cut -c1-77 settled >parents
awk 'length($1)!=77 || $1!~/b2b3h8g8g2g3g8g3f2g3f8h6e1d2$/{exit 1}' parents
"$w/join" --forest xc2c4b8c6d2d4 active "$base/support" parent black/manifest black <parents >parent.manifest
awk '$2!=1||$3!=0{exit 1}END{if(NR!=2)exit 1}' parent.manifest
for v in verify verifybits;do
    "$pilot/black/$v" parent <parent.manifest >"parent/$v.sign"
done
cmp parent/verify.sign parent/verifybits.sign
cmp parent/verify.sign "$d/parents.tsv"
touch COMPLETE
