#!/usr/bin/env bash
# GPU pass on already attempted unsolved CPU paths. Use the existing
# socket only. Output goes into a new private directory for later replay.
set -euo pipefail
umask 077
export LC_ALL=C
unset FRONTIER_TT
b=$(realpath "$1")
worker=$(realpath "$2")
source=$(realpath "$3")
out=$(realpath -m "$4")
budget=${SLOTS:-12000000}
policy=${POLICY:-material128}
[[ $budget =~ ^[1-9][0-9]{0,8}$ && $policy =~ ^(bands|counter|negamax|material)(128|256)$ ]]
[[ -S "$worker/.frontier/socket" && -x $worker/request ]]
mkdir -- "$out"
cd "$out"
case "$out" in *[[:space:]]*)exit 2;;esac
cap=$((1800000000/budget))
if ((cap>480));then cap=480;fi
cp "$source/base.tsv" prior
: >attempted
for ((i=1; ;++i));do
    dir=$source/step.$i
    [[ -e $dir/COMPLETE ]] || break
    if [[ -f $dir/records.sha256 ]];then (cd "$dir";sha256sum --quiet -c records.sha256);fi
    cat "$dir/fresh" >>prior
    cat "$dir/tasks.txt" >>attempted
done
"$b/frontier" "$source/roots" prior "$source/hints.tsv" >plan
awk -F'\t' -v cap="$cap" '
    FILENAME==ARGV[1]{fen[$1]=$2;next}
    FILENAME==ARGV[2]{tried[$1];next}
    $1 in tried && n<cap && !used[fen[$1]]++{print $1;n++}
' "$source/positions.tsv" attempted plan >keys
[[ -s keys ]] || { echo "no unresolved attempts";exit 0; }
"$b/check" --positions <keys >tasks
if [[ ${SHARED:-0} == 1 ]];then export FRONTIER_TT=1;fi
(cd "$worker"; PROOFS="$out" SCORES="$out/scores" ./request "$budget" 0 "$policy" "$out")
[[ $(wc -l <tasks) == "$(wc -l <scores)" ]]
tail -1 out |cut -d, -f1-8
shopt -s nullglob
: >proofs.tsv
: >excluded
for f in *.json;do
    printf '%s\t' "${f%.json}" >candidate
    cat "$f" >>candidate
    if "$b/check" <candidate >sign 2>>diagnostics;then
        awk -v k="${f%.json}" -v v="$(cut -f2 sign)" '$1==k&&$5==v{n++}END{exit n!=1}' scores
        cat candidate >>proofs.tsv
    else
        echo "${f%.json}" >>excluded
    fi
done
: >gains
if [[ -s proofs.tsv ]];then
    "$b/graft" proofs.tsv "$source/positions.tsv" >gains
    "$b/check" <gains >verified
fi
wc -l keys proofs.tsv gains excluded
touch COMPLETE
