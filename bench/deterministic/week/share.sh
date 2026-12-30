#!/usr/bin/env bash
# Exchange immutable, content-addressed proof bundles. Only the configured
# four lab workers participate. An unavailable rank does not block search.
set -euo pipefail
umask 077
export LC_ALL=C
w=$(realpath "$1")
vault=$(realpath "$2")
rank=$(<"$vault/rank")
[[ $rank =~ ^[0-3]$ && $(wc -l <"$vault/peers") == 4 ]]
mkdir -p exchange
exec 8>exchange/publish.lock
flock -n 8
db=$PWD/pool.db
dest=$(mktemp -d exchange/.incoming.XXXXXXXX)
trap 'rm -rf -- "$dest"' EXIT
# Stable symlink target, even if a new round finishes meanwhile.
current=$(realpath current)
cut -f1 "$current/status.tsv" >"$dest/keys"
# Publish the checked White fourth-move siblings too. A peer without them
# would count the entire row as open and could repeat the assigned work.
awk 'length($1)==25 && !$2{print $1}' "$current/status.tsv" >"$dest/unresolved"
if [[ -s $dest/unresolved ]];then
    "$w/check" --positions <"$dest/unresolved" |"$w/expand" |cut -f1 >>"$dest/keys"
fi
if [[ -s routes.rank ]];then
    schedule=$(realpath routes.current)
    cat "$schedule/sync.keys" >>"$dest/keys"
    # Include successful counterplay against the proposed winners too.
    # A repetition-risk option stays open and is never a lookup request.
    if [[ -s $schedule/choices.tsv ]];then
        awk '$4 && $6=="legal"{print $3}' "$schedule/choices.tsv" >>"$dest/keys"
    fi
fi
sort -u "$dest/keys" |"$w/book" "$db" probe >"$dest/data"
"$w/check" <"$dest/data" >"$dest/verified"
"$w/bits" <"$dest/data" |cmp - "$dest/verified"
awk 'FILENAME==ARGV[1]{s[$1]=$2;next}$2 && s[$1]!=$2{exit 1}' "$dest/verified" "$current/status.tsv"
awk 'length($1)==29{n++;total+=$3}END{print "support",n+0,total+0}' "$dest/verified"
zstd -q -3 -T1 -c "$dest/data" >"$dest/segment"
hash=$(sha256sum "$dest/segment"|cut -d' ' -f1)
mv "$dest/segment" "exchange/$hash.zst"
echo "$hash" >"$dest/head"
mv -T "$dest/head" exchange/head
export RSYNC_RSH="ssh -o BatchMode=yes -o StrictHostKeyChecking=yes -o ConnectTimeout=5"
for i in {0..3};do
    ((i!=rank)) || continue
    host=$(awk -v i=$((i+1)) 'NR==i{print $1}' "$vault/peers")
    [[ $host =~ ^[a-zA-Z0-9.]+$ && $host != -* ]] || exit 2
    remote=${SHARE_PATH:-antichess-lab/build/week/exchange}
    [[ $remote =~ ^[a-zA-Z0-9_/-]+$ ]]
    if ! rsync -t --timeout=30 "$host:$remote/head" "$dest/head.$i" 2>"$dest/network";then
        echo "deferred rank $i";continue
    fi
    hash=$(<"$dest/head.$i")
    [[ $hash =~ ^[a-f0-9]{64}$ ]] || exit 2
    if [[ -s exchange/import.$i && $(<"exchange/import.$i") == "$hash" ]];then continue;fi
    if ! rsync -t --timeout=90 "$host:$remote/$hash.zst" "$dest/input" 2>"$dest/network";then
        echo "deferred rank $i";continue
    fi
    echo "$hash  $dest/input" |sha256sum -c --quiet
    zstd -qdc "$dest/input" >"$dest/rows"
    "$w/check" <"$dest/rows" >"$dest/checked"
    "$w/bits" <"$dest/rows"|cmp - "$dest/checked"
    "$w/book" "$db" add <"$dest/rows"
    mv -T "$dest/input" "exchange/$hash.zst"
    mv -T "$dest/head.$i" "exchange/import.$i"
    echo "received rank $i"
done
