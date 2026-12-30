#!/usr/bin/env bash
# A local import into an existing SQLite book, checked at every prefix.
set -euo pipefail
umask 077
export LC_ALL=C
w=$(realpath "$1")
dest=$(realpath "$2")
shift 2
cd "$dest"
sha256sum --quiet -c COMPLETE
"$w/check" <all |cmp - all.sign
"$w/bits" <all |cmp - all.sign
for db in "$@";do
    [[ $db == /* && -s $db ]]
    "$w/book" "$db" check
    "$w/book" "$db" add <all
    "$w/book" "$db" check
done
