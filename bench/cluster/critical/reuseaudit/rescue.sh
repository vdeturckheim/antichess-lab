#!/usr/bin/env bash
# In a fresh private directory. Snapshot the status file, remap and independently
# verify, then optionally publish new files through the lane's existing inbox.
set -euo pipefail
umask 077
lane=$(realpath "$1")
tool=$(realpath "$2")
audit=$(realpath "$3")
kind=$4
source=$5
[[ $kind == kd8 || $kind == d6 ]]
[[ $# == 5 || ( $# == 6 && $6 == --stage ) ]]
case $source in
    inbox) directory="$lane/incoming";;
    loose) directory="$lane/trees";;
    *) [[ -s $source ]];source=$(realpath "$source");;
esac
mkdir rescue
cd rescue
trap 'rm -f status' EXIT
ok=0
for i in {1..8};do
    before=$(stat -c '%i %s %y' "$lane/latest.tsv")
    cp --reflink=auto "$lane/latest.tsv" status
    if [[ -s status && $before == "$(stat -c '%i %s %y' "$lane/latest.tsv")" &&
          $(tail -c1 status|wc -l) == 1 ]];then
        ok=1
        break
    fi
    sleep 1
done
((ok))
if [[ -n ${directory:-} ]];then
    "$tool" status "$directory" >aliases
else
    "$tool" status - <"$source" >aliases
fi
n=$(wc -l <aliases)
((n)) || exit 0
if [[ $kind == kd8 ]];then
    "$audit" "$n" <aliases >verified
else
    "$audit" <aliases >verified
fi
[[ $(wc -l <verified) == "$n" ]]
echo "Verified $n"
[[ ${6:-} == --stage ]] || exit 0
[[ -x $lane/stage-incoming && -d $lane/incoming ]]
stage=$(mktemp -d "$lane/incoming/.rescue.XXXXXXXX")
awk -F'\t' -v dir="$stage" 'NF!=2 || $1!~/^x[a-h1-8nrbqk]+$/ || length($1)>216 {exit 3}
  {f=dir"/"$1".json"; print $2 >f; close(f)}' aliases
for f in "$stage"/*.json;do
    name=${f##*/}
    if [[ ! -e $lane/trees/$name && ! -e $lane/incoming/$name ]];then
        ln "$f" "$lane/incoming/$name" 2>/dev/null ||
            [[ -s $lane/incoming/$name || -s $lane/trees/$name ]]
    fi
    rm "$f"
done
rmdir "$stage"
