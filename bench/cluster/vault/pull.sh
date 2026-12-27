#!/usr/bin/env bash
# peers is a private four-line file containing the SSH host and relative vault path.
set -euo pipefail
umask 077
export LC_ALL=C
rank=$1
[[ $rank =~ ^[0-3]$ ]]
read -r host path < <(sed -n "$((rank+1))p" peers)
[[ $host =~ ^[a-zA-Z0-9.]+$ && $path =~ ^[a-zA-Z0-9_/-]+$ ]]
exec 8>"pull$rank.lock"
flock -n 8
(( $(df -Pk .|awk 'END{print $4}') > 100000000 ))
dest="shard-$rank"
mkdir -p "$dest"
remote="$path/$dest"
export RSYNC_RSH="ssh -o BatchMode=yes -o StrictHostKeyChecking=yes -o ConnectTimeout=5"
list=$($RSYNC_RSH "$host" "cd $remote && ls -1d g????????")
prior=genesis
seq=0
for name in $list;do
    [[ $name == "$(printf 'g%08d' "$seq")" ]]
    dir=$dest/$name
    if [[ ! -d $dir ]];then
        tmp=$(mktemp -d .incoming.XXXXXXXX)
        trap 'rm -rf -- "$tmp"' EXIT
        rsync -rt --timeout=120 "$host:$remote/$name/" "$tmp/"
        [[ $(cat "$tmp/link") == "$rank $name $prior" ]]
        (cd "$tmp";sha256sum -c --quiet SHA256SUMS)
        chmod 400 "$tmp"/*
        sync -f "$tmp"
        mv -T "$tmp" "$dir"
        chmod 500 "$dir"
        sync -f "$dest"
        trap - EXIT
        echo "received $rank $name"
    fi
    [[ $(cat "$dir/link") == "$rank $name $prior" ]]
    prior=$(sha256sum "$dir/SHA256SUMS"|cut -d' ' -f1)
    seq=$((seq+1))
done
(( seq>0 ))
# A peer that lost its newest segment must not roll us back silently.
[[ ! -e "$dest/$(printf 'g%08d' "$seq")" ]]
