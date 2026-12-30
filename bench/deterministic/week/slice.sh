#!/usr/bin/env bash
set -euo pipefail
umask 077
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
owner=$(realpath "$2")
lane=$(realpath "$3")
until=$4
seq=$5
home=$PWD
mkdir -p gpu
name=$(printf '%07d' "$seq")
mkdir "gpu/$name"
cd "gpu/$name"
prefix=
# Alternate the opening tree and exact interior obligations. Every task
# starts with the requested winner on move. Keep their estimates separate.
if [[ -s $home/routes.rank && -s $home/routes.current/local.tsv ]] && (( seq%5<${ROUTE_SLICES:-3} ));then
    awk -v inner="$((seq%2))" -f "$p/routes/seeds.awk" "$home/routes.current/local.tsv" >ROUTES
    cut -f2 ROUTES |sort -u >seed
    : >index
    : >hints
    prefix=routes.
    export INTERIOR=1 WARM=3 MAX_BYTES=212 CUT_TARGETS=192 CUT_LEAVES=768
else
    unset INTERIOR
    cp "$home/seed" seed
    ln "$home/index" index
    ln "$home/hints" hints
fi
export LEDGER=$home/pool.db RNG=$((seq+19)) MODE=$((seq%3+1)) WIDTH=${WIDTH:-256}
export STEPS=${STEPS:-144} TREE_NODES=${TREE_NODES:-1600000}
# One slice in seven remains a fresh control, including a chance to use
# the same budget with a different ordering. This file names a private
# binary directory, and can be removed between waves to disable resumption.
if [[ -s $home/resume.path ]] && ((seq%7!=0));then
    next=$(realpath "$(<"$home/resume.path")")
    [[ -x $next/tree && -x $next/preload && -x $next/scout && -x $next/check && -x $next/bits ]]
    w=$next
    export RESUME_DB=$home/${prefix}resume.db TREE_NODES=${CONTINUATION_NODES:-3600000}
    touch CONTINUATION
else
    unset RESUME_DB
fi
export SCOUT_PARENTS=0
case $((seq%4)) in
  0) export BUDGETS=16000,64000,256000 SCOUT_POLICY=bands128;;
  1) export BUDGETS=64000 SCOUT_POLICY=counter128;;
  2) export BUDGETS=32000,128000,512000 SCOUT_POLICY=counter128;;
  3) export BUDGETS=128000 SCOUT_POLICY=material128;;
esac
echo "$RNG $MODE $WIDTH $BUDGETS $SCOUT_POLICY" >settings
if [[ -s $home/${prefix}rolling ]];then ln "$home/${prefix}rolling" rolling;fi
bash "$p/epoch.sh" "$w" "$owner" "$w/check" "$w/bits" "$until"
sha256sum -c --quiet summary.sha256
if [[ -s boundary.tsv || -s claims.tsv || -s intermediate.tsv ]];then
    bash "$p/validate.sh" "$w" "$home" "$lane"
    # Optional cuts are frequent. Retain their compressed book and audit
    # indexes without storing five raw copies in every completed slice.
    if [[ ! -s claims.tsv ]];then
        if [[ -e VERIFIED ]];then zstd -q -t verified.tsv.zst;fi
        rm -f replay/{optional,cut,top,all}
    fi
fi
if [[ -d replay ]];then
    # Verified rows are in verified.tsv.zst. Preserve the other audit data
    # and cuts compressed, never leave expanded copies for the whole week.
    tar -cf - replay |zstd -q -T1 -1 >replay.tar.zst
    zstd -q -t replay.tar.zst
    rm -rf replay
fi
if [[ -s unknown ]];then
    { if [[ -s rolling ]];then cat rolling;fi;cat unknown; }|tail -n 360000 >"$home/${prefix}rolling.tmp"
    mv -Tf "$home/${prefix}rolling.tmp" "$home/${prefix}rolling"
fi
cp replies.tsv "$home/${prefix}pressure.next"
mv -Tf "$home/${prefix}pressure.next" "$home/${prefix}pressure"
# Pack only the bulky generated work products. Keep the original journal
# and the database independent. Validate the archive before retiring files.
tar -cf - runs |zstd -q -1 -T1 >chunks.tmp
zstd -q -t chunks.tmp
mv chunks.tmp chunks.tar.zst
rm -rf runs
rm -f rolling index hints unknown
if [[ -e changes.log ]];then zstd -q -1 --rm changes.log;fi
files=(chunks.tar.zst summary.sha256 settings)
if [[ -f ROUTES ]];then files+=(ROUTES seed);fi
if [[ -f VERIFIED ]];then files+=(verified.tsv.zst);fi
if [[ -e replay.tar.zst ]];then files+=(replay.tar.zst);fi
sha256sum "${files[@]}" >SHA256SUMS
touch SEALED
awk -v n="$seq" 'NR>1{q+=$4;w+=$5;a+=$6;p+=$7;s+=$8;t+=$3}
 END{print "gpu",n,NR-1,q,w,a,p,s,t}' rounds.tsv
