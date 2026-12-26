#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
{ cat front.md; printf '\n---\n'; cat practice.md; printf '\n---\n'; cat back.md; } >chapters.md
