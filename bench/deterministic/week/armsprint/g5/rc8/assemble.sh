#!/usr/bin/env bash
# Check whether additional White proofs can now refute 15...Rd8.
set -euo pipefail
export LC_ALL=C
[[ $# -ge 3 && $(($#%2)) == 1 ]] || {
    echo 'usage: assemble.sh WHITE_BIN REPLAY_DIR NEW_DIR [MANIFEST DAG_DIR]...' >&2
    exit 2
}
d=$(cd "$(dirname "$0")" && pwd)
v=$(realpath -e "$1")
r=$(realpath -e "$2")
extra=()
for f in "${@:4}"; do extra+=("$(realpath -e "$f")");done
mkdir -- "$3"
cd "$3"
cmp "$r/checked" "$d/white.sign"
k=$(awk '$1=="Rxb1"{print $2}' "$d/parents")
[[ ${#k} == 141 ]]
printf '%s\n' "${k}e8e7a1b1" >hints
root=${k:0:121}
head -2 "$r/manifest" >base
awk -v k="$k" 'index($1,k)==1' "$r/json" >white
unset JOIN_SELECT JOIN_COUNTER JOIN_SKIP JOIN_REOPEN WDL_PIECES
printf '%s\n' "$root" |"$v/join" --forest "$root" hints white out base "$r/dag" "${extra[@]}" >coverage
cat coverage
if awk '$2!=1{exit 1}' coverage;then
    "$v/verify" out <coverage >verified
    "${WHITE_BITS:-$v/verifybits}" out <coverage |cmp - verified
    cat verified
elif [[ $# == 3 ]];then
    awk '$2!=0||$3!=11{exit 1}' coverage
fi
