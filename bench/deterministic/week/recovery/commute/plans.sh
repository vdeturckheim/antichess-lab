#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
# Partial Black plans from two disjoint 6... captures.
rx=xc2c4b8c6d1c2f7f5c2f5b7b5f5b5c6b4b5d7b4a2a1a2
b=${rx}c8d7a2a7a8a7
q=${rx}d8d7a2a7a8a7
D=${q}d2d3d7d3e2d3g7g5c1g5c8f5g5e7f5d3
Db=${b}d2d3g7g5c1g5d7f5g5e7d8d3e2d3f5d3
Dc=${b}d2d3g7g5c1g5d7f5g5e7d8d3e7f8e8f8e2d3f5d3f1d3
H=${q}h2h3d7d2b1d2c8h3h1h3e8d7h3h7h8h7
Hb=${b}h2h3d7h3h1h3d8d2b1d2e8d7h3h7h8h7
P=${D}e7f8e8f8f1d3
Pb=${Db}e7f8e8f8f1d3
tail=g8e7d3h7h8h7c4c5
bsuffix=b2b4a7a5b4a5c7c5d2b1g7g5c1g5d7c6g5e7
esuffix=e2e4a7a4b2b3a4c4b3c4c7c5
missing=("$bsuffix" c4c5 "${esuffix}e1e2d7c6e2d3" "${esuffix}g1e2d7c6e2c3" "${esuffix}g1e2d7c6e2d4")
printf '%s\n' "${P}$tail" "${missing[@]/#/$H}" >leaders
printf '%s\n' "${P}$tail" "${Pb}$tail" "${Dc}$tail" "${missing[@]/#/$H}" "${missing[@]/#/$Hb}" >plans
printf '%s\n' "${b}"{d2d3,h2h3} "${q}"{d2d3,h2h3} >starts
