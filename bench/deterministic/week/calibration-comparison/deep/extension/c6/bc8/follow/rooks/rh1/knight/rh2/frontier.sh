#!/usr/bin/env bash
# Traverse a saved proposal prefix. Emit the legal histories behind '?'
# and tell which opponent moves already appear in the attempted search.
set -euo pipefail
[[ $# == 3 ]] || { echo 'usage: frontier.sh WEEK_SOURCE PILOT_BIN NEW_DIR' >&2;exit 2; }
wk=$(realpath "$1")
src="$wk/recovery/strike/ten-g3/pilot"
repo=$(cd "$wk/../../.." && pwd)
bridge=$(realpath "$2")
mkdir "$3";cd "$3"
sed -e '/^void prescribe/,$d' \
 -e '/^void recover/i string route;unsigned long long holes=0,moves=0;' \
 -e '/if (text!="?")/i\        ++moves; if (text=="?") {++holes; cout<<route<<"\\t"<<wdl_filter::query(b)<<"\\n";}' \
 -e '/            recover(s,b.after(\*m)/c\            route+=text;recover(s,b.after(*m),in,prefix,depth+1);route.resize(route.size()-text.size());' \
 -e '/i<list.count;++i)recover/c\        for(int i=0;i<list.count;++i){auto m=list.moves[i];string text=uci(m);route+=text;bool active=(depth==0\&\&in.peek()!=EOF);if(active)cerr<<text<<" "; recover(s,b.after(m),in,prefix,depth+1);if(active)cerr<<moves<<" "<<holes<<" "<<s.marked.size()<<char(10);route.resize(route.size()-text.size());}' \
 "$src/finish.cpp" >frontier.cpp
cat >>frontier.cpp <<'EOF'
}
int main(int argc,char** argv) {
    require(argc==3 && load_tables()>0);
    route=argv[1];
    Audit a{{},{}};
    auto root=a.start(route);
    Search s;
    s.side=1;
    ifstream f(argv[2]);
    require(f.good() && f.peek()!=EOF);
    recover(s,root.board,f,true);
    require(f.peek()==EOF && !f.bad());
}
EOF
"${CXX:-g++}" -O3 -march=native -std=c++23 -I"$bridge" -I"$repo" -I"$src" \
    -I"$repo/bench/hard-search" -I"$wk/bridge" -I"$wk/recovery/forcing/guide" \
    -DPILOT_PACKED frontier.cpp "$bridge/cargo/release/libleaf_guide.a" -ldl -pthread -o frontier
