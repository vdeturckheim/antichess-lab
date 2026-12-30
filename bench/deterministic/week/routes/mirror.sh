#!/usr/bin/env bash
# From each worker home, run export on all four, then pull on all four.
# bash mirror.sh export|pull|verify GENERATION VAULT
# Snapshots are consistent per database. The four live clocks are independent.
set -euo pipefail
umask 077
export LC_ALL=C
action=$1 generation=$2 vault=$3
[[ $action =~ ^(export|pull|verify)$ && $generation =~ ^[A-Za-z0-9][A-Za-z0-9_-]{0,47}$ ]]
rank=$(<"$vault/rank")
[[ $rank =~ ^[0-3]$ && $(wc -l <"$vault/peers") == 4 ]]
dir=mirrors/$generation
remote=${MIRROR_PATH:-antichess-lab/build/week/mirrors}
floor=${MIN_FREE_KB:-150000000}
[[ $floor =~ ^[1-9][0-9]{0,11}$ && $remote =~ ^[a-zA-Z0-9_/-]+$ && $remote != /* ]]
check(){
    (
        cd "$1"
        [[ -s $2.db && ! -L $2.db && -f $2.sha256 && ! -L $2.sha256 ]]
        sha256sum "$2.db" |cmp - "$2.sha256"
        [[ $(sqlite3 -readonly "file:$2.db?immutable=1" 'PRAGMA quick_check;') == ok ]]
    )
}
complete(){
    (cd "$dir"; cat {0..3}.sha256 |cmp - SHA256SUMS)
    for i in {0..3};do check "$dir" "$i";done
    echo "$generation rank $rank verified"
}
if [[ $action == verify ]];then complete;exit;fi
mkdir -p mirrors
exec 9>"mirrors/.$generation.lock"
flock -n 9
mkdir -p "$dir"
if [[ -e $dir/SHA256SUMS ]];then complete;exit;fi
tmp=$(mktemp -d "mirrors/.$generation.XXXXXXXX")
trap 'rm -rf -- "$tmp"' EXIT
room(){
    local free
    free=$(df -Pk mirrors|awk 'END{print $4}')
    # Keep a staging margin above the campaign guard.
    limit=$(( (free-floor-131072)*1024 ))
    ((limit>0)) || { echo "insufficient free space" >&2;exit 1; }
}
publish(){
    local i=$1
    check "$tmp" "$i"
    room
    chmod 400 "$tmp/$i.db" "$tmp/$i.sha256"
    # A crash between links leaves a valid database. Recover its digest on
    # retry from the peer for imports, or from the local export.
    if [[ ! -e $dir/$i.db ]];then ln "$tmp/$i.db" "$dir/$i.db";fi
    if [[ ! -e $dir/$i.sha256 ]];then ln "$tmp/$i.sha256" "$dir/$i.sha256";fi
    check "$dir" "$i"
}
if [[ $action == export ]];then
    if [[ ! -f $dir/$rank.sha256 ]];then
        if [[ -f $dir/$rank.db ]];then
            ln "$dir/$rank.db" "$tmp/$rank.db"
        else
            [[ -s pool.db ]]
            room
            bytes=$(stat -c %s pool.db)
            if [[ -f pool.db-wal ]];then bytes=$((bytes+$(stat -c %s pool.db-wal)));fi
            ((bytes<limit))
            sqlite3 -readonly -cmd '.timeout 45000' pool.db ".backup $tmp/$rank.db"
            # Normalize the private snapshot only, so readers need no WAL.
            [[ $(sqlite3 "$tmp/$rank.db" 'PRAGMA journal_mode=DELETE;') == delete ]]
        fi
        (cd "$tmp";sha256sum "$rank.db" >"$rank.sha256")
        publish "$rank"
    else
        check "$dir" "$rank"
    fi
    echo "$generation rank $rank exported"
    exit
fi
check "$dir" "$rank"
export RSYNC_RSH="ssh -o BatchMode=yes -o StrictHostKeyChecking=yes -o ConnectTimeout=5"
for i in {0..3};do
    if [[ ! -e $dir/$i.sha256 ]];then
        host=$(awk -v n=$((i+1)) 'NR==n{print $1}' "$vault/peers")
        [[ $host =~ ^[a-zA-Z0-9][a-zA-Z0-9.-]*$ ]]
        room
        rsync --timeout=90 --max-size=256 "$host:$remote/$generation/$i.sha256" "$tmp/"
        rsync --timeout=180 --max-size="$limit" "$host:$remote/$generation/$i.db" "$tmp/"
        publish "$i"
    else
        check "$dir" "$i"
    fi
done
cat "$dir"/{0..3}.sha256 >"$tmp/SHA256SUMS"
chmod 400 "$tmp/SHA256SUMS"
ln "$tmp/SHA256SUMS" "$dir/SHA256SUMS"
chmod 500 "$dir"
echo "$generation rank $rank ready"
