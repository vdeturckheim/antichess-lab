#!/usr/bin/env bash
# An additional cheap pass over histories outside the main CUDA dispatch.
# Read only complete rounds. Only independently replayed trees enter a book.
set -euo pipefail
export LC_ALL=C SCOUT_PARENTS=0
umask 077
[[ $# -ge 6 && $5 =~ ^[0-9]+$ ]]
w=$(realpath "$1")
fold=$(realpath "$2")
owner=$(realpath "$3")
mkdir -p "$4"
base=$(realpath "$4")
end=$5
shift 5
tracks=()
for lane in "$@";do
    [[ -s $lane/checked.db ]]
    for f in "$lane"/x*/timeline;do
        [[ -e $f ]] || continue
        tracks+=("$(realpath "${f%/*}")")
    done
done
((${#tracks[@]}>0))
cd "$base"
exec 7>lock
flock -n 7
policies=(counter128 bands128 material128 negamax128)
check(){
    if [[ ! -s $1 ]];then : >"$1.sign";return;fi
    "$w/check" <"$1" >"$1.sign"
    "$w/bits" <"$1" |cmp - "$1.sign"
}
dispatch(){
    local index=$1 track=${tracks[$1]} db stamp n root side t prev tmp policy
    local -a q prior
    db=${track%/*}/checked.db
    [[ -s $db && ! -s $track/verdict.gz ]] || return 0
    read -r stamp n root side _ < <(tail -1 "$track/timeline") || return 0
    [[ $n =~ ^[1-9][0-9]*$ && $root == "${track##*/}" ]] || return 0
    policy=${policies[(n-1)%4]}
    q=("$track"/round."$n".*)
    [[ ${#q[@]} == 1 && -s $q/gpu/COMPLETE && -s $q/cpu/gaps && ! -e $index.$n ]] || return 0
    prior=(/dev/null)
    for ((prev=n-4;prev>0 && prev>=n-32;prev-=4));do
        t=$base/$index.$prev
        if [[ -s $t/tag && $(<"$t/tag") == "$root $side $policy" && -s $t/sent.zst ]];then
            prior+=("$t/sent.zst")
        fi
    done
    tmp=$(mktemp -d pending.XXXXXXXX)
    (
        cd "$tmp"
        start=$EPOCHREALTIME
        echo "$root $side $policy" >tag
        cp "$q/cpu/gaps" gaps
        : >seen
        for file in "${prior[@]}";do
            if [[ $file != /dev/null ]];then zstd -qdc "$file" >>seen;fi
        done
        # Same-profile history is only used for scheduling. The original
        # proposal, its CPU retries and its 300-key pass remain untouched.
        awk -v cap="${SWEEP_WIDTH:-10000}" '
          FILENAME==ARGV[1]||FILENAME==ARGV[2]{skip[$1];next}
          !($1 in skip)&&!used[$1]++&&++n<=cap{print $1}' "$q/keys" seen "$q/cpu/variants" gaps >candidates
        "$w/book" "$db" probe <candidates >known 2>probe.log
        check known
        awk 'FILENAME==ARGV[1]{skip[$1];next}!($1 in skip)' known.sign candidates >sent
        : >put.log
        if [[ -s sent ]];then
            "$w/check" --positions <sent|awk -v s="$side" '{print $0"\t"($3==substr(s,1,1)?1:-1)}' >tasks
            SCOUT_POLICY=$policy "$w/scout" "$owner" "$w/check" "$w/bits" "$PWD/run" 96000 <tasks
            "$fold" "$root" "$side" gaps parents <run/proofs.tsv >metrics
            check parents
            cat run/proofs.tsv parents >all
            if [[ -s all ]];then
                "$w/book" "$db" add <all 2>put.log
                zstd -q -3 -c all >proofs.zst
            fi
            cp run/{rounds.tsv,COMPLETE} .
            rm -rf run
            rm -f parents all tasks
        else
            printf '0\t0\t0\t0\t0\t0\n' >metrics
        fi
        printf '%s\t%d\t%d\t%s\t%d\t%d\t%s\t%s\t%s\n' "$index" "$n" "$stamp" "$side" \
          "$(wc -l <candidates)" "$(wc -l <sent)" "$(cat metrics)" "$start" "$EPOCHREALTIME" >row
        zstd -q -3 --rm sent
        rm -f gaps seen known candidates
    )
    mv -T "$tmp" "$index.$n"
    cat "$index.$n/row" >>progress
}
cycles=0
while ((EPOCHSECONDS<end-30)) && [[ ! -e STOP ]];do
    for i in "${!tracks[@]}";do
        [[ ! -e STOP ]] && ((EPOCHSECONDS<end-30)) || break
        if (( $(df -Pk .|awk 'END{print $4}')<${MIN_FREE_KB:-178000000} ||
              $(awk '/MemAvailable:/{print $2}' /proc/meminfo)<${MIN_RAM_KB:-45500000} ));then
            sleep 20
            continue
        fi
        dispatch "$i"
    done
    ((++cycles < ${CYCLES:-100000})) || break
    sleep 7
done
