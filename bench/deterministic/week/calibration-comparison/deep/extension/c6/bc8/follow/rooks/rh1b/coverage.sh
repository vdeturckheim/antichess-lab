#!/usr/bin/env bash
# Supplemental accounting for the strategy after 32.Kd3 Kd7.
# Run replay.sh first to check this directory's eight DAGs.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: coverage.sh WEEK_BIN NEW_DIR' >&2; exit 2; }
export LC_ALL=C
here=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$1")
mkdir "$2";cd "$2"
bash "$here/../rh1/knight/replay.sh" "$week" knight
kids(){ echo "$1" | "$week/check" --positions | "$week/expand" | cut -f1 | sort; }
k=$(sed -n '2p' "$here/../../rh4/rooks")h8g8h4g4g8g4a2a4g4a4c1h1a4h4h1h4h7g5c3d3c8d7
awk -v k="$k" 'index($1,k)==1 && length($1)==length(k)+4 {if($2!=1)exit 1; print $1}' knight/check.tsv >won33
[[ $(wc -l <won33) == 17 ]]
awk -v k="$k" '$1==k "h4h3g5h3" && $2==-1 {print k "h4h3"}' "$here/verified.tsv" >>won33
[[ $(wc -l <won33) == 18 ]]
{ cat won33; echo "${k}h4h2"; } |sort |cmp - <(kids "$k")
r=${k}h4h2g3h2
kids "${k}h4h2" |grep -Fx "$r" >/dev/null
awk -v r="$r" 'index($1,r)==1 && $2==-1 {print substr($1,1,length(r)+4)}' "$here/verified.tsv" >won34
[[ $(wc -l <won34) == 6 ]]
printf '%s\n' "${r}d3c3" "${r}d3c4" "${r}d3d2" >open34
sort won34 open34 |cmp - <(kids "$r")
echo 'With rh1b, 18/19 after 32.Kd3 Kd7. Under 33.Rh2 gxh2, 6/9. Remaining moves are 34.Kc3, 34.Kc4 and 34.Kd2.'
