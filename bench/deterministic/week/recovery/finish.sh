#!/usr/bin/env bash
# Recompute the nine-track 2.Qc2 certificate from replayable evidence.
# No search, mutable library or live worker graph is consulted.
set -euo pipefail
umask 077
export LC_ALL=C
require_root=0
if [[ ${1:-} == --require-root ]];then require_root=1;shift;fi
if (($#<2 || $#>11));then
    echo "usage: finish.sh [--require-root] BIN NEW_DIR [verdict.gz ...]" >&2
    exit 2
fi
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
dest=$(realpath -m -- "$2")
[[ ! -e $2 && ! -L $2 ]] || { echo 'output exists' >&2;exit 2; }
shift 2
t=$(mktemp -d -- "$dest.tmp.XXXXXXXX")
trap 'rm -rf -- "$t"' EXIT
mkdir "$t/report"
dual(){
    "$w/check" <"$1" >"$1.sign"
    "$w/bits" <"$1" |cmp - "$1.sign"
}
root=xc2c4b8c6d1c2
q=${root}f7f5c2f5b7b5f5b5
k=${q}c6b4b5d7
# Exact histories from prepare.sh. Each group is an alternative Black
# choice. Within one group every White continuation must be covered.
{
    printf 'queen\t%s\n' "${k}d8d7"{b1a3,b1c3}
    printf 'king\t%s\n' "${k}e8d7"{b1a3,b1c3}
    printf 'bishop\t%s\n' "${k}c8d7"{b1a3,b1c3,g2g4}
    printf 'knight\t%s\n' "${k}b4a2a1a2"
    printf 'pawn\t%s\n' "${q}d7d6b5c6"
} >"$t/groups"
cut -f2 "$t/groups" |sort -u >"$t/keys"
[[ $(wc -l <"$t/keys") == 9 ]]
: >"$t/new"
for f in "$@";do
    [[ -f $f ]] || { echo 'verdict file missing' >&2;exit 2; }
    gzip -dc -- "$f" >"$t/one"
    # Reject extra rows, a missing final newline and off-track histories.
    [[ $(wc -l <"$t/one") == 1 ]] || {
        echo 'expected one newline-terminated verdict' >&2;exit 2
    }
    awk -F '\t' 'FILENAME==ARGV[1]{ok[$1];next}
        FNR!=1 || NF!=2 || !($1 in ok){exit 1}
        END{if(FNR!=1)exit 1}' "$t/keys" "$t/one" || {
        echo 'unexpected verdict history or record format' >&2;exit 2
    }
    cat "$t/one" >>"$t/new"
done
cd "$t"
: >new.sign
if [[ -s new ]];then dual new;fi  # check rejects duplicated keys as well
# Include every strict prefix down to 2.Qc2. These nine paths have no
# promotions. Derive the full child sets from the legal generator.
awk -v r="$root" '{k=$1;while(k!=r){
    if(length(k)<=length(r))exit 1
    k=substr(k,1,length(k)-4);print k
}}' keys |sort -u >parents
[[ $(wc -l <parents) == 12 ]]
"$w/check" --positions <parents >positions
"$w/expand" <positions |cut -f1 |sort >legal
[[ $(wc -l <legal) == 140 ]]
{ cat keys;grep -vxF "$root" parents; } |sort >path
comm -23 path legal >missing
[[ ! -s missing ]]
# Check only the archives used here. Other recovery files are unnecessary.
s="$p/../alternatives/share/data"
d="$p/data"
(cd "$s";grep -F '  checked.tsv.gz' SHA256SUMS |sha256sum --quiet -c -)
(cd "$d";grep -E '  (witness19|queen8|full21)/trees\.zst$' SHA256SUMS >"$t/sums"
    [[ $(wc -l <"$t/sums") == 3 ]];sha256sum --quiet -c "$t/sums")
# Positive assembly control from queen8. 4...a6 5.Qxa6 is a White win.
# Rebuild the signed result after 4...a6 without the direct certificate.
control=${q}a7a6
echo "$control" >control.parent
zstd -qdc "$d/queen8/trees.zst" >queen
awk -v k="${control}b5a6" '$1==k' queen >control.child
dual control.child
"$w/combine" control.parent control.child >control
dual control
printf '%s\t1\t781\n' "$control" |cmp - control.sign
# Each source is independently checked before choosing the shortest
# certificate per key. Only siblings of the 12 strict ancestors are needed.
gzip -dc "$s/checked.tsv.gz" |awk 'FILENAME==ARGV[1]{a[$1];next}$1 in a' legal - >share
awk 'FILENAME==ARGV[1]{a[$1];next}$1 in a' legal queen >queen8
: >source
: >source.sign
for f in share queen8 witness19 full21 control;do
    case "$f" in
        witness19|full21) zstd -qdc "$d/$f/trees.zst" >"$f";;
    esac
    if [[ $f != control ]];then dual "$f";fi
    cat "$f" >>source
    cat "$f.sign" >>source.sign
done
awk 'FILENAME==ARGV[1]{legal[$1];next}
    FILENAME==ARGV[2]{
        if(!($1 in legal)||$2!=1)exit 1
        if(!($1 in best)||$3<best[$1]){best[$1]=$3;row[$1]=FNR}
        next
    }
    row[$1]==FNR' legal source.sign source >seed
dual seed
awk '{n+=$3}END{if(NR!=67||n!=629790)exit 1}' seed.sign
# Never combine a supplied verdict with a stale target or its descendant.
comm -12 keys <(cut -f1 seed.sign |sort) >overlap
[[ ! -s overlap ]]
cat seed new >inputs
"$w/combine" parents inputs >derived
: >derived.sign
if [[ -s derived ]];then dual derived;fi
cat seed.sign new.sign derived.sign |sort >report/checked.tsv
awk 'BEGIN{OFS="\t"}
    FILENAME==ARGV[1]{s[$1]=$2;nodes[$1]=$3;next}
    {n=length($1)-4;print substr($1,1,n),substr($1,n+1),$1,
        ($1 in s?s[$1]:"?"),($1 in nodes?nodes[$1]:"?")}' \
    report/checked.tsv legal >report/children.tsv
# Recompute the minimax implication from the child signs alone. Both
# directions must agree with the replayed tree at every ancestor.
awk 'BEGIN{OFS="\t";print "history","turn","legal","black","white","open","sign"}
    FILENAME==ARGV[1]{if($1 in s)exit 1;s[$1]=$2;next}
    FILENAME==ARGV[2]{
        k=substr($1,1,length($1)-4);n[k]++
        if(s[$1]==1)w[k]++
        if(s[$1]==-1)l[k]++
        next
    }
    {
        k=$1;b=($3=="b");u=n[k]-l[k]-w[k]
        if(!n[k])exit 1
        sign=l[k]?1:(u?0:-1)
        if(sign!=s[k]+0)exit 1
        print k,$3,n[k],(b?l[k]:w[k])+0,(b?w[k]:l[k])+0,u,(sign?sign:"?")
    }' report/checked.tsv legal positions >report/coverage.tsv
awk 'BEGIN{OFS="\t"}FILENAME==ARGV[1]{s[$1]=$2;next}
    {print $1,$2,($2 in s?s[$2]:"?")}' new.sign groups >report/targets.tsv
awk 'BEGIN{OFS="\t"}!n[$1]++{order[++i]=$1}
    $3==1{w[$1]++}$3==-1{l[$1]++}
    END{for(j=1;j<=i;j++){g=order[j];print g,w[g]+0,n[g],(l[g]?"blocked":(w[g]==n[g]?"complete":"open"))}}' \
    report/targets.tsv >report/routes.tsv
if [[ -s derived ]];then gzip -n -c derived >report/ancestors.tsv.gz;fi
awk -v r="$root" '$1==r' derived >result
status=OPEN
if [[ -s result ]];then
    dual result
    read -r key sign nodes <result.sign
    [[ $key == "$root" ]]
    if [[ $sign == 1 ]];then status=BLACK_WIN;else status=WHITE_WIN;fi
    gzip -n -c result >report/root.tsv.gz
fi
# A route is sufficient on its own. Missing alternatives give no result.
if grep -q 'complete$' report/routes.tsv;then [[ $status == BLACK_WIN ]];fi
echo "$status" >report/status
(cd report;sha256sum -- * >SHA256SUMS)
mv -Tn report "$dest"
[[ ! -d report ]]
cat "$dest/routes.tsv"
echo "2.Qc2 $status"
if [[ $status == OPEN && $require_root == 1 ]];then exit 3;fi
