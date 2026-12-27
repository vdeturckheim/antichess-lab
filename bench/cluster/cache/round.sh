#!/usr/bin/env bash
# From the cache directory. No changes to running solver code or journal.
set -euo pipefail
umask 077
ulimit -c 0
rank=$1
port=$2
[[ $rank =~ ^[0-3]$ && $port =~ ^[0-9]+$ ]]
exec 8>round.lock
flock -n 8
[[ -s cursor && -s index.bin && ! -e STOP ]]
(( $(awk '/MemAvailable/{print $2}' /proc/meminfo) > 44000000 ))
(( $(df -Pk .|awk 'END{print $4}') > 30000000 ))
root=$PWD
round=$(mktemp -d ../proof-round.XXXXXXXX)
echo "$round"
cp ../all.tsv "$round/positions"
./build "$round/positions" ../trees/certificates.tsv >"$round/index-stats"
cd "$round"
ln -s "$root/index.bin" index.bin
for attempt in {1..10};do
    before=$(stat -c '%s %y' ../trees-joined/todo.tsv)
    cp ../trees-joined/todo.tsv targets
    if [[ -s targets && $before == "$(stat -c '%s %y' ../trees-joined/todo.tsv)" ]];then break;fi
    sleep 1
done
[[ $before == "$(stat -c '%s %y' ../trees-joined/todo.tsv)" ]]
[[ -s targets && $(tail -c1 targets|wc -l) == 1 ]]
timeout 160 "$root/exchange" "$rank" "$port" ../trees/certificates.tsv
# Revalidate on the destination with a fresh replay directory.
mkdir verify stage
awk -F'\t' '
    NF!=4 || ($2!=1 && $2!=-1) {exit 1}
    $1 in sign && (sign[$1]!=$2||fen[$1]!=$3){exit 1}
    {sign[$1]=$2;fen[$1]=$3
     if(!($1 in tree)||length(tree[$1])>length($4))tree[$1]=$4}
    END{for(k in tree){
        print k"\t"fen[k] >"tasks"
        print k"\t"tree[k]
    }}' hits{0,1,2,3} >verify/certificates.tsv
if [[ ! -s verify/certificates.tsv ]];then echo empty;exit 0;fi
OMP_NUM_THREADS=2 ../lift.base verify checked tasks <tasks
awk -F'\t' 'FILENAME=="checked/status.tsv"{s[$1]=$2;f[$1]=$7;next}
    !s[$1] || $1!~/^x[a-h1-8nrbqk]+$/ || length($1)>216{exit 1}
    {name="stage/"$1".json";print $2 >name;close(name)
     print $1"\t"s[$1]"\t0\t"f[$1]}' checked/status.tsv verify/certificates.tsv >manifest
wc -l manifest >delta
test -x "$root/original-lift"
touch "$root/inbox/${PWD##*/}"
gzip -1 positions targets
echo complete
