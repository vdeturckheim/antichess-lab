#!/usr/bin/env bash
# Run via cluster.sh. All position handling, including planning, is on Linux.
set -euo pipefail
umask 077
export LC_ALL=C
op=$1
w=$(realpath "$2")
base=$(realpath -m "$3")
owner=$4
name=$5
target=$6
mode=$7
budget=$8
key=$9
rank=${10}
n=${11}
threads=${12}
if [[ $owner != - ]];then owner=$(realpath "$owner");fi
mkdir -p "$base/$name"
cd "$base/$name"
exec 7>lock
flock -n 7
signature="$name $target $mode $budget $key $rank $n $threads"
if [[ -f config ]];then [[ $(<config) == "$signature" ]] || { echo "run name already in use" >&2;exit 1; }
else echo "$signature" >config;fi
for f in check bits expand combine book survey join verify-dag verify-dag-bits;do [[ -x "$w/$f" ]];done
unset WITNESS_POOL WITNESS_LOG WDL_PIECES JOIN_SELECT JOIN_MATERIAL
dual(){
    : >"$1.sign"
    if [[ -s $1 ]];then
        "$w/check" <"$1" >"$1.sign"
        "$w/bits" <"$1" |cmp - "$1.sign"
    fi
}
side=1
if [[ $target == white ]];then side=0;fi
case $op in
plan)
    if [[ -f PLANNED ]];then sha256sum --quiet -c PLANNED;exit;fi
    echo "$key" |"$w/check" --positions >root.position
    if [[ -s supplied ]];then cut -f1 supplied |sort -u >keys
    else echo "$key" |"$w/check" --positions |"$w/expand"|cut -f1|sort >keys;fi
    awk -v k="$key" 'index($1,k)!=1{exit 1}END{if(!NR)exit 1}' keys
    "$w/check" --positions <keys >positions
    # A shared result is usable only at this exact history and clock.
    "$w/book" "$base/library.db" probe <keys >reuse
    dual reuse
    for ((i=0;i<n;i++));do : >"batch.$i";done
    awk -v n="$n" -v color="$target" '
        FILENAME==ARGV[1]{skip[$1];next}
        !($1 in skip){file="batch." (j++%n);print $0"\t"($3==substr(color,1,1)?1:-1) >file}' reuse.sign positions
    sha256sum supplied batch.* keys reuse positions >plan.tmp
    mv plan.tmp PLANNED
    printf 'Targets %d, previously verified %d\n' "$(wc -l <keys)" "$(wc -l <reuse)"
    ;;
work)
    if [[ -f READY ]];then
        cmp jobs done.jobs
        sha256sum --quiet -c READY
        exit
    fi
    z=$(mktemp -d "$PWD/work.XXXXXXXX")
    cp jobs "$z/input"
    cd "$z"
    cp input tasks
    cut -f1 tasks >list
    : >cpu
    : >cuda
    started=$(date +%s%N)
    if [[ -s list ]];then
        "$w/check" --positions <list |cmp - <(cut -f1-2 tasks)
        cpu_search(){
            before=$(date +%s%N)
            ids=()
            for ((i=0;i<threads;i++));do
                awk -v n="$threads" -v i="$i" '(NR-1)%n==i' list >"keys.$i"
                [[ -s keys.$i ]] || continue
                WITNESS_LOG="$PWD/hits.$i" nice -n15 "$w/survey" "cache.$i" "$budget" 16 4 "$side" <"keys.$i" >"out.$i" 2>"log.$i" &
                ids+=("$!")
            done
            failed=0
            for id in "${ids[@]}";do wait "$id" || failed=1;done
            ((failed==0))
            cat out.* |sort >cpu
            dual cpu
            echo "$((($(date +%s%N)-before)/1000000))" >cpu.ms
        }
        gpu_search(){
            [[ $owner != - ]]
            before=$(date +%s%N)
            SCOUT_PARENTS=0 SCOUT_POLICY=counter128 RESIDENT_SLOTS=1800000000 nice -n15 "$w/scout" "$owner" "$w/check" "$w/bits" gpu "$budget" <tasks >scout.log 2>&1
            echo "$((($(date +%s%N)-before)/1000000))" >cuda.ms
            cp gpu/proofs.tsv cuda
            dual cuda
        }
        case $mode in
            cpu) cpu_search ;;
            cuda) gpu_search ;;
            both) cpu_search; gpu_search ;;
            parallel)
                cpu_search &
                first=$!
                gpu_search &
                second=$!
                rc=0
                wait "$first" || rc=1
                wait "$second" || rc=1
                ((rc==0))
                ;;
            *) exit 2 ;;
        esac
    fi
    echo "$((($(date +%s%N)-started)/1000000))" >wall.ms
    cat cpu cuda |zstd -q -T1 -2 >bundle.zst
    printf '%s %s %s %s %s %s %s\n' "$rank" "$(wc -l <list)" "$(wc -l <cpu)" "$(cat cpu.ms 2>/dev/null || echo -)" "$(wc -l <cuda)" "$(cat cuda.ms 2>/dev/null || echo -)" "$(<wall.ms)" >metrics
    cp bundle.zst metrics ..
    cp input ../done.jobs
    cd ..
    sha256sum bundle.zst done.jobs metrics >ready.tmp
    mv ready.tmp READY
    ;;
collect)
    echo 'rank positions cpu_proofs cpu_ms cuda_proofs cuda_ms worker_ms'
    cat reuse >incoming
    for ((i=0;i<n;i++));do
        cat "m.$i"
        zstd -dcq "in.$i" >>incoming
    done
    # Retain a single JSON per history. Abort on conflicting outcomes.
    awk -F '\t' 'FILENAME==ARGV[1]{ok[$1];next}
        !($1 in ok)||NF!=2{exit 1}
        {s=substr($2,1,17);if(($1 in sign)&&sign[$1]!=s)exit 1;sign[$1]=s;
         if(!($1 in row)||length()<length(row[$1]))row[$1]=$0}
        END{for(k in row)print row[k]}' keys incoming |sort >trees
    dual trees
    "$w/book" "$base/library.db" add <trees
    comm -23 keys <(cut -f1 trees.sign|sort) >open
    awk 'FILENAME==ARGV[1]{out[$1]=$2;next}
         $1 in out{if(($3=="b")== (out[$1]==1))black++;else white++;next}
         {open++}
         END{n=black+white+open;printf "Verified targets %d/%d (%.1f%%)   Black %d   White %d   Open %d\n",black+white,n,100*(black+white)/n,black,white,open}' trees.sign positions >coverage
    cat coverage
    if [[ -s open && $(wc -l <open) -le 20 ]];then
        awk -v p="$key" 'BEGIN{printf "Open continuations"} {printf " %s",substr($1,length(p)+1)} END{print ""}' open
    fi
    # A direct root witness needs no other choices. In deeper White
    # strategies compose all intermediate parents, including promotions.
    awk -v root="$key" '$1==root' trees >root.tsv
    if [[ ! -s root.tsv ]];then
        echo "$key" >parent
        if [[ $target == white ]];then
            awk -v k="$key" '{
                p=$1
                while(length(p)>length(k)){
                    p=substr(p,1,length(p)-(p~/[1-8]$/?4:5))
                    if(index(p,k)!=1)exit 1
                    print p
                }
            }' trees.sign |sort -u >>parent
        fi
        "$w/combine" parent trees |awk -v k="$key" '$1==k' >root.tsv
    fi
    dual root.tsv
    if [[ -s root.tsv ]];then
        "$w/book" "$base/library.db" add <root.tsv
        echo "Root outcome from side to move"
        cat root.tsv.sign
    fi
    # An optional deeper graph may connect supplied targets to this root.
    if [[ $target == black ]];then
        path=$(mktemp -d "$PWD/assembly.XXXXXXXX")
        echo "${path##*/}" >assembled
        JOIN_SELECT=1 JOIN_MATERIAL=1 "$w/join" "$key" keys trees "$path/dag" >"$path/gaps"
        if [[ -f $path/dag/1.dag ]];then
            printf '%s\t1\n' "$key" >"$path/manifest"
            if ! "$w/verify-dag" "$path/dag" <"$path/manifest" >"$path/pending" ||
               ! "$w/verify-dag-bits" "$path/dag" <"$path/manifest" |cmp - "$path/pending";then
                touch "$path/REJECTED"
                echo "Rejected assembled DAG" >&2
                exit 1
            fi
            mv "$path/pending" "$path/checked"
            echo "Black strategy verified at root"
            cat "$path/checked"
        fi
    fi
    if [[ ! -s root.tsv && ( $target != black || ! -f ${path:-.}/checked ) ]];then echo "Root unresolved";fi
    sha256sum trees trees.sign open root.tsv root.tsv.sign coverage >complete.tmp
    mv complete.tmp COMPLETE
    ;;
*) exit 2 ;;
esac
