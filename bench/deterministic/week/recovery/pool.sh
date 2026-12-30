#!/usr/bin/env bash
# Process the latest outstanding replies while campaign.sh works on the CPU.
# All input paths except STATE refer to existing worker resources.
set -euo pipefail
umask 077
export LC_ALL=C SCOUT_PARENTS=0
w=$(realpath "$1")
owner=$(realpath "$2")
state=$(realpath -m "$3")
deadline=$4
shift 4
[[ $deadline =~ ^[0-9]+$ && $# -gt 0 ]]
dirs=()
for path in "$@"; do
    dirs+=("$(realpath "$path")")
    [[ -s $path/checked.db && -s $path/tracks ]]
done
mkdir -p "$state"
cd "$state"
exec 8>lock
flock -n 8
touch done
period=${CHILD_PERIOD:-16}
[[ $period =~ ^[1-9][0-9]*$ ]]
dual(){
    : >"$1.sign"
    [[ -s $1 ]] || return 0
    "$w/check" <"$1" >"$1.sign"
    "$w/bits" <"$1" |cmp - "$1.sign"
}
probe(){
    local base
    : >"$2"
    cp "$1" query
    for base in "${dirs[@]}";do
        [[ -s query ]] || break
        "$w/book" "$base/checked.db" probe <query >answer
        cat answer >>"$2"
        awk 'FILENAME==ARGV[1]{s[$1];next}!($1 in s)' answer query >rest
        mv rest query
    done
    rm -f answer query
    dual "$2"
}
collect(){
    local base k r gap plan
    : >candidates
    for base in "${dirs[@]}";do
        while read -r k;do
            k=$base/xc2c4b8c6$k
            [[ -s $k/timeline && ! -f $k/verdict.gz ]] || continue
            # round.* is published atomically after an attempt. Ignore live writes.
            r=$(find "$k" -mindepth 1 -maxdepth 1 -type d -name 'round.*' -printf '%f\n'|sort -V|tail -1)
            [[ -n $r ]] || continue
            r=$k/$r
            plan=cpu
            if [[ -s $r/after/report ]];then plan=after;fi
            if [[ -s $r/choice ]];then read -r _ _ plan <"$r/choice";fi
            gap=$r/$plan/gaps
            [[ -s $gap ]] || continue
            awk 'length($1)<=198{print FNR,$1}' "$gap" >>candidates
        done <"$base/tracks"
    done
    # Equal priority for the first gap of every active track.
    sort -k1,1n -k2,2 candidates |awk 'FILENAME==ARGV[1]{s[$1];next}
        !($2 in s){s[$2];if(++n<=1024) print $2}' ../done - |"$w/join" --safe >eligible
}
run(){
    local before cap batch file base
    before=$(date +%s%N)
    collect
    if [[ ! -s eligible ]];then echo idle >result;return;fi
    probe eligible hits
    awk -v n="${WIDTH:-128}" 'FILENAME==ARGV[1]{s[$1];next}
        !($1 in s){
            parent=substr($1,1,length($1)-($1~/[1-8]$/?4:5))
            if($1 in child || parent in chosen)next
            if(++m<=n){chosen[$1];child[parent];print $1}
        }' hits.sign eligible >targets
    cut -f1 hits.sign >finished
    if [[ ! -s targets ]];then echo cached >result;return;fi
    cat targets >>finished
    "$w/check" --positions <targets >positions
    "$w/expand" <positions|cut -f1|"$w/join" --safe |sort -u >legal
    probe legal reuse
    "$w/combine" targets reuse >prior
    dual prior
    # The first pass searches parents directly. The second pass groups
    # legal children only of parents that remain open.
    awk 'FILENAME==ARGV[1]{s[$1];next}!($1 in s)' prior.sign positions >direct
    : >new
    : >raw
    : >raw.sign
    : >direct.proofs
    : >pending
    : >timing
    for batch in direct children;do
        if [[ $batch == children ]];then
            if (( (turn+1)%period!=0 ));then break;fi
            awk 'FILENAME==ARGV[1]{s[$1];next}
                 !($1 in s)' raw.sign direct >pending
            [[ -s pending ]] || break
            "$w/expand" <pending|cut -f1 |"$w/join" --safe |
                awk 'FILENAME==ARGV[1]{s[$1];next}!($1 in s)' reuse.sign - >child.keys
            if [[ ! -s child.keys ]];then break;fi
            "$w/check" --positions <child.keys >children
        fi
        if [[ -s $batch ]];then
            awk -v b="$batch" '{
                k=$1
                p=substr(k,1,length(k)-(k~/[1-8]$/?4:5))
                print $0 "\t" ($3=="b"?1:-1) (b=="children"?"\t1\t" p:"")
            }' "$batch" >tasks
            cap=${DIRECT_SLOTS:-6200000}
            if [[ $batch == children ]];then cap=${CHILD_SLOTS:-800000,4100000};fi
            "$w/scout" "$owner" "$w/check" "$w/bits" "gpu-$batch" "$cap" <tasks
            cat "gpu-$batch/proofs.tsv" >>raw
            awk -v b="$batch" 'NR>1{print b,$0}' "gpu-$batch/rounds.tsv" >>timing
        fi
        dual raw
        if [[ $batch == direct ]];then cp raw direct.proofs;fi
    done
    cat reuse raw >all
    cut -f1 pending >remaining
    "$w/combine" remaining all >derived
    cat prior direct.proofs derived >closed
    cut -f1 closed |sort -u >resolved
    [[ $(wc -l <resolved) == $(wc -l <closed) ]]
    dual closed
    # Only publish checked inputs. No proposal is edited by this worker.
    cat raw prior derived >new
    dual new
    if [[ -s new ]];then
        for base in "${dirs[@]}";do "$w/book" "$base/checked.db" add <new;done
    fi
    dual direct.proofs
    local a b c
    a=$(wc -l <prior)
    b=$(wc -l <direct.proofs)
    c=$(wc -l <closed)
    ((c>=a+b))
    printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$(date +%s)" "$(wc -l <targets)" "$a" "$b" "$((c-a-b))" "$(wc -l <raw)" "$((($(date +%s%N)-before)/1000000))" "$SCOUT_POLICY" >result
    zstd -q -T1 -2 new -o proofs.zst
    sha256sum result targets timing proofs.zst new.sign closed.sign >COMPLETE
    rm -f all raw hits reuse prior closed new
    for file in gpu-{direct,children}/proofs.tsv direct.proofs derived;do
        [[ ! -f $file ]] || zstd -q -T1 --rm "$file"
    done
}
modes=(counter128 material128 bands128 negamax128)
turn=$(find . -mindepth 1 -maxdepth 1 -type d -name 'batch.*' -printf . |wc -c)
attempts=0
while [[ ! -e STOP ]] && (( $(date +%s)+60 < deadline )); do
    if (( $(awk '/MemAvailable:/{print $2}' /proc/meminfo) >= ${MIN_RAM_KB:-44500000} &&
          $(df -Pk .|awk 'END{print $4}') >= ${MIN_FREE_KB:-182000000} ));then
        export SCOUT_POLICY=${modes[turn%4]}
        z=$(mktemp -d "$state/trial.XXXXXXXX")
        (cd "$z";run)
        if [[ -s $z/finished ]];then cat "$z/finished" >>done;fi
        cat "$z/result" |tee -a timeline
        if [[ -e $z/COMPLETE ]];then
            mv "$z" "$state/batch.${z##*.}"
            turn=$((turn+1))
        else
            rm -f "$z"/{hits,eligible,candidates}
        fi
        attempts=$((attempts+1))
        if (( attempts>=${TURNS:-20000} ));then break;fi
    fi
    sleep "${INTERVAL:-20}"
done
