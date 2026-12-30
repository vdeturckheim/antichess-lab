#!/usr/bin/env bash
# Execute an ownership shard. Inputs are private directories on one worker.
set -euo pipefail
umask 077
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
owner=$(realpath "$2")
until=$3
wave=$4
home=$PWD
db=$home/pool.db
mkdir -p plans
touch history.tsv pressure focus.tsv
dest=$(mktemp -d "$home/pending.cpu.XXXXXXXX")
jobs=${WORKERS:-4}
# A wave of cheap local wins cannot indefinitely postpone the day-one
# decision. Measure against the last global count of missing third moves.
spread=0
if [[ -s policy.tsv && -s timeline ]];then
    read -r start rest <policy.tsv
    read -r stamp excluded black pending missing < <(tail -1 timeline)
    if (( $(date +%s)-start>=86400 && missing>=10 && wave%3==1 ));then spread=1;fi
fi
awk -v wave="$wave" -v spread="$spread" -f "$p/queue.awk" history.tsv pressure current/gates.tsv focus.tsv |
    sort -k1,1g -k2,2 -k3,3 >"$dest/broad"
if [[ -s routes.rank && -s routes.current/local.tsv ]] && ((jobs>=2));then
    awk -f "$p/routes/priorities.awk" history.tsv routes.current/local.tsv |
        sort -k1,1g -k2,2 |awk -v n="$((jobs/2))" 'NR<=n' >"$dest/rank"
else : >"$dest/rank";fi
cat "$dest/broad" >>"$dest/rank"
if [[ ! -s $dest/rank ]];then rm -rf -- "$dest";echo exhausted;exit 3;fi
# Reserve each convergent board once. Preserve both colors in the ranking.
awk '!seen[$2]++{print $2}' "$dest/rank"|"$w/canonical" >"$dest/fens"
awk -v n="$jobs" 'FILENAME==ARGV[1]{f[$1]=$2" "$3" "$4" "$5;next}
    NF!=5{exit 1}
    !seen[f[$2]] && !used[length($2)>29?$2:substr($2,1,25)] && ++m<=n {
        seen[f[$2]]=1;used[length($2)>29?$2:substr($2,1,25)]=1;print $2,$3,$4,$5}' "$dest/fens" "$dest/rank" >"$dest/list"
export home db until w wave dest
# Older running coordinators compare /proc/PID/exe with the pathname
# on disk. A marked worker may re-check the resident before this round.
# Never launch another server, and preserve all headroom requirements.
attached=
if [[ -f recheck.resident && ${USE_GPU:-} == 0 && -z ${GPU_PID:-} &&
      -n ${MIN_FREE_KB:-} && -n ${MIN_RAM_KB:-} ]];then
    source "$p/gpu/arena.sh"
    room=$(df -Pk . |awk 'END{print $4}')
    mem=$(awk '/MemAvailable/{print $2}' /proc/meminfo)
    if ((room>MIN_FREE_KB+15000000)) && warm_arena "$owner" "$mem" "$MIN_RAM_KB";then
        lane=$(realpath "$owner/../d6-48")
        if [[ -d $lane && ! -e gpu/$(printf '%07d' "$wave") ]];then
            export USE_GPU=1
            bash "$p/slice.sh" "$w" "$owner" "$lane" "$until" "$wave" >>gpu.log 2>&1 &
            attached=$!
            echo "resident reattached $wave"
        fi
    fi
fi
export REPAIR_EXPORT=${REPAIR_EXPORT:-1}
run_repair(){
    local key=$1 side=$2 visit=$3 budget profile d
    d=$dest/$key.$side
    if [[ -s $home/plans/$key.$side && $(wc -l <"$home/plans/$key.$side") -le 300000 ]];then
        export PRIOR_GRAPH=$home/plans/$key.$side
    else unset PRIOR_GRAPH;fi
    case $((visit%4)) in
        0) budget=7800000;profile=16;;
        1) budget=15500000;profile=14;;
        2) budget=32000000;profile=16;;
        3) budget=12500000;profile=13;;
    esac
    if [[ ${PHASE:-} == deep ]];then budget=$((budget*2));fi
    # Bound a slow candidate at a search-step boundary. A time slice
    # saves its graph and can be selected again, with no assumed result.
    local stop=$(( $(date +%s)+${REPAIR_SECONDS:-70} ))
    if [[ ${PHASE:-} == deep ]];then stop=$((stop+35));fi
    if ((until<stop));then stop=$until;fi
    "$w/repair" "$db" "$key" "$side" "${EFFORT:-20}" "$budget" "$profile" "$stop" "$d" 2>"$d.trace"
}
export -f run_repair
xargs -r -n4 -P"$jobs" bash -ec 'run_repair "$@"' _ <"$dest/list"
cd "$dest"
# The GPU works on the unresolved cuts of the CPU's selected strategies.
# Histories omitted by the batch cap remain in their respective graphs.
while read -r key side visit gap;do
    # One slot per job per pass, ordered by the cost of finishing the parent.
    awk -v s="$side" -v g="$gap" '{print ++n,g,$1,s}' "$key.$side/gaps"
    if [[ ${PHASE:-} == switch ]];then stride=1;else stride=3;fi
    awk -v s="$side" -v g="$gap" -v stride="$stride" '{print ++n*stride,g,$1,s}' "$key.$side/variants"
done <list |sort -k1,1n -k2,2n -k3,3 |
    awk '!a[$3]++ && ++n<=960{print $3,$4}' >todo
: >candidates
if [[ ${USE_GPU:-1} == 1 && -s todo && $(date +%s) -lt $((until-30)) ]];then
    cut -d' ' -f1 todo|"$w/check" --positions >positions
    awk 'FILENAME==ARGV[1]{side[$1]=$2;next}
        {k=$1;sub(/[a-h][1-8][a-h][1-8][nbrqk]?$/,"",k)
         print $0"\t"((substr(side[$1],1,1)==$3)?1:-1)"\t1\t"k}' todo positions >batch
    if "$w/scout" "$owner" "$w/check" "$w/bits" gpu "${CUT_BUDGETS:-32000,256000,2000000}" <batch;then
        cat gpu/proofs.tsv >>candidates
        if [[ -s gpu/parents.tsv ]];then cat gpu/parents.tsv >>candidates;fi
    else
        echo "CUDA service unavailable or result invalid. Keep only independently checked CPU data." >&2
        touch GPU_FAILED
    fi
fi
validate(){
    if [[ -s $1 ]];then
        "$w/check" <"$1" >"$1.signs"
        "$w/bits" <"$1"|cmp - "$1.signs"
        "$w/book" "$db" add <"$1"
    fi
}
validate candidates
: >wins
while read -r key side visit gap;do
    d=$key.$side
    file=$d
    : >"$d/choose"
    if [[ -f gpu/COMPLETE && -s $d/variants && ! -e GPU_FAILED ]];then
        # New children are opponent-to-play. A large proof/disproof ratio
        # favors our side. Keep every verified move and at most one other
        # candidate per pivot, with a strict cap on speculative additions.
        awk 'FILENAME==ARGV[1]{parent[$1]=$2;next}
            $1 in parent {
                if($5)print $1
                else if($2>0 && $3>0) {
                    p=parent[$1];s=($2+1)/($3+1)
                    if(s>score[p]){score[p]=s;best[p]=$1}
                }
            }
            END{for(p in best)print best[p],score[p]}' "$d/variants" gpu/scores.tsv |
            sort -k2,2gr -k1,1 |awk 'NF==1 || ++n<=3{print $1}' >"$d/choose"
    fi
    if [[ ! -s $d/win.tsv && ( -s candidates || -s $d/choose ) ]];then
        NOMINATIONS=$d/choose PRIOR_GRAPH=$d/graph "$w/repair" "$db" "$key" "$side" 0 1 16 "$until" "$d.post"
        file=$d.post
    fi
    if awk '$3==0 && !$4 {exit 1}' "$d/report" && [[ $(wc -l <"$file/graph") -le 300000 ]];then
        cp "$file/graph" "$home/plans/$d.tmp"
        mv -T "$home/plans/$d.tmp" "$home/plans/$d"
    else
        # Archive a saturated graph and try a fresh policy on the next visit.
        zstd -q -T1 -1 -c "$d/graph" >"$home/plans/$d.$wave.zst"
        rm -f "$home/plans/$d"
    fi
    printf '%s\t%s\t%s\t%s\n' "$key" "$side" "$(wc -l <"$d/variants")" "$(wc -l <"$d/choose")" >>switches.tsv
    if [[ -s $file/internal.tsv ]];then
        validate "$file/internal.tsv"
        cat "$file/internal.tsv.signs" >>recovered.tsv
    fi
    cat "$file/win.tsv" >>wins
    awk -v wave="$wave" -v gap="$gap" 'BEGIN{OFS="\t"}
        FILENAME==ARGV[1]{steps=$3;next}{$3=steps;print $0,wave,gap}' "$d/report" <(cat "$file/report") >>reports
done <list
validate wins
# Join the concurrent tree before taking the authoritative snapshot. A
# crashed producer cannot block the next round beyond its own deadline.
if [[ -n $attached ]];then
    wait "$attached" || echo "resident slice failed $wave"
fi
if [[ -n ${GPU_PID:-} ]];then
    while kill -0 "$GPU_PID" 2>/dev/null && (( $(date +%s)<until-30 ));do sleep 1;done
fi
if [[ -s $home/routes.rank ]];then
    if [[ -s $home/sweep.generation ]] && ((wave%9==0 && $(date +%s)<until-80));then
        (cd "$home";bash "$p/routes/sweep.sh" "$w" "$(<sweep.generation)" "$wave") ||
            echo "No sweep import confirmed for wave $wave. Inspect the retained journal." >&2
    fi
    bash "$p/routes/refresh.sh" "$w" "$home" "$(<"$home/routes.rank")"
fi
mkdir score
(
    cd score
    "$w/settle" "$db" "$home/seed"
    validate evidence.tsv
    bash "$p/routes/transfer.sh" "$w" "$db" "$home/seed" "$home/current/status.tsv"
)
# The original immutable snapshots remain available. Do not keep repeated
# copies of the same multi-megabyte top-level evidence.
mkdir -p "$home/cpu"
code=$(printf '%07d' "$wave")
path=$home/cpu/$code
mkdir "$path"
if [[ -s $home/routes.rank ]];then
    cp "$home"/routes.current/{routes,local}.tsv "$path/"
fi
if [[ -s recovered.tsv ]];then cp recovered.tsv "$path/";fi
if [[ -s score/transfers ]];then cp score/transfers "$path/";fi
cp reports switches.tsv list score/{gain,roots.tsv,status.tsv,gates.tsv} "$path/"
if [[ -s score/gain || $wave == 1 ]];then
    zstd -q -T1 -3 -c score/evidence.tsv >"$path/evidence.tsv.zst"
fi
if [[ -s wins ]];then zstd -q -T1 -3 -c wins >"$path/wins.tsv.zst";fi
if [[ -f gpu/COMPLETE ]];then cp gpu/rounds.tsv "$path/gpu.tsv";fi
if [[ -f GPU_FAILED ]];then touch "$path/GPU_FAILED";fi
tar -cf - *.trace */gaps */variants */choose todo |zstd -q -1 -T1 >"$path/details.tar.zst"
(cd "$path";sha256sum -- * >SHA256SUMS;touch COMPLETE)
cd "$home"
cat "$path/reports" >>history.tsv
ln -s "$path" "next.$code"
mv -Tf "next.$code" current
echo "cpu $wave $(date +%s) $(wc -l <"$path/gain") $(wc -l <"$path/gates.tsv")"
rm -rf -- "$dest"
