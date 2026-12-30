#!/usr/bin/env bash
# Aggregate eighth-move White strategies. Accept extra campaign verdicts as gzip TSVs.
set -euo pipefail
umask 077
export LC_ALL=C JOIN_SELECT=1
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
b=$(realpath "$2")
out=$(realpath -m "$3")
shift 3
mkdir "$out"
: >"$out/extra"
for src in "$@";do
    gzip -dc "$src" >"$out/new"
    "$w/check" <"$out/new" >"$out/new.sign"
    "$w/bits" <"$out/new" |cmp - "$out/new.sign"
    cat "$out/new" >>"$out/extra"
done
cd "$out"
base=xc2c4b8c6d1c2f7f5c2f5b7b5f5b5d7d6b5c6d6d5c4d5d8d5
goal=${base}c6e8d5g2
sibling=${base}c6c7d5a2a1a2
xf=$p/../xf8
mkdir direct
for i in 1 2;do gzip -dc "$xf/$i.gz" >"direct/$i.dag";done
"$b/verify" direct <"$xf/manifest" >df
"$b/verifybits" direct <"$xf/manifest" |cmp - df
cmp df "$xf/sign"
bash "$p/check-c8.sh" "$w" "$b" c8
gzip -dc "$p/../bg2/trees.tsv.gz" "$p/siblings.gz" |cat - c8/answers extra |
    awk '!($1 in r)||length($0)<length(r[$1]){r[$1]=$0}END{for(k in r)print r[k]}' |sort >trees
"$w/check" <trees >sign
"$w/bits" <trees |cmp - sign
# Replay the mixed batch and independently reconstruct the Be6 answer.
trial=$p/sibling-run
gzip -dc "$trial/trees.gz" >batch
"$w/check" <batch >batch.sign
"$w/bits" <batch |cmp - batch.sign
[[ $(wc -l <batch.sign) == 87 ]]
"$w/combine" "$trial/parent" batch >reconstructed
"$w/check" <reconstructed >reconstructed.sign
"$w/bits" <reconstructed |cmp - reconstructed.sign
bee=${sibling}c8e6
printf '%s\t1\t10274\n' "$bee" |cmp - <(grep "^$bee[[:space:]]" reconstructed.sign)
grep "^$bee[[:space:]]" reconstructed |cmp - <(gzip -dc "$p/siblings.gz" |grep "^$bee[[:space:]]")
printf '%s\n' "$goal"{f1g2,e8f8,e8c8} "$sibling" >parents
"$w/check" --positions <parents |"$w/expand" |cut -f1 |sort >legal
cut -f1 sign df |sort -u >submitted
comm -13 legal submitted |cmp - /dev/null
: >summary
while read -r root;do
    name=${root: -4}
    awk -v k="$root" 'index($1,k)==1' trees >"$name.trees"
    args=()
    if [[ $name == e8f8 ]];then args=("$xf/manifest" direct);fi
    rc=0
    "$b/join" "$root" /dev/null "$name.trees" "$name" "${args[@]}" >"$name.open" ||rc=$?
    total=$(grep -c "^$root" legal)
    gaps=$(wc -l <"$name.open")
    if ((rc==2));then
        [[ $gaps -gt 0 && ! -e $name/1.dag ]]
    elif ((rc==0));then
        [[ $gaps -eq 0 && -s $name/1.dag ]]
        printf '%s\t1\n' "$root" >"$name.manifest"
        "$b/verify" "$name" <"$name.manifest" >"$name.sign"
        "$b/verifybits" "$name" <"$name.manifest" |cmp - "$name.sign"
        awk -v k="$root" '$1!=k||$2!=-1{exit 1}END{if(NR!=1)exit 1}' "$name.sign"
        if [[ $root != "$sibling" ]];then
            bash "$p/assemble.sh" "$b" "parent-$name" "$name.manifest" "$name"
            grep -qx WHITE_WIN "parent-$name/status"
        fi
    else exit "$rc";fi
    printf '%s\t%s\t%s\n' "$root" "$total" "$gaps" >>summary
done <parents
if (($#==0));then
    printf '20\t5\n5\t3\n6\t4\n21\t11\n' |cmp - <(cut -f2,3 summary)
fi
cat summary
