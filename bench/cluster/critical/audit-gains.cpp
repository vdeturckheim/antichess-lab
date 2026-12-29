#include "proving-c4/kd8/candidates/prefix.hpp"
int main(int argc, char** argv) try {
    bool inspect=argc==3 && string_view(argv[2])=="--inspect";
    if(argc>2&&!inspect)return 2;
    size_t expected=argc>=2?stoul(argv[1]):7;
    string key,json;
    set<string> seen;
    while(getline(cin,key,'\t')){
        if(!key.starts_with("xe8d8")||!seen.insert(key).second||!getline(cin,json))return 2;
        auto p=afterKd8();
        bool unsafe=false;
        for(size_t i=5;i<key.size();){
            // Replay checks the subtree, including its root. Apply the
            // same conservative rule at each nonterminal prefix too.
            if(p.clock>=99 || p.path.size()>512)unsafe=true;
            for(const auto& earlier:p.path)
                if(earlier.side==p.board.side &&
                   equal(earlier.squares,earlier.squares+64,p.board.squares))
                    unsafe=true;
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
        if(unsafe&&!inspect)throw runtime_error("prefix draw risk");
        Replay r{json};
        r.path=p.path;
        bool win=r.check(p.board,p.clock);
        if(!r.json.empty())return 3;
        cout<<key<<','<<(win?"win":"loss")<<','<<r.nodes;
        if(inspect)cout<<','<<(unsafe?"excluded":"checked");
        cout<<'\n';
    }
    return !expected || seen.size()!=expected;
} catch(const exception &e){cerr<<e.what()<<'\n';return 4;}
