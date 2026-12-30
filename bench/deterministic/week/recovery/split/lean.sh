#!/usr/bin/env bash
# Diagnostic. Lower the direct arm's budget to check a possible time confound.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
bin=$(realpath "$1")
dispatch=$(realpath "$2")
mkdir -- "$3"
dir=$(realpath "$3")
for pass in 1 2;do
    names=(full21 witness19 stalls14 deep27 scoop9 covered11 missing13)
    if ((pass==2));then names=(missing13 covered11 scoop9 deep27 stalls14 witness19 full21);fi
    for name in "${names[@]}";do
        case $name in
            deep27) slots=800000 ;;
            scoop9) slots=2400000 ;;
            stalls14) slots=1500000 ;;
            covered11|missing13) slots=1700000 ;;
            *) slots=1024000 ;;
        esac
        if ! awk '/^MemAvailable:/{if ($2>=44040192)ok=1}END{exit !ok}' /proc/meminfo;then echo "Need 42 GiB available memory before a trial" >&2;exit 1;fi
        echo "Pass $pass $name direct"
        "$p/arm.sh" "$bin" "$p/data/$name.keys" direct "$slots" "$dir/$pass-$name-direct" "$dispatch"
    done
done
"$p/report.sh" "$bin" "$dir"
