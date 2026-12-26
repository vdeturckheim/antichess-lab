#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
for file in front.md long/{b5,offer,flanks}.md practice.md long/{black,endings,c4}.md back.md; do
  sed 's|](\.\./figures/|](figures/|g' "$file"
  printf '\n'
done > chapters.md
