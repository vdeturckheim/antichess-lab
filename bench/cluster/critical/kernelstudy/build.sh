#!/usr/bin/env bash
# Compile the no-history Kd8 owner split directly into the ordinary ranker.
set -euo pipefail
base=$(cd "$(dirname "$0")"/../../../c4gpu/early/perflab && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
# Preserve the original numeric score, normalization and estimate table.
# Both groups need their own first-FEN and jitter streams, as if fed to two
# separate invocations. Empty groups delegate to the ordinary selector.
cat >"$tmp/setup" <<'CPP'
    if(argc!=7)return 2;
    string owner;
    if(!(ifstream("shared.owner")>>owner)||(owner!="a3"&&owner!="c1"))return 2;
    struct Lane {
        Positions seen;
        unordered_map<View,vector<Pick>> groups;
        View jitter;
        size_t limit;
        Lane(View src,View jitter,size_t n):seen(src),jitter(jitter),limit(n){}
    };
    Lane shared(src,randoms,(limit+4)/5),other(src,randoms,limit);
CPP
cat >"$tmp/classify" <<'CPP'
            Lane* lane=&other;
            if(key.size()>=57 && (key.substr(41,8)=="g7a1a3a1" || key.substr(41,8)=="g7c3a3c3")
               && (key.substr(53,2)=="a1" || key.substr(53,2)=="c3")
               && (key.substr(55,2)=="a3" || key.substr(55,2)=="c1")){
                if(key.substr(55,2)!=owner)continue;
                lane=&shared;
            }
            pending[posted++%ring]={line,key,fen,lane->seen.prefetch(fen),stats.prefetch(key),lane};
CPP
cat >"$tmp/end" <<'CPP'
    if(shared.groups.empty()||other.groups.empty())return 4;
    unordered_set<View> chosen;
    for(auto lane:{&shared,&other}){
        vector<pair<size_t,Pick>> result;
        for(auto& [stem,v]:lane->groups){
            sort_heap(v.begin(),v.end());
            for(size_t i=0;i<v.size();++i)result.emplace_back(i,move(v[i]));
        }
        auto n=min(lane->limit,result.size());
        partial_sort(result.begin(),result.begin()+n,result.end());
        for(size_t i=0;i<n&&chosen.size()<limit;++i){
            auto row=result[i].second.row;
            auto fen=row;
            field(fen,'\t');
            if(chosen.insert(fen).second)cout<<row<<'\n';
        }
    }
    return cout.flush()?0:2;
}catch(const exception& e){cerr<<"rank: "<<e.what()<<'\n';return 2;}
CPP
sed -e "/^    Positions seen(src);/r $tmp/setup" \
    -e '/^    Positions seen(src);/d' -e '/^    unordered_map<View,vector<Pick>> groups;/d' \
    -e '/^    View jitter=randoms;/d' -e '/^    View lastStem;/d' -e '/^    vector<Pick>\* current=/d' \
    -e 's/size_t fenHash,keyHash;/size_t fenHash,keyHash;Lane* lane;/' \
    -e "/pending\[posted++/r $tmp/classify" -e '/pending\[posted++/d' \
    -e 's/auto \[line,key,fen,fenHash,keyHash\]/auto [line,key,fen,fenHash,keyHash,lane]/' \
    -e 's/!seen.insert(fen/!lane->seen.insert(fen/' \
    -e 's/field(jitter,/field(lane->jitter,/' -e '/if(!current||lastStem/d' \
    -e 's/auto\& heap=\*current;/auto\& heap=lane->groups[stem]; auto limit=lane->limit;/' \
    -e '/^    vector<pair<size_t,Pick>> result;/,$d' "$base/rank-fast.cpp" >"$tmp/fused.cpp"
cat "$tmp/end" >>"$tmp/fused.cpp"
g++ -std=c++20 -O3 -mcpu=native -I"$base" "$tmp/fused.cpp" -o "$1"
