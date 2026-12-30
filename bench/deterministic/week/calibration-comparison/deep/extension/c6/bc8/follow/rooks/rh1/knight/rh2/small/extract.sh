#!/usr/bin/env bash
# Read legal old choices in their original traversal, then use only this
# dictionary to construct a candidate at a descendant. No table probes.
set -euo pipefail
[[ $# == 3 ]] || { echo 'usage: extract.sh WEEK_SOURCE PILOT_BIN NEW_DIR' >&2;exit 2; }
wk=$(realpath "$1")
src="$wk/recovery/strike/ten-g3/pilot"
repo=$(cd "$wk/../../.." && pwd)
bridge=$(realpath "$2")
mkdir "$3";cd "$3"
sed '/^void prescribe/,$d' "$src/finish.cpp" >extract.cpp
cat >>extract.cpp <<'EOF'
}
int main(int argc,char** argv) try {
    if (argc!=5) throw runtime_error("usage: extract SITE_KEY PREFIX CHILD_KEY NEW_DIR");
    string site(argv[1]), child(argv[3]);
    require(child.starts_with(site));
    auto root=Audit{{},{}}.start(site);
    auto target=Audit{{},{}}.start(child);
    Search s;
    s.side=1;
    // No fallback search, probes or guesses when an expected move is absent.
    s.budget=0;
    s.collect=false;
    ifstream f(argv[2]);
    require(f.good() && f.peek()!=EOF);
    recover(s,root.board,f,true);
    require(f.peek()==EOF && !f.bad());
    s.marked.clear();
    filesystem::path out=argv[4];
    require(filesystem::create_directory(out));
    s.out.open(out/"partial");
    require(bool(s.out));
    s.write(target.board);
    s.out.close();
    require(bool(s.out) && !s.steps && !s.deferred);
    filesystem::rename(out/"partial",out/"1.dag");
    cout<<s.marked.size()<<'\t'<<s.choices<<'\n';
    return 0;
} catch(...) {
    cerr<<"Prefix unavailable, invalid or insufficient\n";
    return 1;
}
EOF
"${CXX:-g++}" -O3 -march=native -std=c++23 -I"$bridge" -I"$repo" -I"$src" \
    -I"$repo/bench/hard-search" -I"$wk/bridge" -I"$wk/recovery/forcing/guide" \
    -DPILOT_PACKED extract.cpp "$bridge/cargo/release/libleaf_guide.a" -ldl -pthread -o extract
