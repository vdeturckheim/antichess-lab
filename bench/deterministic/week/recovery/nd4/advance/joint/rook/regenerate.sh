#!/usr/bin/env bash
# Recreate the same decisions under pinned, separate table inventories.
set -euo pipefail
export LC_ALL=C PILOT_SIDE=black PILOT_SIGN=1 PILOT_PRUNE=6 WDL_PIECES=6
[[ $# == 4 ]] || { echo 'usage: regenerate.sh PILOT SEED_TABLES FINISH_TABLES NEW_DIR' >&2;exit 2; }
pilot=$(realpath "$1")
seed=$(realpath "$2")
finish=$(realpath "$3")
d=$(cd "$(dirname "$0")" && pwd)
mkdir "$4";cd "$4"
mkdir small full
link_tables(){
    local table digest
    while read -r digest table;do
        [[ $table =~ ^[KQRBNP]+v[KQRBNP]+\.[sg]tb[wz]$ ]]
        ln -s "$1/$table" "$2/$table"
    done <"$d/$3.sha256"
    (cd "$2";sha256sum --quiet -c "$d/$3.sha256")
}
link_tables "$seed" small small
link_tables "$finish" full tables
read -r key depth slots steps profile scale <"$d/request"
WDL=$PWD/small "$pilot/pilot" "$key" "$depth" "$slots" "$profile" "$scale" >plan 2>pilot.log
zstd -dcq "$d/plan.zst" |cmp - plan
WDL=$PWD/full "$pilot/finish" "$key" plan "$steps" proof >finish.tsv
zstd -dcq "$d/black.zst" |cmp - proof/1.dag
printf '%s\t1\n' "$key" >manifest
for v in verify verifybits;do
    "$pilot/black/$v" proof <manifest |cmp - <(head -1 "$d/wins")
done
touch COMPLETE
