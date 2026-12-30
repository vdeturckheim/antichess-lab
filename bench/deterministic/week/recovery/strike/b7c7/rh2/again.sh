#!/usr/bin/env bash
# Optional discovery rerun. Inputs are empty, except for opening histories.
set -euo pipefail
export LC_ALL=C QUIET=16 WDL_PIECES=0
unset D5_NO_SHARE JOIN_SELECT JOIN_COUNTER PREFIX_ABLATION
(($#==4)) || { echo "usage: again.sh BIN SPLIT EMIT NEW_DIR" >&2;exit 2; }
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
split=$(realpath "$2")
emit=$(realpath "$3")
mkdir "$4";cd "$4"
k=$(cut -f1 "$p/d4.sign")
g=${k}g5g4
moves(){ echo "$1" |"$w/check" --positions |"$w/expand"|cut -f1; }
take(){
    "$split" "$1" black "$2" 14 6 10 holes >trial 2>>search.log
    [[ ! -s holes && -s trial ]]
    "$w/check" <trial >report
    "$w/bits" <trial |cmp - report
    awk -v a="$1" 'NR!=1||$1!=a{exit 1}END{if(NR!=1)exit 1}' report
    cat trial >>trees
}
moves "$g" >children
while read -r s; do
    case "${s#$g}" in
        e2e3) continue ;;
        f8c5)
            moves "${s}g4g3" >grandchildren
            while read -r t;do
                if [[ ${t: -4} == e2e3 ]];then take "$t" 55200000
                else take "$t" 5500000; fi
            done <grandchildren ;;
        f8d8|f8e8) take "${s}g4g3" 55500000 ;;
        d4d5) take "$s" 55500000 ;;
        *) take "$s" 8600000 ;;
    esac
done <children
mkdir e
printf '%s\t1\n' "${g}e2e3g4g3" >e/manifest
"$emit" "${g}e2e3g4g3" 35000000 13 10 >e/1.dag
"$w/verify-dag" e <e/manifest >e/sign
"$w/verify-dag-bits" e <e/manifest |cmp - e/sign
"$w/join" "$k" e/manifest trees joined e/manifest e >gaps
[[ ! -s gaps ]]
printf '%s\t1\n' "$k" >manifest
"$w/verify-dag" joined <manifest >sign
"$w/verify-dag-bits" joined <manifest |cmp - sign
cmp "$p/d4.sign" sign
zstd -qdc "$p/d4.zst" |cmp - joined/1.dag
