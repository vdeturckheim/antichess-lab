#!/usr/bin/env bash
# Conditional 19...Ne8 coverage, with five unresolved branches.
set -euo pipefail
[[ $# == 4 ]]||{ echo 'usage: frontier.sh WEEK_BIN CHECKERS JOIN_BIN NEW_DIR' >&2;exit 2; }
here=$(cd "$(dirname "$0")"&&pwd)
join=$(realpath "$3")
mkdir "$4"
bash "$here/../rise8/replay.sh" "$1" "$2" "$3" "$4/old"
bash "$here/replay.sh" "$1" "$2" "$3" "$4/new"
cd "$4"
start=$(bash "$here/start.sh")
root=$(cat "$here/../../anchor")a6c8d7c8g1h3f6e8
grep -Fqx "$start" old/h1h4.open
grep -Fvx "$start" old/h1h4.open >open
cat old/h1h4.verified new/verified >verified
[[ $(wc -l <open) == 5 && $(wc -l <verified) == 116 ]]
for t in connect connectbits;do
    cat verified open |"$join/$t" "$root" >"$t.conditional"
done
cmp connect.conditional connectbits.conditional
echo 'Conditional only, 116 checked leaves plus five open histories'
cat connect.conditional
