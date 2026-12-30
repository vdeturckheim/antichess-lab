#!/usr/bin/env bash
# Read completed GPU scores. Spend bounded CPU work on low proof or
# disproof numbers and propagate winning switches through exact parents.
set -euo pipefail
export LC_ALL=C
umask 077
[[ $# -ge 4 ]]
w=$(realpath "$1")
mkdir -p "$2"
base=$(realpath "$2")
end=$3
shift 3
[[ $end =~ ^[0-9]+$ ]]
dbs=()
tracks=()
for p in "$@";do
    lane=$(realpath "$p")
    if [[ -s $lane/checked.db ]];then
        for t in "$lane"/x*/timeline;do
            [[ -f $t ]] || continue
            dbs+=("$lane/checked.db")
            tracks+=("${t%/*}")
        done
    elif [[ -s $lane/cache.db && -s $lane/timeline ]];then
        dbs+=("$lane/cache.db")
        tracks+=("$lane")
    else exit 2;fi
done
(( ${#tracks[@]}>0 ))
cd "$base"
exec 7>lock
flock -n 7
touch seen progress
check(){
    if [[ ! -s $1 ]];then : >"$1.signs";return;fi
    "$w/check" <"$1" >"$1.signs"
    "$w/bits" <"$1" |cmp - "$1.signs"
}
batch(){
    local i=$1 t=${tracks[$1]} db=${dbs[$1]} row f tmp k g side start n stamp
    local -a versions
    read -r stamp n k side _ < <(tail -1 "$t/timeline") || return 0
    [[ $k == xc2c4b8c6* && $k == "${t##*/}" ]] || return 0
    versions=("$t"/round."$n".*)
    f=${versions[0]}
    [[ -e $f/gpu/COMPLETE && -s $f/gpu/scores.tsv && ! -s $t/verdict.gz ]] || return 0
    [[ ! -e $base/$i.$n ]] || return 0
    start=$EPOCHREALTIME
    tmp=$(mktemp -d "$base/pending.XXXXXXXX")
    (
        cd "$tmp"
        # A small number predicts the requested sign in the last GPU
        # run. The original ordering breaks ties. Neither establishes a sign.
        awk -F '\t' 'FILENAME==ARGV[1]{seen[$1];next}
          FILENAME==ARGV[2]{need[$1]=$3;next}
          !$5 && !($1 in seen) && ($1 in need) {
              cost=need[$1]==1?$2:$3
              if(cost>0 && cost<1000000000)print cost,FNR,$1,need[$1]
          }' "$base/seen" "$f/tasks" "$f/gpu/scores.tsv" |
            sort -k1,1n -k2,2n |awk 'NR<=120' >candidates
        cut -d' ' -f3 candidates |"$w/book" "$db" probe >known 2>known.log
        check known
        awk -v max="${WIDTH:-8}" 'FILENAME==ARGV[1]{s[$1];next}
            !($3 in s)&&++n<=max' known.signs candidates >chosen
        : >found
        : >trace
        while read -r cost priority key desired;do
            if ((EPOCHSECONDS>=end)) || [[ -e $base/STOP ]];then break;fi
            "$w/jobs/split" "$key" "$side" 12400000 14 6 1 pending >cut 2>>trace
            awk -v k="$key" '$1==k' cut >>found
            rm -f pending cut
        done <chosen
        check found
        # Even an unexpected result can rule out a costly line. Rebuild
        # every affected immediate parent using all its legal children.
        : >parents
        : >prior
        : >won
        if [[ -s found ]];then
            cut -f1 found |sed -E 's/[a-h][1-8][a-h][1-8][nbrqk]?$//' |awk -v k="$k" 'index($1,k)==1' |sort -u >parents
            "$w/book" "$db" probe <parents >prior 2>prior.log
            check prior
            if [[ -s parents ]];then
                "$w/check" --positions <parents |"$w/expand"|cut -f1 |"$w/join" --safe >legal
                "$w/book" "$db" probe <legal >siblings 2>siblings.log
                cat siblings found >tree
                "$w/combine" parents tree >composed
                awk 'FILENAME==ARGV[1]{s[$1];next}!($1 in s)' prior.signs composed >won
                rm -f siblings tree composed
            fi
        fi
        check won
        cat found won >rows
        if [[ -s rows ]];then
            "$w/book" "$db" add <rows 2>put.log
            zstd -q -3 -c rows >proofs.zst
        fi
        rm -f known found prior won rows
        awk -v t="$start" -v rank="$i" -v wave="$n" -v now="$EPOCHREALTIME" \
            -v a="$(wc -l <trace)" -v b="$(wc -l <found.signs)" -v c="$(wc -l <won.signs)" \
            'BEGIN{printf "%s\t%d\t%d\t%d\t%d\t%d\t%.6f\n",now,rank,wave,a,b,c,now-t}' >out
    )
    mv -T "$tmp" "$base/$i.$n"
    cut -d, -f1 "$base/$i.$n/trace" >>seen
    cat "$base/$i.$n/out" >>progress
}
cycles=0
while (( EPOCHSECONDS<end )) && [[ ! -e STOP ]];do
    for i in "${!tracks[@]}";do
        [[ ! -e STOP ]] && ((EPOCHSECONDS<end)) || break
        if (( $(df -Pk .|awk 'END{print $4}')<170000000 || $(awk '/^MemAvailable:/{print $2}' /proc/meminfo)<42000000 ));then
            sleep 30
            continue
        fi
        batch "$i"
    done
    cycles=$((cycles+1))
    ((cycles<${CYCLES:-20000})) || break
    sleep 12
done
