#!/usr/bin/env bash
# Two passes with reversed order, keeping all four arms cold and independent.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
bin=$(realpath "$1")
dispatch=$(realpath "$2")
mkdir -- "$3"
dir=$(realpath "$3")
for pass in 1 2; do
    for name in full21 witness19 stalls14 deep27 scoop9 covered11 missing13;do
        case $name in
            deep27) slots=1600000 ;;
            scoop9) slots=4800000 ;;
            stalls14) slots=3000000 ;;
            covered11|missing13) slots=3400000 ;;
            *) slots=2048000 ;;
        esac
        modes=(direct adaptive select wide)
        if [[ $name == covered11 || $name == missing13 ]];then modes=(direct wide adaptive select);fi
        for i in 0 1 2 3;do
            if ((pass==2));then j=$((3-i));else j=$i;fi
            mode=${modes[j]}
            # Keep the safety margin above the bounded arena.
            if ! awk '/^MemAvailable:/{if ($2>=44040192)ok=1}END{exit !ok}' /proc/meminfo;then echo "Need 42 GiB available memory before a trial" >&2;exit 1;fi
            echo "Pass $pass $name $mode"
            "$p/arm.sh" "$bin" "$p/data/$name.keys" "$mode" "$slots" "$dir/$pass-$name-$mode" "$dispatch"
        done
    done
done
"$p/report.sh" "$bin" "$dir"
