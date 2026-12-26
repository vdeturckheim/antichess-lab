#!/usr/bin/env bash
set -euo pipefail
source bench/bishop/common
get(){ sed -n "${2}p" "$d/b$1/list" |cut -d' ' -f2-; }
shared=$(get 22 368)
alternate=$(get 24 1)
[[ $("$d/paths" fen "$start" $shared) == "$("$d/paths" fen "$start" $alternate)" ]]
# Both move orders reach the same FEN. Check the resulting strategy again
# from each earlier stem to cover every new history and every defense.
for i in 142 134;do
  stem=$(get 7 "$i")
  if [[ $i == 142 ]];then name=nc6;else name=e5;fi
  p=$("$d/paths" fen "$start" $stem)
  awk -F, -v prefix="$stem " -v a="$shared" -v b="$alternate" -v dir="$d" '
    $5=="whitegraph" {
      path=$4
      if(index(path,a)==1) path=b substr(path,length(a)+1)
      if(index($4,prefix)==1) path=$4
      if(index(path,prefix)==1)
        print dir "/" $1 "/" $2 ".dag",substr(path,length(prefix)+1)
    }' "$d"/b[0-9]*/*.csv|LC_ALL=C sort|"$d/join" "$p" > "$s/$name.dag"
  stats=$("$d/check-white" "$p" "$s/$name.dag")
  printf '%s\t%s\t%s\n' "$name" "$stats" "$stem"
done >"$s/joined.tsv"
