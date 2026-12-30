#!/usr/bin/env bash
# Repeat one fixed-budget 17.cxd5 control. Record failures as open.
set -euo pipefail
export LC_ALL=C
[[ $# == 4 && $2 =~ ^[0123]$ && $3 =~ ^(direct|confirm|matched|thin)$ ]] || {
    echo 'usage: control.sh PILOT_BIN RANK direct|confirm|matched|thin NEW_DIRECTORY' >&2;exit 2;
}
: "${WDL:?set local table directories}"
bin=$(realpath "$1")
d=$(cd "$(dirname "$0")" && pwd)
row=$d/rank$2
trial=$3
key=$(cut -f1 "$d/seed.tsv")
read -r pieces slots steps profile scale prune < <(
    awk -v t="$trial" '$1==t{print $2,$3,$4,$5,$6,$7}' "$row/controls.tsv")
mkdir "$4";cd "$4"
if [[ $trial == thin || $trial == matched ]];then
    if [[ $trial == matched ]];then awk '{print $2}' "$d/common.sha256" >names;else cp "$row/thin" names;fi
    IFS=: read -ra dirs <<<"$WDL"
    mkdir selected
    for dir in "${dirs[@]}";do
        [[ $dir == /* ]] || { echo "use absolute directories" >&2;exit 1; }
        while read -r name;do
            [[ $name =~ ^[BKNPQR]+v[BKNPQR]+\.[gs]tbw$ ]]
            if [[ -s $dir/$name ]];then ln -sf "$dir/$name" "selected/$name";fi
        done <names
    done
    (cd selected;ls -1 |cmp - ../names;sha256sum -c --quiet "$d/common.sha256")
    export WDL=$PWD/selected
fi
export PILOT_SIDE=black PILOT_SIGN=1 PILOT_DEFER_MISSING=1 PILOT_RESET_DEPTH=14
export PILOT_PRUNE=$prune WDL_PIECES=$prune
unset PILOT_RESUME_PREFIX PILOT_RESUME_MOVES PILOT_GRAFT PILOT_REPLAN PILOT_REPLAN_QUIET
ulimit -c 0
ulimit -v 6350000
rc=0
/usr/bin/time -o time -f '%e %M %x' bash "$d/../run.sh" "$bin" "$key" search \
    "$pieces" "$slots" "$steps" "$profile" "$scale" >log 2>&1 || rc=$?
head -1 search/pilot.log
tail -1 time
if ((rc==0));then cat search/verified/sign;else echo OPEN;fi
exit "$rc"
