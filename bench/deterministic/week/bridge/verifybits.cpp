// Independent proof replay using Board::after and the bitboard generator.
// Propagate the largest clock and depth that reached a shared state.
// A second visit with worse conditions must recheck its descendants.
#define ANTICHESS_BITS_LIBRARY
#include "../shortcut/bits.cpp"
#include <filesystem>
#include <fstream>
#include <sstream>
#include <unordered_map>
namespace {
using Count=__uint128_t;
string decimal(Count n) {
    string s;
    do {s=char('0'+n%10)+s;n/=10;}while(n);
    return s;
}
string bytes(Board b,bool ignoreEp=false){
    if(ignoreEp)b.ep=-1;
    return string(reinterpret_cast<const char*>(&b),sizeof b);
}
struct Record {
    bool active=false;
    int clock=-1,depth=-1,height=0;
    Count size=0;
    vector<Move> used;
};
struct Independent {
    ifstream in;
    unordered_map<string,Record> memo;
    set<string> prefix;
    vector<Board> ep;
    size_t choices=0;
    Record& walk(const State& s,int depth) {
        require(depth<=512 && !prefix.contains(bytes(s.board,true)));
        auto [it,fresh]=memo.try_emplace(bytes(s.board));
        auto& node=it->second;
        require(!node.active);
        if(!fresh && node.clock>=s.quiet && node.depth>=depth)return node;
        node.active=true;
        if(fresh){
            if(s.board.ep>=0)ep.push_back(s.board);
            auto options=s.moves();
            bool other=s.board.side[s.board.turn^1]!=0;
            if(!other || options.empty())require(other==bool(s.board.turn));
            else if(s.board.turn){
                string text;
                require(bool(getline(in,text)));
                for(auto m:options)if(uci(m)==text)node.used.push_back(m);
                require(node.used.size()==1);
                ++choices;
            }else{
                sort(options.begin(),options.end(),[](Move x,Move y){return uci(x)<uci(y);});
                node.used=move(options);
            }
        }
        require(node.used.empty() || s.quiet<99);
        node.clock=max(s.quiet,node.clock);
        node.depth=max(depth,node.depth);
        Count total=1;
        for(auto m:node.used){
            auto& child=walk(s.after(m),depth+1);
            require(child.size<=~Count(0)-total);
            total+=child.size;node.height=max(node.height,child.height+1);
        }
        require(!node.size || total==node.size);
        node.size=total;node.active=false;
        return node;
    }
    void checkEp(){
        // EP can disappear on a reversible path. No such path may
        // return to the placement with the EP square cleared.
        for(auto b:ep){
            auto end=bytes(b,true);
            if(!memo.contains(end))continue;
            vector<Board> q{b};set<string> seen;
            while(!q.empty()){
                Board p=q.back();q.pop_back();
                auto k=bytes(p);
                require(k!=end);
                if(!seen.insert(k).second)continue;
                for(auto m:memo.at(k).used){
                    auto t=State{p,0}.after(m);
                    if(t.quiet)q.push_back(t.board);
                }
            }
        }
    }
};
}
int main(int argc,char** argv)try{
    require(argc==2);
    set<string> seen;
    string line;unsigned row=0;
    while(getline(cin,line)){
        istringstream fields(line);
        string key;unsigned present;
        require(bool(fields>>key>>present) && seen.insert(key).second && present<=1);
        auto path=filesystem::path(argv[1])/(to_string(++row)+".dag");
        Audit a{{},{}};
        auto s=a.start(key);
        if(!present){require(!filesystem::exists(path));continue;}
        Independent r;
        r.in.open(path);require(bool(r.in));
        for(auto p:a.path)r.prefix.insert(bytes(p,true));
        auto &root=r.walk(s,int(a.path.size()));
        r.checkEp();
        require(r.in.peek()==EOF && !r.in.bad());
        cout<<key<<'\t'<<(s.board.turn?1:-1)<<'\t'<<decimal(root.size)<<'\t'
            <<r.memo.size()<<'\t'<<r.choices<<'\t'<<root.height<<'\n';
    }
    require(cin.eof()&&row&&cout.flush());
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
