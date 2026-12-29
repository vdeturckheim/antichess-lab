#pragma once
#define COMPACT_REPLAY_INDEX
#include "bench/cluster/cache/index.hpp"
#define Replay PrefixReplay
#include "proving-c4/kd8/candidates/prefix.hpp"
#undef Replay

static Prefix replayPrefix(const string& key){
    bool d6=key.starts_with("xc2c4b7b5c4b5d7d6");
    if(!d6&&!key.starts_with("xe8d8"))throw runtime_error("unsupported path");
    Prefix p=d6 ? Prefix{parse("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1")}:afterKd8();
    for(size_t i=d6?1:5;i<key.size();){
        auto moves=legal(p.board);
        string uci;
        for(int m=0;m<moves.count;m++){
            auto s=Replay::uci(moves.items[m]);
            if(key.compare(i,s.size(),s)==0){
                if(!uci.empty())throw runtime_error("ambiguous path");
                uci=s;
            }
        }
        if(p.clock>=99)throw runtime_error("prefix draw risk");
        if(uci.empty())throw runtime_error("illegal path");
        p=p.next(uci);
        i+=uci.size();
    }
    for(size_t i=0;i<p.path.size();++i){
        const auto& a=p.path[i];
        for(size_t j=0;j<i;++j){
            const auto& b=p.path[j];
            if(a.side==b.side && equal(a.squares,a.squares+64,b.squares))
                throw runtime_error("repeated ancestor");
        }
    }
    return p;
}
