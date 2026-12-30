#!/usr/bin/env bash
# The controller only transports records. All search and replay runs on Linux.
set -euo pipefail
umask 077
p=$(cd "$(dirname "$0")" && pwd)
status=0
if [[ $# == 3 && $2 == --status ]];then status=1;set -- "$1" "$3" black cpu 256 x;fi
if (($#<6 || $#>7));then
    echo "usage: cluster.sh HOSTS NEW_NAME white|black cpu|cuda|both|parallel|recover SLOTS xUCI... [TARGETS]" >&2
    exit 2
fi
name=$2
target=$3
mode=$4
budget=$5
key=$6
threads=${CPU_THREADS:-8}
[[ $name =~ ^[A-Za-z0-9][A-Za-z0-9_-]{0,60}$ && $target =~ ^(white|black)$ && $mode =~ ^(cpu|cuda|both|parallel|recover)$ ]]
[[ $budget =~ ^[1-9][0-9]{2,8}$ && $threads =~ ^([1-9]|10)$ && $key =~ ^x[a-h1-8kqnr]*$ ]]
((budget>=256 && budget<=110000000))
if [[ $mode == recover ]];then ((budget<=64000000));fi
n=0
while read -r host bin state owner extra || [[ -n $host ]];do
    [[ -n $host && $host != \#* ]] || continue
    [[ $host =~ ^[[:alnum:]_][[:alnum:]_.@-]*$ && -z $extra ]]
    for var in "$bin" "$state" "$owner";do [[ $var =~ ^[[:alnum:]_./-]+$ ]];done
    [[ $bin != -* && $state != -* && ( $owner == - || $owner != -* ) ]]
    hosts[n]=$host;bins[n]=$bin;states[n]=$state;owners[n]=$owner
    n=$((n+1))
done <"$1"
((n>0))
conn(){
    local i=$1
    shift
    ssh -T -o BatchMode=yes -o ConnectTimeout=12 "${hosts[i]}" "$@"
}
if ((status));then
    echo 'rank positions cpu_proofs cpu_ms cuda_proofs cuda_ms [worker_ms]'
    for ((i=0;i<n;i++));do
        conn "$i" "set -eu;cd ${states[i]}/$name; if test -s READY; then sha256sum --quiet -c READY; cat metrics; else echo 'Worker $i has no completed batch';fi"
    done
    conn 0 "set -eu;cd ${states[0]}/$name; if test -s COMPLETE; then sha256sum --quiet -c COMPLETE; cat coverage; if test -s root.tsv.sign;then cat root.tsv.sign;elif test -s assembled && test -s \"\$(cat assembled)/checked\";then cat \"\$(cat assembled)/checked\";else echo 'Root unresolved';fi;else echo 'No completed collection for this version';fi"
    exit
fi
run(){
    local i=$1
    conn "$i" "bash -s -- $2 ${bins[i]} ${states[i]} ${owners[i]} $name $target $mode $budget $key $i $n $threads" <"$p/node.sh"
}
save(){
    local f=${states[$1]}/$name/$2
    conn "$1" "set -eu;umask 077; mkdir -p ${states[$1]}/$name; t=\$(mktemp $f.XXXXXXXX);trap 'rm -f -- \"\$t\"' EXIT;cat >\"\$t\";echo '$3'\"  \$t\" |sha256sum -c --quiet -;ln \"\$t\" $f 2>/dev/null || cmp $f \"\$t\""
}
copy(){
    local src=${states[$1]}/$name/$2 digest
    digest=$(conn "$1" "sha256sum $src"|cut -d' ' -f1)
    [[ $digest =~ ^[a-f0-9]{64}$ ]]
    conn "$1" "cat $src" |save "$3" "$4" "$digest"
}
if [[ ${7:-} == @* ]];then
    source_name=${7#@}
    [[ $source_name =~ ^[A-Za-z0-9][A-Za-z0-9_-]{0,60}$ && $source_name != "$name" ]]
    old=${states[0]}/$source_name
    conn 0 "cd $old && test -s COMPLETE && test -s frontier && grep -q '  frontier$' COMPLETE && sha256sum --quiet -c COMPLETE"
    previous=$(conn 0 "sha256sum $old/frontier"|cut -d' ' -f1)
    [[ $previous =~ ^[a-f0-9]{64}$ ]]
    conn 0 "cat $old/frontier" |save 0 supplied "$previous"
else
input=/dev/null
if (($#==7));then [[ -s $7 ]];input=$7;fi
if command -v sha256sum >/dev/null;then hash=(sha256sum);else hash=(shasum -a 256);fi
digest=$("${hash[@]}" <"$input"|cut -d' ' -f1)
[[ $digest =~ ^[a-f0-9]{64}$ ]]
save 0 supplied "$digest" <"$input"
fi
run 0 plan
worker(){
    local i=$1
    copy 0 "batch.$i" "$i" jobs
    run "$i" work
    copy "$i" bundle.zst 0 "in.$i"
    copy "$i" metrics 0 "m.$i"
    if [[ $mode == recover ]];then copy "$i" cuts.zst 0 "parts.$i";fi
}
ids=()
for ((i=0;i<n;i++));do
    worker "$i" &
    ids+=("$!")
done
failed=0
for id in "${ids[@]}";do wait "$id" || failed=1;done
if ((failed));then echo "Incomplete run. Retry the same command." >&2;exit 1;fi
run 0 collect
