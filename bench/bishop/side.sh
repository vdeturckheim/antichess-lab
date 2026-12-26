#!/usr/bin/env bash
set -euo pipefail
source bench/bishop/common
{ kids "$queen h7g7"; kids "$root c2h7";kids "$root a2a7"; } |MOVE_ORDER=0 DEPTH=23 "$wave" b11 15800000 19 7 2 white
