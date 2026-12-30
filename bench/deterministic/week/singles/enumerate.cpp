// Generate routes on which a single deep win could discharge a whole
// ancestor. The index only proposes cuts. Rebuild every sibling before
// accepting a win, including all choices of promotion and en passant.
#define ANTICHESS_LINK_LIBRARY
#include "../routes/link.cpp"
#include <deque>
#include <unordered_set>
struct Endpoint {
    string path;
    unsigned moves=0, covered=0;
    size_t weight=0;
};
bool position(const string& k,Position& b){
    Replay r{{},{}};
    try {b=follow(k,r).board;return true;}
    catch(const runtime_error& e){
        string msg=e.what();
        if(msg!="prefix repetition" && msg!="prefix draw risk" && msg!="prefix too deep")throw;
        return false;
    }
}
struct Planner : Search {
    void run(const string& root,unsigned depth,unsigned cap,unsigned look){
        unordered_set<Key,Hash> seen;
        deque<Endpoint> q;
        q.push_back({root});
        unsigned n=0,repeat=0,closed=0,deferred=0;
        hits=visits=0;
        auto start=chrono::steady_clock::now();
        while(!q.empty() && n<cap){
            auto cur=move(q.front());q.pop_front();
            Position b;
            if(!position(cur.path,b)){
                if(!cur.moves)throw runtime_error("invalid root");
                ++deferred;continue;
            }
            if(!seen.insert(pack(b)).second){++repeat;continue;}
            ++n;
            auto actions=legal(b);
            unsigned pieces=0;
            for(auto x:b.squares)pieces+=bool(x);
            // Retain all nodes, including the one above a risky continuation.
            auto direct=table.find(pack(b));
            int hint=direct==table.end()?0:direct->second.sign;
            cout<<root<<'\t'<<cur.path<<'\t'<<cur.moves<<'\t'<<pieces<<'\t'
                <<actions.count<<'\t'<<cur.covered<<'\t'<<cur.weight<<'\t'<<hint<<'\n';
            if(hint || cur.moves>=depth)continue;
            for(int i=0;i<actions.count;++i){
                auto child=play(b,actions.items[i]);
                auto existing=table.find(pack(child));
                if(existing!=table.end() && existing->second.sign>0)continue;
                auto replies=legal(child);
                if(!replies.count)continue;
                unsigned missing=0;
                size_t added=0;
                Move next{};
                for(int j=0;j<replies.count;++j){
                    auto dst=play(child,replies.items[j]);
                    auto p=scan(dst,look,1);
                    if(p.sign>0){added+=p.nodes;continue;}
                    if(p.sign<0 || missing){missing=2;break;}
                    next=replies.items[j];
                    missing=1;
                }
                if(missing==0){
                    ++closed;
                    // The separate exact solver checks complete routes.
                    continue;
                }
                if(missing==1)
                    q.push_back({cur.path+Replay::uci(actions.items[i])+Replay::uci(next),
                        cur.moves+1,cur.covered+replies.count-1,cur.weight+added});
            }
        }
        auto us=chrono::duration_cast<chrono::microseconds>(chrono::steady_clock::now()-start).count();
        cerr<<root<<'\t'<<n<<'\t'<<q.size()<<'\t'<<repeat<<'\t'<<deferred<<'\t'<<closed
            <<'\t'<<visits<<'\t'<<hits<<'\t'<<us<<'\n';
    }
};
int main(int argc,char**argv)try{
    if(argc<5||argc>8)throw runtime_error("usage: enumerate PAIRS LIMIT LOOKAHEAD DB...");
    unsigned depth=stoul(argv[1]),cap=stoul(argv[2]),look=stoul(argv[3]);
    if(!cap||depth>18||cap>100000||look>4)throw runtime_error("budget");
    Planner p;
    p.table.reserve(1800000);
    for(int i=4;i<argc;i++)p.readers[i-4].load(argv[i],i-4,p.table);
    string root;set<string> keys;
    while(cin>>root){
        if(!keys.insert(root).second)throw runtime_error("duplicate root");
        p.run(root,depth,cap,look);
    }
    if(!cin.eof()||keys.empty()||!cout.flush()||!cerr.flush())throw runtime_error("stream failure");
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
