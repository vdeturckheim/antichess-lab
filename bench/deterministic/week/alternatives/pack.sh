#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
test -f cpu/COMPLETE && test -f cuda/COMPLETE
mkdir "$1"
cp cpu.time cuda.time "$1/"
cp cpu/metrics.tsv "$1/cpu.metrics"
cp cpu/proofs.tsv.gz "$1/cpu.gz"
cp cuda/rounds.tsv "$1/cuda.rounds"
cp cuda/scores.tsv "$1/cuda.scores"
gzip -nc cuda/proofs.tsv >"$1/cuda.gz"
cd "$1"
sha256sum -- * >SHA256SUMS
