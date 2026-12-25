#!/usr/bin/env bash
# Regenerate the full census, spectra, examples and proof DAGs.
# Requires the 175 complete homogeneous rank archives under $base.
set -euo pipefail
export LC_ALL=C
src=bench/endgame-study/tempo
base=${1:-build/seven}
out=${2:-build/tempo-reproduction}
census=${CENSUS:-bench/seven}
mkdir -p "$out"
tmp=$(mktemp -d "$out/raw.XXXXXXXX")
trap 'rm -rf "$tmp"' EXIT
stage="$tmp/stage"
mkdir -p "$stage"
cxx=${CXX:-c++}
nvcc=${NVCC:-nvcc}
export OMP_NUM_THREADS=${OMP_NUM_THREADS:-3} OMP_WAIT_POLICY=PASSIVE
"$cxx" -std=c++20 -O3 -fopenmp "$src/scan.cpp" -lzstd "${CRYPTO:--l:libcrypto.so.3}" -o "$tmp/scan"
"$nvcc" -arch="${ARCH:-sm_121}" -O3 -std=c++20 "$src/audit.cu" -o "$tmp/audit"
for prog in orbits report switch;do
  "$cxx" -std=c++20 -O3 "$src/$prog.cpp" -o "$tmp/$prog"
done
for prog in export check;do
  "$cxx" -std=c++20 -O3 "bench/seven/certs/$prog.cpp" -o "$tmp/$prog"
done
"$tmp/switch" "$tmp" >"$tmp/switches.csv"
for pair in {B,K,N,Q,R}{B,K,N,Q,R};do
  echo "$pair" >&2
  "$tmp/scan" "$base" "$pair" >"$tmp/$pair.csv" 2>"$tmp/$pair.sha"
  files=()
  letters=""
  for n in 1 2 3 4 5 6 7;do
    letters="${letters}${pair:0:1}"
    level=data
    if [[ "$n" = 7 ]];then level=large;fi
    files+=("$base/$level/$pair/${letters}v${pair:1:1}.i16.zst")
  done
  zstd -dcq "${files[@]}" | "$tmp/audit" "$pair" "$tmp/$pair.csv" >"$tmp/$pair.hist" 2>"$tmp/$pair.report"
  case "$pair" in
    KR) wanted=(KKKvR KKKKvR); limit=4;;
    NK) wanted=(NNNNNNvK NNNNNNNvK); limit=7;;
    NB) wanted=(NNNNNNNvB); limit=7;;
    *) continue;;
  esac
  for file in "${files[@]:0:limit}";do
    rank=$(basename "$file" .zst)
    zstd -dcq "$file" >"$stage/$rank"
    digest=$(awk -v f="$rank" '$2==f{print $1}' "$census"/{results,large}/tables.sha256)
    printf '%s  %s\n' "$digest" "$stage/$rank" | sha256sum -c -
  done
  for m in "${wanted[@]}";do
    ww=48
    if [[ "$m" == KKKvR ]];then ww=46;fi
    "$tmp/orbits" "$stage/$m.i16" "$m" 45 "$ww" >"$tmp/$m.groups"
    bash "$src/prove.sh" "$tmp" "$stage" "$tmp/$m.groups" >"$tmp/$m.proofs"
  done
  rm "$stage"/*.i16
done
bash "$src/assemble.sh" "$tmp" "$out"
bash "$src/verify.sh" "$out"
for file in counts examples spectrum checks switches proofs orbits summary;do
  diff "$src/$file.csv" "$out/$file.csv"
done
