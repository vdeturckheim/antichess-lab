#!/usr/bin/env bash
# Verify claims by full history. A plus sign means side-to-move victory.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2"
cd "$2"
bash "$d/../kb4/replay.sh" "$w" kb4
mkdir seeds
zstd -qdc "$d/trees.zst" >source
zstd -qdc "$d/moves.zst" |awk -F '\t' '
    NF!=2||++seen[$1]>1{exit 1}
    {print $1 >"keys"
     f="seeds/" NR ".dag"
     gsub(" ","\n",$2)
     print $2 >f
     close(f)}
    END{if(NR!=11)exit 1}'
moves(){
    echo "$1" |"$w/check" --positions |"$w/expand" |cut -f1 |sort
}
forced(){
    moves "$1" |cmp - <(echo "$1$2")
}
coverage(){
    local k=$1 count=$2
    shift 2
    moves "$k" >all
    test "$(wc -l <all)" = "$count"
    for action;do echo "$k$action";done |sort >holes
    comm -23 holes all >illegal
    test ! -s illegal
    comm -23 all holes >>expected
    cat holes >>open
}
from=$(head -n1 kb4/roots)
from=${from%c3b4}
n=0
while read -r line;do
    k=${line%c3b4}
    for m in b5a3 b5d6;do grep -Fxq "$k$m" kb4/open;done
    a=${k}b5a3
    forced "${k}b5d6" f8d6
    coverage "${k}b5d6f8d6" 18 c3b2 c3c2 c3d2
    coverage "$a" 20 e6e5 e8e7 g8e7 h7h3
    forced "${a}h7h3" g2h3
    coverage "${a}h7h3g2h3" 13 e6e5 e8e7 g8e7
    coverage "${a}g8e7" 22 e2c1 e2d4 a3b5 a3c2 a3b1 c3b4
    for file in source keys;do
        awk -F '\t' -v from="$from" -v to="$k" '
            index($1,from)!=1{exit 1}
            {print to substr($0,length(from)+1)}' "$file" >>"all.$file"
    done
    ((n+=1))
done <kb4/roots
test "$n" = 4
for tool in check bits;do "$w/$tool" <all.source >"$tool.tsv";done
cmp check.tsv bits.tsv
cut -f1 all.source |cmp - <(cut -f1 check.tsv)
awk -F '\t' 'NF!=3||$2!=1||++seen[$1]>1{bad=1} END{exit (bad||NR!=184)}' check.tsv
awk '{print $1 "\t1"}' all.keys >seeds/manifest
for i in {12..44};do ln "seeds/$(((i-1)%11+1)).dag" "seeds/$i.dag";done
for tool in verify-dag verify-dag-bits;do
    "$w/$tool" seeds <seeds/manifest >"$tool.tsv"
    cut -f1,2 "$tool.tsv" |cmp - seeds/manifest
done
cmp verify-dag.tsv verify-dag-bits.tsv
head -n11 verify-dag.tsv |cmp - "$d/stats.tsv"
cut -f1 check.tsv verify-dag.tsv |sort |cmp - <(sort expected)
echo 'Four histories each. 18.Nd6 Bxd6, Black 15/18. 18.Na3, White 16/20.'
echo '18.Na3 Rh3 19.gxh3, White 10/13. 18.Na3 Ne7, Black 16/22.'
