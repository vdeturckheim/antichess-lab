#include "proving-c4/kd8/candidates/prefix.hpp"
int main(int argc, char** argv) try {
    if(argc>2)return 2;
    size_t expected=argc==2?stoul(argv[1]):7;
    string key,json;
    set<string> seen;
    while(getline(cin,key,'\t')){
        if(!key.starts_with("xe8d8")||!seen.insert(key).second||!getline(cin,json))return 2;
        auto p=afterKd8();
        for(size_t i=5;i<key.size();){
            auto moves=legal(p.board);
            string move;
            for(int j=0;j<moves.count;j++){
                auto candidate=Replay::uci(moves.items[j]);
                if(key.compare(i,candidate.size(),candidate)==0){
                    if(!move.empty())throw runtime_error("ambiguous path");
                    move=candidate;
                }
            }
            if(move.empty())throw runtime_error("illegal path");
            p=p.next(move);
            i+=move.size();
        }
        Replay r{json};
        r.path=p.path;
        bool win=r.check(p.board,p.clock);
        if(!r.json.empty())return 3;
        cout<<key<<','<<(win?"win":"loss")<<','<<r.nodes<<'\n';
    }
    return !expected || seen.size()!=expected;
} catch(const exception &e){cerr<<e.what()<<'\n';return 4;}
