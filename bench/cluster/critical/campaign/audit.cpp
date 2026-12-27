// Audit a sequence of path<TAB>JSON records from the d6 campaign.
#include "proving-c4/kd8/candidates/prefix.hpp"
int main() try {
    string key, json;
    size_t count=0;
    while(getline(cin,key,'\t')){
        if(!key.starts_with("xc2c4b7b5c4b5d7d6") || !getline(cin,json))return 2;
        Prefix p{parse("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1")};
        for(size_t i=1;i<key.size();){
            string uci;
            auto l=legal(p.board);
            for(int j=0;j<l.count;++j){
                auto m=Replay::uci(l.items[j]);
                if(key.compare(i,m.size(),m)==0){
                    if(!uci.empty())throw runtime_error("ambiguous move");
                    uci=m;
                }
            }
            if(uci.empty())throw runtime_error("illegal move at "+key);
            p=p.next(uci);
            i+=uci.size();
        }
        Replay r{json};
        r.path=p.path;
        bool win=r.check(p.board,p.clock);
        if(!r.json.empty())return 3;
        cout<<key<<'\t'<<(win?1:-1)<<'\t'<<r.nodes<<'\n';
        ++count;
    }
    return count && cin.eof() ? 0 : 2;
} catch(const exception &e){cerr<<e.what()<<'\n';return 4;}
