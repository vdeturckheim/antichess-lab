#!/usr/bin/env bash
# Compare independent historical task batches with a later frozen status.
set -euo pipefail
export LC_ALL=C
bin=${1:?candidate}
status=${2:?latest.tsv}
shift 2
(( $# > 0 )) || exit 2
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
echo 'tasks_sha256,task_rows,open_rows,open_sha256'
for batch;do
    awk -F'\t' 'FILENAME==ARGV[1]{f[$1]=$2;next}
        $2==0 && ($1 in f) && f[$1]==$7 {print $1}' "$batch" "$status" >"$tmp/ref"
    "$bin" --open "$batch" "$status" >"$tmp/fast"
    cmp "$tmp/ref" "$tmp/fast"
    echo "$(sha256sum <"$batch"|cut -d' ' -f1),$(wc -l <"$batch"),$(wc -l <"$tmp/ref"),$(sha256sum <"$tmp/ref"|cut -d' ' -f1)"
done
