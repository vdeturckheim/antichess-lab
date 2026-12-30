#!/usr/bin/env bash
# Diagnostic only. Verify the two strategy archives separately first.
set -euo pipefail
[[ $# == 1 ]] || { echo 'usage: overlap.sh NEW_DIRECTORY' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
repo=$(realpath "$d/../../../../../../..")
p=$repo/bench/deterministic/week/recovery/strike/ten-g3/pilot
mkdir "$1"
cd "$1"
sed '/^int main(/,$d
/^struct Codec {/a\    Codec* previous=nullptr; size_t shared[33]={};
 /^    void visit/i\    StableTable<Key,int,Hash> policy; size_t both=0,differ=0;
 /require(idx>=0/a\                    policy.emplace(identify(b),idx);if(previous){auto p=previous->policy.find(identify(b));if(p){both++;if(p->second!=idx)differ++;}}
 /if(!fresh)/a\        if(previous && previous->seen.find(identify(b))) ++shared[__builtin_popcountll(b.side[0]|b.side[1])];
' "$p/ranks.cpp" >overlap.cpp
cat >>overlap.cpp <<'CPP'
int main(int argc,char **argv)try{
    ios::sync_with_stdio(false);
    cin.tie(nullptr);
    require(argc==3);
    Audit a{{},{}},b{{},{}};
    Codec x{},y{};
    y.previous=&x;
    x.visit(a.start(argv[1]).board);
    y.visit(b.start(argv[2]).board);
    require(cin.peek()==EOF && !cin.bad() && bool(cout.flush()));
    cerr<<"states "<<x.seen.size()<<' '<<y.seen.size()<<'\n';
    cerr<<"shared choices "<<y.both<<" different "<<y.differ<<"\n";
    for(int i=0;i<33;i++)if(y.shared[i])cerr<<i<<' '<<y.shared[i]<<'\n';
    return 0;
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
CPP
"${CXX:-g++}" -O3 -std=c++23 -I"$repo" -I"$p" overlap.cpp -o overlap
k1=$(awk 'NR==1{print substr($1,1,109)}' "$d/../../residual")e8d7c6d7a7a6d7c8n
k2=$(cat "$d/../base")a8c8b1a3e8d7c6d7a7a6d7c8n
# The leading 16.dxc8=N choice consumes one byte in b1a3.zst.
{ zstd -qdc "$d/../../king/wins/a7a6d7c8n.zst";zstd -qdc "$d/b1a3.zst"|tail -c +2; } |
    ./overlap "$k1" "$k2" >/dev/null 2>counts
cat counts
