#!/usr/bin/env bash
# Usage: REPLAY=/path/to/replay bash lookup.sh "full FEN"
set -euo pipefail
fen=$1
[[ $fen =~ ^[pnbrqkPNBRQK1-8/]+\ [wb]\ -\ (-|[a-h][36])\ [0-9]+\ [0-9]+$ ]] || exit 2
position=${fen% *}
row=$(sqlite3 -readonly -tabs results.db "SELECT verdict,archive,start,bytes FROM solved WHERE position='$position' ORDER BY bytes LIMIT 1")
if [[ -z $row && -e vault/leaves/complete ]];then
    for shard in vault/leaves/{0,1,2,3};do
        row=$(sqlite3 -readonly -tabs "$shard/results.db" "SELECT verdict,archive,start,bytes FROM solved WHERE position='$position' ORDER BY bytes LIMIT 1")
        if [[ -n $row ]];then break;fi
    done
fi
if [[ -z $row ]];then echo unknown >&2;exit 3;fi
IFS=$'\t' read -r sign archive start length <<<"$row"
[[ $archive == private/certificates.tsv || $archive == e3/journal || $archive =~ ^rebuilt/x[a-h1-8nrbqk]+\.json$ ]]
if [[ -n ${shard:-} ]];then
    [[ $archive == private/certificates.tsv ]]
    archive=$shard/$archive
fi
tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT
dd if="$archive" bs=1M iflag=skip_bytes,count_bytes skip="$start" count="$length" status=none >"$tmp"
test "$(stat -c %s "$tmp")" = "$length"
printf '\n' >>"$tmp"
result=$("${REPLAY:-../replay}" "$fen" "$tmp")
[[ $sign:$result == 1:win,* || $sign:$result == -1:loss,* ]]
echo "$result" >&2
cat "$tmp"
