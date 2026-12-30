#!/usr/bin/env bash
# Verify the response set after a compulsory king capture.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]]
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
white=$(realpath "$2")
mkdir "$3";cd "$3"
bash "$d/../frontier.sh" "$w" screen
a5=$(grep 'a7a5$' screen/remaining)
echo "$a5"|"$w/check" --positions|"$w/expand"|cut -f1|cmp - <(echo "${a5}b4a5")
echo "${a5}b4a5"|"$w/check" --positions|"$w/expand"|cut -f1|sort >legal
[[ $(wc -l <legal) == 11 ]]
zstd -qdc "$d/../extras.tar.zst" |tar -xf - {25..35}.dag
i=24
: >closed
for pack in "$d"/????;do
    [[ -d $pack ]] || continue
    key=${a5}b4a5${pack##*/}
    grep -Fx "$key" legal >>closed
    printf '%s\t1\n' "$key" >manifest
    i=$((i+1))
    ln -f "$i.dag" 1.dag
    for v in verify verifybits;do
        "$white/$v" . <manifest >"$v.result"
        cmp "$pack/verify.tsv" "$v.result"
    done
    awk -v k="$key" '$1!=k||$2!=1||NF!=6{exit 1}END{if(NR!=1)exit 1}' verify.result
done
[[ $i == 35 ]]
comm -23 legal <(sort closed) >open
wc -l closed open
