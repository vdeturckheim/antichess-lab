#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
bash tests/c4-evidence.sh
bash bench/c4root/check-later.sh
bash bench/c4root/bridge/replay.sh
bash proving-c4/a6/verify.sh
bash proving-c4/captures/verify.sh
bash proving-c4/nxa6/verify.sh
bash proving-c4/mixed-tt/verify.sh
bash proving-c4/nxa6/rook/verify.sh
bash proving-c4/geometry/verify.sh
bash proving-c4/priority/replay.sh
bash proving-c4/priority/check.sh

bash proving-c4/rc1/verify.sh
bash proving-c4/nxa6/rook/ra1/replay.sh
bash proving-c4/king/verify.sh
bash proving-c4/rc1/h5/verify.sh
bash proving-c4/rc1/promotions/kings/verify.sh
bash proving-c4/rc1/g4/verify.sh
