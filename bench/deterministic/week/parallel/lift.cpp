// Test if transferred siblings close proper ancestors. The control has
// exactly the same history trie, legal moves and snapshot lookups.
#define PARALLEL_CROSS_LIBRARY
#include "cross.cpp"
namespace {
struct Cut {
    vector<unique_ptr<Snapshot>> readers;
    vector<sqlite3_stmt*> queries;
    unordered_map<string,pair<int,int>> index;
    ~Cut(){for(auto* q:queries)sqlite3_finalize(q);}
    void read(const char* file){
        int id=readers.size();
        readers.emplace_back(make_unique<Snapshot>(file));
        auto& r=*readers.back();
        r.scan("SELECT board,n FROM strategy",[&](auto* st){
            if(sqlite3_column_bytes(st,0)!=34)throw runtime_error("invalid board");
            string key(static_cast<const char*>(sqlite3_column_blob(st,0)),34);
            auto n=sqlite3_column_int(st,1);
            if(n<=0)throw runtime_error("invalid size");
            auto [it,ok]=index.try_emplace(key,n,id);
            if(!ok&&it->second.first>n)it->second={n,id};
        });
        sqlite3_stmt* st=nullptr;
        if(sqlite3_prepare_v2(r.db,"SELECT source,sign,n,proof FROM strategy WHERE board=?",-1,&st,nullptr)!=SQLITE_OK)
            throw runtime_error("query");
        queries.push_back(st);
    }
    optional<Proof> lookup(const string& k,const Position& b){
        auto board=ledger::identity(b);
        auto it=index.find(board);
        if(it==index.end())return {};
        auto* q=queries[it->second.second];
        ledger::Library::Reset guard{q};
        if(sqlite3_bind_blob(q,1,board.data(),board.size(),SQLITE_TRANSIENT)!=SQLITE_OK ||
           sqlite3_step(q)!=SQLITE_ROW)throw runtime_error("db missing row");
        auto json=unpack(q);
        try{return verify(k,move(json));}
        catch(const runtime_error&){return {};} // A board hit is a suggestion.
    }
    Store baseline,augmented;
    set<string> parents,direct;
    void transfer(const vector<string>& prefixes,istream& data){
        string line;
        while(getline(data,line)){
            auto pos=line.find('\t');
            if(pos==line.npos)throw runtime_error("expected prefix and proof");
            string k=line.substr(0,pos);
            auto p=verify(k,line.substr(pos+1));
            retain(augmented,k,move(p));
            direct.insert(k);
            auto seed=find_if(prefixes.begin(),prefixes.end(),[&](auto& key){return k.starts_with(key);});
            if(seed==prefixes.end())throw runtime_error("missing seed");
            while(k.size()>seed->size()){
                k.resize(k.size()-(k.back()>='1'&&k.back()<='8'?4:5));
                parents.insert(k);
            }
        }
        if(!data.eof()||direct.empty())throw runtime_error("no transfers");
    }
    void both(const string& k,Proof p){
        retain(baseline,k,p);
        retain(augmented,k,move(p));
    }
    void run(){
        int newParents=0,oldParents=0;
        struct Gap {string key; unsigned moves,adds,missing; string last;};
        vector<Gap> gaps;
        for(auto it=parents.rbegin();it!=parents.rend();++it){
            const string& k=*it;
            Replay h{{},{}};
            auto p=follow(k,h);
            if(auto saved=lookup(k,p.board)){
                both(k,move(*saved));
                continue;
            }
            auto moves=legal(p.board);
            unsigned adds=0,missing=0;
            string last;
            for(int i=0;i<moves.count;++i){
                auto m=moves.items[i];
                string child=k+Replay::uci(m);
                if(!baseline.contains(child)&&!parents.contains(child)){
                    auto b=play(p.board,m);
                    if(auto hit=lookup(child,b))both(child,move(*hit));
                    else if(!legal(b).count){
                        try{
                            if(auto t=compose(child,{}))both(child,move(*t));
                        }catch(const runtime_error&){}
                    }
                }
                if(!augmented.contains(child)){++missing;last=child;}
                else if(!baseline.contains(child))++adds;
            }
            if(auto b=compose(k,baseline)){
                ++oldParents;
                both(k,move(*b));
            }else if(!direct.contains(k)){
                if(auto outcome=compose(k,augmented)){
                    ++newParents;
                    cout<<k<<'\t'<<outcome->json<<'\n';
                    retain(augmented,k,move(*outcome));
                }else if(adds)gaps.push_back({k,unsigned(moves.count),adds,missing,last});
            }
        }
        // Ancestors are resolved last. Suppress a repair only when a
        // strict ancestor in this very trie already has a checked strategy.
        const bool openOnly=getenv("OPEN_ONLY")!=nullptr;
        unsigned filtered=0;
        for(auto& g:gaps){
            bool covered=false;
            if(openOnly){
                auto k=g.key;
                while(k.size()>1){
                    k.resize(k.size()-(k.back()>='1'&&k.back()<='8'?4:5));
                    if(!parents.contains(k))break;
                    if(augmented.contains(k)){covered=true;break;}
                }
            }
            if(covered){++filtered;continue;}
            cerr<<g.key<<'\t'<<g.moves<<'\t'<<g.adds<<'\t'<<g.missing<<'\t'<<g.last<<'\n';
        }
        if(openOnly)cerr<<"filtered "<<filtered<<'\n';
        cerr<<"parents "<<parents.size()<<" composed_control "<<oldParents<<" additional "<<newParents<<'\n';
    }
};
}
int main(int argc,char** argv)try{
    if(argc<3)throw runtime_error("usage: lift PREFIXES DB... < transfers.tsv");
    Search prefixes(argv[1]);
    Cut cut;
    for(int i=2;i<argc;++i)cut.read(argv[i]);
    cut.transfer(prefixes.roots,cin);
    cut.run();
    if(!cout.flush()||!cerr.flush())throw runtime_error("output");
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
