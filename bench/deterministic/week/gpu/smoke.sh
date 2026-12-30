#!/usr/bin/env bash
# Offline protocol fixtures. No CUDA runtime, server or socket.
set -euo pipefail
export LC_ALL=C SCOUT_PARENTS=1 SCOUT_POLICY=counter128
p=$(cd "$(dirname "$0")" && pwd)
scout=$(realpath "$1")
check=$(realpath "$2")
audit=$(realpath "$3")
w=$(mktemp -d)
trap 'rm -rf "$w"' EXIT
cd "$w"
cat >request <<'SH'
#!/usr/bin/env bash
set -euo pipefail
[[ $# == 4 && $2 == 0 && $3 == counter128 && $(wc -l <"$4/tasks") == 1 ]]
read -r id rest <"$4/tasks"
case $MODE in
    reconnect)
        if [[ ! -e failed-dir ]];then
            echo "$4" >failed-dir
            echo stale >"$4/out"
            echo stale >"$SCORES"
            echo stale >"$PROOFS/$id.json"
            exit 5
        fi
        [[ "$4" != "$(cat failed-dir)" && ! -e $4/out && ! -e $SCORES && ! -e $PROOFS/$id.json ]]
        MODE=win;;
    offline) exit 3;;
esac
case $MODE in
    win|broken)
        cp cert "$PROOFS/$id.json"
        [[ $MODE != broken ]] || echo '{}' >"$PROOFS/$id.json"
        echo "$id 0 1000000000 17 1" >"$SCORES"
        result=W;count=1;;
    loss)
        cp cert "$PROOFS/$id.json"
        echo "$id 1000000000 0 17 -1" >"$SCORES"
        result=L;count=1;;
    unknown|bad-id|rejected)
        [[ $MODE != bad-id ]] || id=wrong
        n=3
        [[ $MODE != rejected ]] || n=0
        echo "$id $n 20 17 0" >"$SCORES"
        result='?';count=0;;
    *) exit 2;;
esac
printf 'header\n%s,2,0,%s,%s,0.1,17,0,%s,1\n' "$1" "$3" "$count" "$result" >"$4/out"
SH
chmod +x request
args=("$w" "$check" "$audit")
gzip -dc "$p/holdout.parents.tsv.gz" >book
head -1 book |cut -f1 >key
head -1 book |cut -f2 >cert
sed 's/d8a8a7c7h6g4f3g4/h6g4a7c7d8a8f3g4/' key >alias
cat key alias |"$check" --positions >two
MODE=win "$scout" "${args[@]}" transposed 64000 <two
[[ $(wc -l <transposed/signs.tsv) == 2 ]]
awk 'NR==2&&($1!=2 || $2!=1 || $3!=2){exit 1}' transposed/COMPLETE
MODE=reconnect SCOUT_RETRIES=1 "$scout" "${args[@]}" recovered 64000 <two
cmp transposed/proofs.tsv recovered/proofs.tsv
awk -F'\t' 'NR==2{if($9!=2)exit 1} END{if(NR!=2)exit 1}' recovered/rounds.tsv
if MODE=offline SCOUT_RETRIES=0 "$scout" "${args[@]}" offline 64000 <key 2>offline.log; then exit 1;fi
test ! -e offline/proofs.tsv
test ! -e offline/COMPLETE
grep -q 'status 3' offline.log
MODE=unknown "$scout" "${args[@]}" unresolved 64000 <key
[[ ! -s unresolved/proofs.tsv && -f unresolved/COMPLETE ]]
awk -F'\t' 'NF!=11 || $2!=3 || $3!=20 || $5 || $6!=64000 || $7!=1{exit 1}' unresolved/scores.tsv
MODE=unknown "$scout" "${args[@]}" repeat 8000,32000 <key
awk -F'\t' '$5 || $6!=32000 || $7!=2 || $8!=34{exit 1}' repeat/scores.tsv
MODE=rejected "$scout" "${args[@]}" skip 8000,32000 <key
awk -F'\t' '$5 || $7!=1 || $2!=1 || $3!=1 || $11!=1{exit 1}' skip/scores.tsv
for mode in broken bad-id;do
    if MODE=$mode "$scout" "${args[@]}" "$mode" <key 2>"$mode.log";then exit 1;fi
    test ! -e "$mode/proofs.tsv"
done
if MODE=win "$scout" "$w" "$check" /bin/false refused <key 2>failed;then exit 1;fi
test ! -e refused/proofs.tsv
gzip -dc "$p/secondary.parents.tsv.gz" >book
awk -F'\t' '$2~/^{"outcome":"loss"/{print $1 >"loser";print $2 >"cert";exit}' book
"$check" --positions <loser |awk -F'\t' 'BEGIN{OFS="\t"}
    {k=$1;sub(/[a-h][1-8][a-h][1-8][nbrqk]?$/,"",k);print $0,-1,2,k}' >family
MODE=loss "$scout" "${args[@]}" family-proof 64000 <family
[[ $(cut -f2 family-proof/parent-signs.tsv) == 1 ]]
"$check" <family-proof/parents.tsv |cmp - family-proof/parent-signs.tsv
echo "offline protocol checks passed"
