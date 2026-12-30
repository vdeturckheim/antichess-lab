#!/usr/bin/env bash
# Propagate signed outcomes through both routes. Accept extra exact subtrees
# or edited proof sizes only after two replays at the actual prefix.
set -euo pipefail
export LC_ALL=C
umask 077
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
out=$(realpath -m "$2")
shift 2
mkdir "$out"
root=xc2c4b8c6d1c2f7f5c2f5b7b5f5b5
pawn=${root}d7d6b5c6
knight=${root}c6b4b5d7b4a2a1a2
base=${pawn}d6d5c4d5d8d5
dual(){
    : >"$1.sign"
    if [[ ! -s $1 ]];then return;fi
    "$w/check" <"$1" >"$1.sign"
    "$w/bits" <"$1" |cmp - "$1.sign"
}
inputs=("$p/bd7.gz")
for f in "$@";do inputs+=("$(realpath "$f")");done
cd "$out"
: >source
: >signed
: >searched
(cd "$p/data" && sha256sum --quiet -c SHA256SUMS)
for d in "$p"/data/[0-9]*;do
    gzip -dc "$d/keys.gz" >keys
    sort -cu keys
    "$w/check" --positions <keys >/dev/null
    zstd -dcq "$d/trees.zst" >batch
    dual batch
    awk 'FILENAME==ARGV[1]{ok[$1];next}!($1 in ok){exit 1}' keys batch.sign
    cat batch >>source
    cat batch.sign >>signed
    cat keys >>searched
    printf '%s\t%s\t%s\n' "${d##*/}" "$(wc -l <keys)" "$(wc -l <batch)" >>runs
done
for f in "${inputs[@]}";do
    [[ -s $f ]]
    gzip -dc -- "$f" >extra
    [[ -s extra && $(tail -c1 extra |wc -l) == 1 ]]
    dual extra
    cat extra >>source
    cat extra.sign >>signed
    cut -f1 extra >>searched
done
awk 'FILENAME==ARGV[1]{
    if($1 in s && s[$1]!=$2)exit 1
    s[$1]=$2
    if(!($1 in n)||$3<n[$1]){n[$1]=$3;r[$1]=FNR}
    next
}
r[$1]==FNR' signed source >unique
# Stop propagation at the two selected campaign targets.
# No missing sibling or proof number can be used to fill a reply.
awk -v a="$pawn" -v b="$knight" '{
    if(index($1,a)==1)root=a
    else if(index($1,b)==1)root=b
    else exit 1
    k=$1
    while(length(k)>length(root)){
        k=substr(k,1,length(k)-(k~/[1-8]$/?4:5))
        print k
    }
}' searched|sort -u >parents
"$w/combine" parents unique >derived
dual derived
cat unique derived |awk '!done[$1]++' >all
dual all
# Emit one row per legal response even if it has never been searched.
printf '%s\n' "$pawn" "$knight" "${pawn}d6d5" "$base" \
    "$base"{c6e8,c6c7} "$base"{c6e8,c6c7}{d5a2,d5d2,d5g2} \
    "$base"{c6e8,c6c7}d5a2a1a2 "$base"c6e8d5d2e1d2 \
    "$base"c6c7d5a2a1a2a8b8c7a7b8b2a2b2c8h3g2h3 >decisions
"$w/check" --positions <decisions >positions
"$w/expand" <positions |cut -f1 |sort -u >children
awk 'BEGIN{OFS="\t"}
    FILENAME==ARGV[1]{s[$1]=$2;n[$1]=$3;next}
    {k=$1;p=substr(k,1,length(k)-4)
     print p,substr(k,length(p)+1),k,(k in s?s[k]:"?"),n[k]+0}' all.sign children >detail
awk 'BEGIN{OFS="\t";print "history","turn","legal","black","white","open"}
    FILENAME==ARGV[1]{n[$1]++;if($4==1)win[$1]++;if($4==-1)loss[$1]++;next}
    {b=($3=="b");k=$1;print k,$3,n[k],(b?loss[k]:win[k])+0,(b?win[k]:loss[k])+0,n[k]-win[k]-loss[k]}' detail positions >coverage
for k in "$pawn" "$knight";do
    awk -v k="$k" '$1==k' all >one
    if [[ -s one ]];then gzip -nc one >"$k.gz";fi
done
cat coverage
sha256sum coverage detail all.sign all runs >COMPLETE
