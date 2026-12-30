#!/usr/bin/env bash
# Compile an opt-in variant alongside an existing build of the pilot.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: build.sh PILOT_BIN NEW_DIRECTORY' >&2; exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=${WEEK_SOURCE:-$(realpath "$d/../../../../../../..")}
p=$week/recovery/strike/ten-g3/pilot
repo=$(realpath "$week/../../..")
pilot=$(realpath "$1")
mkdir "$2"
out=$(realpath "$2")
awk '
    /^struct Search \{/ {print; print "#include \"checkpoint.inc\""; ++fields; next}
    /if \(auto edge=prescribed.find/ {
        print "            if(replay(b,key,depth,list))return;"
        ++calls
    }
    { print }
    END {if(fields!=1 || calls!=1) exit 1}
' "$pilot/guide.inc" >"$out/guide.inc"
awk '
    /require\(filesystem::create_directory\(dir\)\);/ {
        print; print "    s.checkpoint(dir,key);"; ++setup; next
    }
    /filesystem::remove\(dir \/ "partial"\);/ {
        print "        require(bool(s.out));"
        print "        filesystem::rename(dir / \"partial\",dir / \"checkpoint\");"
        ++saves; next
    }
    /filesystem::rename\(dir \/ "partial", dir \/ "1.dag"\)/ {
        print "    require(!s.restoring || s.donor.peek()==EOF);"
        ++checks
    }
    {print}
    END {if(setup!=1 || saves!=1 || checks!=1)exit 1}
' "$p/finish.cpp" >"$out/finish.cpp"
"${CXX:-g++}" -O3 -march=native -std=c++23 \
    -I"$d" -I"$pilot" -I"$repo" -I"$p" -I"$repo/bench/hard-search" \
    -I"$week/bridge" -I"$week/recovery/forcing/guide" \
    "$out/finish.cpp" "$pilot/cargo/release/libleaf_guide.a" -ldl -pthread -o "$out/finish"
