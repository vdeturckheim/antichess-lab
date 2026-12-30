#!/usr/bin/env bash
# Offline safety policy and exact prefix comparisons. No search or tables.
set -euo pipefail
export LC_ALL=C
[[ $# == 1 ]] || { echo 'usage: replay.sh NEW_OUTPUT' >&2;exit 1; }
d=$(cd "$(dirname "$0")" && pwd)
week=${WEEK_DIR:-$(realpath "$d/../../..")}
repo=$(realpath "$week/../../..")
src="$week/recovery/strike/nxh3/kd8"
mkdir "$1";cd "$1"
root=$(cat "$d/root")
[[ "$root" == "$(sed -n '3p' "$week/recovery/qa4-nc3/targets" |cut -c1-93)" ]]
cc=("${CXX:-c++}" -std=c++23 -O3 -I"$repo")
"${cc[@]}" "$d/orders.cpp" -o orders-mail
"${cc[@]}" -DBITBOARD "$d/orders.cpp" -o orders-bits
./orders-mail "$root" >orders
./orders-bits "$root" |cmp - orders
[[ $(head -1 orders) == "$root" && $(wc -l <orders) == 4 ]]
zstd -qdc "$d/white.zst" >policy
for tool in mail bits;do
  "${cc[@]}" "$src/$tool.cpp" -o "$tool"
  if "./$tool" "$root" </dev/null >/dev/null 2>&1;then exit 1;fi
  "./$tool" "$root" <policy >"$tool.stats"
  cmp "$tool.stats" "$d/stats"
done
cat mail.stats
echo 'White can avoid defeat after 12.Rxe7.'
