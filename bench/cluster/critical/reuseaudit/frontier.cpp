#include "path.hpp"
int main(){
    string key,fen;
    struct Stat{int n=0,repeat=0,forced=0,cap=0,sum=0;};
    map<int,Stat> stats;
    while(getline(cin,key,'\t')&&getline(cin,fen)){
        auto p=parse(fen);
        int men=count_if(p.squares,p.squares+64,[](auto v){return v!=0;});
        auto &s=stats[men];
        ++s.n;
        auto moves=legal(p);
        s.forced+=moves.count==1;
        s.cap+=key.size()>212;
        s.sum+=moves.count;
        try{
            auto root=replayPrefix(key);
            for(auto &b:root.path)if(b.side==p.side&&equal(p.squares,p.squares+64,b.squares))
                throw runtime_error("cycle");
            cout<<key<<'\t'<<fen<<'\n';
        }catch(const runtime_error&){++s.repeat;}
    }
    for(auto [n,s]:stats)
        cerr<<n<<','<<s.n<<','<<s.repeat<<','<<s.forced<<','<<s.cap<<','<<s.sum<<'\n';
}
