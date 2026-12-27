#!/usr/bin/env bash
# Install as ./search beside the unchanged ./search.cuda in an adaptive worker.
set -euo pipefail
case ${SCORES:-} in
  waves/*/focus/job*.part)
    wave=${SCORES#waves/}
    wave=${wave%%/*}
    if [[ $wave =~ ^[0-9]+$ && -f deep-width.start && ! -e deep-width.stop ]] &&
       read -r start <deep-width.start && [[ $start =~ ^[0-9]+$ ]] &&
       (( 10#$wave >= 10#$start )); then
      case ${3:-} in
        material128|bands128) set -- "$1" "$2" "${3%128}256" "${@:4}";;
      esac
    fi
    ;;
esac
exec ./search.cuda "$@"
