#!/usr/bin/env bash
# Keep exact indexed entries small by storing sparse seed choices separately.
# The two checkers never read the seeds, the hints or this dictionary.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: propose.sh POLICY_BIN NEW_DIRECTORY' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=${WEEK_DIR:-$(realpath "$d/../../../../..")}
nx=$week/recovery/strike/nxh3
repo=$(realpath "$week/../../..")
p=$(realpath "$1")
mkdir -- "$2"
cd "$2"
bash "$d/../queue/build.sh" "$p" queue
awk '
    /^\/\//{next}
    /men:48=0/ {sub(/men:48=0/, "men:62=0, seeded:1=0");++id}
    /prior:15/ {++unused;next}
    {if(sub(/1ull<<48/,"1ull<<56"))++mask
     if(sub(/v->prior=-1;/,""))++prior
     if(sub(/<=8\);/,"<=12);"))++pack
     print}
    END{if(id!=1||unused!=1||mask!=1||prior!=1||pack!=1)exit 1}
' queue/dense.inc >dense.inc
awk '
    NR==1 {print "#include \"roots.hpp\""}
    /^    Flat graph;/ {
        print
        print "    unordered_map<Id,int,Hash> choices;"
        ++mapdef;next
    }
    /h.prior=int\(i\);/ {
        sub(/h.prior=int\(i\);/,"h.seeded=1;choices[id(b)]=int(i);")
        ++seed
    }
    /^    void run\(Board p\)/ {
        print "    void run(const vector<Board>& roots){"
        ++run;next
    }
    /^        add\(p\);/ {print "        for(const auto& b:roots)add(b);";++add;next}
    /if\(h.prior>=0\)/ {
        print "            if(h.seeded){"
        print "                auto index=choices.at(id(b));"
        print "                require(index>=0 && index<int(opts.size()));"
        ++check;next
    }
    /cout.put\(char\(h.prior\)\)/ {
        print "                cout.put(char(index));add(b.after(opts[index]));continue;"
        ++move;next
    }
    /^    Audit a/ {++audit;next}
    /^    auto p=a.start/ {++start;next}
    /^    require\(popcount\(p.board/ {++removed;next}
    /^    s.seed\(argv/ {
        print "    vector<Board> roots;"
        print "    for(const auto& key:policyRoots(argv[1])){"
        print "        Audit a{{},{}}; auto p=a.start(key);"
        print "        require(popcount(p.board.side[0]|p.board.side[1])<=12);"
        print "        roots.push_back(p.board);"
        print "        s.seed(key,p.board,string(argv[2])+\"/\"+to_string(roots.size()));"
        print "    }"
        print "    s.run(roots);"
        ++init;next
    }
    {sub(/KEY SEEDS CAP/,"ROOTS SEED_DIRECTORY CAP");print}
    END {if(mapdef!=1||seed!=1||run!=1||add!=1||check!=1||move!=1||audit!=1||start!=1||removed!=1||init!=1)exit 1}
' queue/indexed.cpp >bundle.cpp
"${CXX:-g++}" -std=c++23 -O3 -DSMALL_ORBITS -I"$repo" -I"$repo/bench/hard-search" \
    -I"$nx" -I"$d" -I"$d/../queue" bundle.cpp "$p/target/release/libleaf_guide.a" -ldl -pthread -o propose
