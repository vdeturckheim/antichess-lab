#!/usr/bin/env bash
# Divide the 25...a5 reply by the legal choices after 26.Kxa5.
set -euo pipefail
export LC_ALL=C PILOT_SIDE=white PILOT_SIGN=1 PILOT_PRUNE=6
: "${WDL:?provide antichess tables}"
[[ $# == 4 && $4 =~ ^[0-3]$ ]]
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
engine=$(realpath "$2")
mkdir "$3"
cd "$3"
bash "$d/frontier.sh" "$w" screen
root=$(grep 'a7a5$' screen/remaining)
echo "$root"|"$w/check" --positions|"$w/expand"|cut -f1|cmp - <(echo "${root}b4a5")
echo "${root}b4a5"|"$w/check" --positions|"$w/expand"|cut -f1|sort >legal
[[ $(wc -l <legal) == 11 ]]
awk -v r="$4" '(NR-1)%4==r' legal >assigned
for args in '13 10 40000000' '16 4 74000000';do
    read -r profile scale slots <<<"$args"
    while read -r key;do
        m=${key: -4}
        [[ ! -s $m.sign ]] || continue
        [[ ! -e STOP ]] || exit 0
        if (( $(awk '/^MemAvailable:/{print $2}' /proc/meminfo)<43000000 ));then continue;fi
        name=$m-$profile
        rc=0
        bash "$d/../../../pilot/run.sh" "$engine" "$key" "$PWD/$name" 4 "$slots" 30000000 "$profile" "$scale" \
            >"$name.status" 2>"$name.err" || rc=$?
        printf '%s\t%s\t%s\n' "$EPOCHSECONDS" "$name" "$rc" >>timeline
        if ((rc==0));then
            cmp "$name.status" "$name/verified/sign"
            awk -v k="$key" 'NF!=6||$1!=k||$2!=1{exit 1}END{if(NR!=1)exit 1}' "$name.status"
            cp "$name.status" "$m.sign"
        fi
    done <assigned
done
touch COMPLETE
