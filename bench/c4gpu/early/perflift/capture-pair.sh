#!/usr/bin/env bash
# Called by rolling.sh in an isolated temporary directory. A and B must
# contain complete journal records and the earlier graph must be a prefix.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
src=$(realpath "${1:?worker directory}")
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
capture(){
    local target=$1
    local files=("$src/seed" "$src/all.tsv" "$src/trees/certificates.tsv")
    mkdir -p "$target/trees" || return 1
    stat -c '%i %s %y' "${files[@]}" >"$target/before" || return 1
    cp "$src"/{seed,all.tsv} "$target/" || return 1
    cp "$src/trees/certificates.tsv" "$target/trees/" || return 1
    stat -c '%i %s %y' "${files[@]}" >"$target/after" || return 1
    cmp -s "$target/before" "$target/after" || return 1
    for f in "$target/all.tsv" "$target/trees/certificates.tsv";do
        [[ $(tail -c 1 "$f"|wc -l) == 1 ]] || return 1
    done
}
stable_copy(){
    capture "$1" && return 0
    sleep 4
    capture "$1"
}
stable_copy "$tmp/a" || exit 75
rows=$(stat -c '%s' "$tmp/a/all.tsv")
bytes=$(stat -c '%s' "$tmp/a/trees/certificates.tsv")
ready=0
for ((i=0;i<30;++i));do
    sleep 5
    [[ -s $src/all.tsv && -s $src/trees/certificates.tsv ]] || exit 75
    if (( $(stat -c '%s' "$src/all.tsv")>rows &&
          $(stat -c '%s' "$src/trees/certificates.tsv")>bytes ));then
        stable_copy "$tmp/b" || exit 75
        ready=1
        break
    fi
done
(( ready )) || exit 75
cmp -s "$tmp/a/seed" "$tmp/b/seed" || exit 75
head -c "$rows" "$tmp/b/all.tsv" | cmp -s "$tmp/a/all.tsv" - || exit 75
bash "$p/resident.sh" "$tmp/a" "$tmp/b"
