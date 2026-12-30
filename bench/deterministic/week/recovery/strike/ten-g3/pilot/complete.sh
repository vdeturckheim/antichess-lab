#!/usr/bin/env bash
# A missing material class can stop production far below a pilot exit.
# Reuse supplied table files first. Network retrieval requires an explicit cap.
set -euo pipefail
export LC_ALL=C ANTICHESS_TRACE_MISSING=1
umask 077
[[ $# == 6 ]] || { echo 'usage: complete.sh BIN KEY PLAN STEPS NEW_DIR MAX_DOWNLOADS' >&2; exit 2; }
bin=$(realpath "$1")
key=$2
plan=$(realpath "$3")
steps=$4
limit=$6
[[ $limit =~ ^(0|[1-9][0-9]{0,2})$ && $steps =~ ^[1-9][0-9]*$ ]]
side=${PILOT_SIDE:-black}
sign=${PILOT_SIGN:-1}
[[ $side == black || $side == white ]]
[[ $sign == 1 || $sign == -1 ]]
export PILOT_SIDE=$side PILOT_SIGN=$sign
: "${WDL:?absolute table directories required}"
mkdir "$5";cd "$5"
mkdir tables
export WDL="$PWD/tables:$WDL"
n=0
for ((i=0;i<=limit;i++));do
    rc=0
    /usr/bin/time -o "$i.time" -f '%e\t%M' "$bin/finish" "$key" "$plan" "$steps" "$i.candidate" \
        >"$i.tsv" 2>"$i.log" || rc=$?
    if [[ $rc == 0 ]];then
        f=$i.candidate
        printf '%s\t1\n' "$key" >"$f/manifest"
        for v in verify verifybits;do
            "$bin/$side/$v" "$f" <"$f/manifest" >"$f/$v.sign"
        done
        cmp "$f/verify.sign" "$f/verifybits.sign"
        awk -v k="$key" -v s="$sign" 'NF!=6||$1!=k||$2!=s{exit 1}END{if(NR!=1)exit 1}' "$f/verify.sign"
        mv "$f" verified
        cat verified/verify.sign
        exit 0
    fi
    [[ $rc == 2 ]] || exit "$rc"
    # Prefer WDL files. An unavailable DTZ metric alone need not be fatal.
    awk -F '\t' '$1=="MISSING" && NF==2 && length($2)<=11 && $2~/^[KQRBNP]+v[KQRBNP]+\.[gs]tb[wz]$/ {
        print (substr($2,length($2))=="w"?1:2),$2}' "$i.log" |sort -u >"$i.missing"
    added=0
    while read -r _ name;do
        if ((n>=limit));then break;fi
        if [[ -e tables/$name || -e tables/$name.failed ]];then continue;fi
        if ! df -Pk . |awk -v m="${MIN_FREE_KB:-4000000}" 'END{exit !($4>m+70000)}';then break;fi
        ((++n))
        folder=2-3-4-5-giveaway
        if [[ $name == *.stb? ]];then folder=2-3-4-5-pawnless;fi
        if curl -fsSL --proto '=https' --max-time 60 --max-filesize 67108864 --retry 1 \
            "https://tablebase.lichess.ovh/tables/antichess/$folder/$name" -o "tables/$name.part";then
            mv "tables/$name.part" "tables/$name"
            (cd tables;sha256sum "$name") >>added.sha256
            ((++added))
        else touch "tables/$name.failed";fi
    done <"$i.missing"
    if ((added==0));then break;fi
done
echo 'No verified strategy' >&2
exit 3
