#!/usr/bin/env bash
# Replay a previously invisible alternative from a CPU checkpoint.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]]
w=$(realpath "$1")
mkdir "$2"
t=$(realpath "$2")
file=$(realpath "$3")
cd "$t"
unset PRIOR_GRAPH NOMINATIONS
export REPAIR_EXPORT=1
"$w/check" <"$file" >signs
"$w/bits" <"$file" |cmp - signs
child=$(awk '$2==-1 && length($1)>9 && !n++{print $1}' signs)
[[ -n $child ]]
key=$(sed -E 's/[a-h][1-8][a-h][1-8][nbrqk]?$//' <<<"$child")
case $(echo "$key" |"$w/check" --positions |cut -f2|awk '{print $2}') in
   w) side=white;;
   b) side=black;;
   *) exit 1;;
esac
awk -v k="$child" '$1==k && !n++' "$file" >one
mkdir old new
printf '%s\t6\n%s\t0\n' "$key" "$key" >old/graph
cp old/graph new/graph
printf '%s\t%s\n' "$child" "$key" >new/variants
run(){
    PRIOR_GRAPH="$t/$1/graph" "$w/repair" db "$key" "$side" 0 1 14 1 "$2"
}
run new empty
[[ ! -s empty/win.tsv && $(wc -l <empty/graph) == 1 ]]
"$w/book" db add <one
run old prior
[[ ! -s prior/win.tsv ]]
run new switched
"$w/check" <switched/win.tsv >result
"$w/bits" <switched/win.tsv |cmp - result
awk -v k="$key" '$1!=k||$2!=1{exit 1}END{if(NR!=1)exit 1}' result
awk -v k="$key" '$1==k && $2==6 {good=1}END{if(!good)exit 1}' switched/graph
printf '%s\t%s\n' "$child" "$child" >new/variants
if run new bad 2>bad.log;then exit 1;fi
grep -q 'misrouted variant' bad.log
[[ ! -s bad/win.tsv ]]
echo "PASS $side"
