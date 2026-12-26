#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../../.."
bash bench/c4root/bridge/replay.sh
bash proving-c4/nxa6/verify.sh
bash proving-c4/nxa6/rook/verify.sh
cd proving-c4/rc1
bash verify.sh
[[ $(cat direct/table.list) == 'e5.txt e6e5' ]]
grep -Fxq 'e6e5.txt e6e5' direct/white/table.list
BRANCH=direct bash e5/tables.sh
BRANCH=response bash e5/tables.sh
echo '20...e5 draws. Black can avoid losing after 15...axb3, conditional on WDL.'
