#!/usr/bin/env bash
# Rediscover 8...Bd7 9.Qxe7 with the shared CPU search and legal composition.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2"
cd "$2"
bash "$p/../../alternatives/d5/build.sh" "$w/jobs" shared
a=xc2c4b8c6d1c2f7f5c2f5b7b5f5b5d7d6b5c6d6d5c4d5d8d5c6e8d5a2a1a2c8d7
./shared/split "${a}e8e7g8e7a2a7a8a7g2g4d7g4b1a3" white 91000000 16 4 8 gap.n >knight
./shared/split "${a}e8e7f8e7" black 136000000 16 4 8 gap.b >bishop
cat knight bishop >source
"$w/check" <source >signs
"$w/bits" <source |cmp - signs
"$w/combine" "$p/later/gparents" source >parents
"$w/check" <parents >parent.signs
"$w/bits" <parents |cmp - parent.signs
awk -v a="$a" '$1==a&&$2==1{print;ok=1}END{if(!ok)exit 1}' parent.signs
awk -v a="$a" '$1==a' parents |cmp - <(gzip -dc "$p/bd7.gz")
