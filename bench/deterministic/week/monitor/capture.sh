#!/usr/bin/env bash
# Read an immutable d6-48 wave, never latest.tsv or any live scheduler queue.
set -euo pipefail
umask 077
export LC_ALL=C
if [[ $# != 3 ]];then echo "usage: capture.sh MONITOR LANE PRIVATE_OUTPUT" >&2;exit 2;fi
bin=$(realpath "$1")
lane=$(realpath "$2")
dest=$(realpath -m "$3")
[[ -x $bin && -s $lane/seed && -s $lane/all.tsv && -d $lane/waves ]]
if [[ "$dest/" == "$lane/"* || "$lane/" == "$dest/"* ]];then
    echo "capture and lane must be disjoint" >&2
    exit 2
fi
mkdir -p -- "$dest"
exec 8>"$dest/.lock"
flock -n 8
cd "$dest"
previous=
prior=0
if [[ -L latest || -e latest ]];then
    prior=$(readlink latest)
    [[ $prior =~ ^[1-9][0-9]*$ ]]
    previous=$dest/$prior
    (cd "$previous";sha256sum --check --strict --quiet SHA256SUMS)
    cmp "$lane/seed" "$previous/seed"
fi
wave=0
for marker in "$lane"/waves/*/complete;do
    [[ -f $marker ]] || continue
    number=${marker%/complete};number=${number##*/}
    [[ $number =~ ^[1-9][0-9]*$ ]] || continue
    if (( number>wave ));then wave=$number;fi
done
(( wave>0 && wave>=prior )) || { echo "missing wave or rollback" >&2; exit 1; }
dir=$lane/waves/$wave
resources(){
    local now stamp used free memory
    now=$(date +%s)
    stamp=$(stat -c %Y "$dir/complete")
    used=$(du -sk "$lane/trees" | cut -f1)
    free=$(df -Pk "$lane" | awk 'END{print $4}')
    memory=$(awk '/MemAvailable/{print $2}' /proc/meminfo)
    printf 'wave\t%s\ntime\t%s\nage_seconds\t%s\ntrees_kib\t%s\nfree_kib\t%s\navailable_kib\t%s\n' \
        "$wave" "$now" "$((now-stamp))" "$used" "$free" "$memory"
    printf 'inventory_bytes\t%s\n' "$(stat -c %s "$lane/all.tsv")"
    if (( now-stamp>900 ));then echo "warning: no completed wave for >15 min" >&2;fi
    if (( used>=MAX_KB || free<=FREE_KB || memory<46000000 ));then
        echo "warning: resource guard reached" >&2
    fi
    if [[ -f $lane/STOP48 ]];then echo "warning: STOP48 is set" >&2; fi
    if [[ -s $lane/failed ]];then
        printf 'failed_jobs\t%s\n' "$(wc -l <"$lane/failed")"
    fi
}
MAX_KB=${MAX_KB:-42000000}
FREE_KB=${FREE_KB:-95000000}
if (( wave==prior ));then
    (cd "$dir";sha256sum -c --quiet "$previous/wave.sha256")
    resources
    echo "unchanged"
    exit 0
fi
tmp=$(mktemp -d "$dest/.new.XXXXXXXX")
trap 'rm -rf -- "$tmp"' EXIT
cd "$tmp"
cp "$lane/seed" .
resources > health.tsv
# Check that the task files were split exactly once and every job got a
# score for each key in the original order. A failed GPU launch can leave
# a zero-byte placeholder even in a completed wave. Never interpret scores.
batch(){
    local list=$dir/$1 jobs=$dir/$2 job
    [[ -f $jobs/ready && -f $list ]]
    : > combined
    for job in "$jobs"/job????;do
        [[ -f $job ]] || continue
        [[ -s $job.score ]] || { echo "missing scores for wave $wave $2" >&2;return 1; }
        awk 'NR==FNR{k[NR]=$1; n=NR;next}
             NF!=5 || $1!=k[FNR] || $5!~/^(-1|0|1)$/{bad=1}
             END{exit bad || !n || FNR!=n}' "$job" "$job.score"
        cat "$job" >>combined
    done
    cmp "$list" combined
    rm combined
}
batch tasks scout
batch deep focus
# A crash between publishing tasks and appending them to all.tsv can
# silently orphan a batch on resume. The latest wave should be in the tail,
# with a full inventory fallback if the writer is far ahead.
registered(){
    awk 'FILENAME==ARGV[1]{todo[$0]=1;next}{delete todo[$0]}END{exit length(todo)!=0}' "$dir/tasks" -
}
if ! tail -c 4194304 "$lane/all.tsv" | registered;then
    registered <"$lane/all.tsv" || { echo "unregistered wave tasks" >&2;exit 1; }
fi
if [[ -n $previous ]];then
    awk '$1=="inventory_bytes" && FNR==NR{prior=$2;next}
         $1=="inventory_bytes" && $2<prior{exit 1}' "$previous/health.tsv" health.tsv
fi
(cd "$dir";shopt -s nullglob;sha256sum out.tsv.gz tasks deep scout/ready focus/ready \
    scout/job???? scout/job????.score focus/job???? focus/job????.score) >wave.sha256
gzip -dc "$dir/out.tsv.gz" >wave.tsv
"$bin" "$lane" "$previous" >>health.tsv
gzip -n -1 support.tsv
rm wave.tsv
(cd "$dir";sha256sum -c --quiet "$tmp/wave.sha256")
cmp "$lane/seed" seed
# Avoid persisting another copy of an unchanged strategy set on every tick.
for book in proofs.tsv support.tsv.gz;do
    if [[ -n $previous ]] && cmp -s "$book" "$previous/$book";then
        ln -f "$previous/$book" "$book"
    fi
done
sha256sum health.tsv wave.sha256 offsets seed roots.tsv status.tsv proofs.tsv closures.tsv \
    gates.tsv support.tsv.gz >SHA256SUMS
cd "$dest"
# A prior crash after the rename may leave a fully written, unpublished
# directory. Check its manifest before keeping it as a recovery copy.
if [[ -e $wave ]];then
    (cd "$wave";sha256sum -c --strict --quiet SHA256SUMS)
    mv -T "$wave" "$wave.recovered.$BASHPID"
fi
mv -T "$tmp" "$wave"
trap - EXIT
ln -s "$wave" ".latest.$BASHPID"
mv -Tf ".latest.$BASHPID" latest
cat latest/health.tsv latest/roots.tsv
if (( prior ));then
    cat latest/closures.tsv
else
    echo "baseline capture"
fi
