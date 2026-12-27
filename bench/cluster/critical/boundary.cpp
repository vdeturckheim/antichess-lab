// Evaluate only a bounded boundary. Missing replies prevent a loss certificate.
#include "../cache/index.hpp"
struct Book {
    Mapping index,data;
    Book(string dir):index((dir+"/index.bin").c_str()),data((dir+"/certificates.tsv").c_str()){
        if(index.n!=slots*sizeof(Entry))throw runtime_error("index size");
    }
    string_view get(uint64_t h){
        auto entries=bucket((Entry*)index.data,h);
        for(int i=0;i<4;i++){
            auto e=entries[i];
            if(e.tag==uint32_t(h>>32)&&e.len&&e.offset<data.n&&e.len<=data.n-e.offset)
                return {data.data+e.offset,e.len};
        }
        return {};
    }
};
struct Result{int sign=0;string json;};
struct Solver{
    Book &first,&second;
    size_t probes=0,credits=0;
    Result solve(Position p,int clock,int depth,int desired=0){
        if(!credits)return {};
        --credits;
        ++probes;
        auto h=fingerprint(p);
        for(auto book:{&first,&second}){
            auto s=book->get(h);
            if(s.empty()||s.size()>8000000)continue;
            int sign=s.starts_with("{\"outcome\":\"win\"")?1:-1;
            if(desired&&desired!=sign)return {};
            return {sign,string(s)};
        }
        auto moves=legal(p);
        bool enemy=false;
        for(auto pc:p.squares)if(pc&&color(pc)!=p.side)enemy=true;
        if(!enemy||!moves.count)return enemy?Result{1,R"({"outcome":"win","children":[]})"}:
                                             Result{-1,R"({"outcome":"loss","children":[]})"};
        if(clock>=99||depth<=-6||(depth<=0&&moves.count>1))return {};
        string loss="{\"outcome\":\"loss\",\"children\":[";
        bool complete=desired!=1;
        for(int i=0;i<moves.count;i++){
            auto m=moves.items[i];
            int next=p.squares[m.to]||kind(p.squares[m.from])==Pawn?0:clock+1;
            auto child=solve(play(p,m),next,depth-1,desired==-1?1:complete?0:-1);
            if(child.sign<0)
                return {1,"{\"outcome\":\"win\",\"children\":[{\"move\":\""+Replay::uci(m)+
                    "\",\"proof\":"+child.json+"}]}"};
            if(!child.sign||child.json.size()+loss.size()>8000000)complete=false;
            if(!complete&&desired==-1)return {};
            if(complete){
                if(i)loss+=',';
                loss+="{\"move\":\""+Replay::uci(m)+"\",\"proof\":"+child.json+"}";
            }
        }
        if(complete)return {-1,loss+"]}"};
        return {};
    }
};
int main(int argc,char**argv){
    if(argc!=4)return 2;
    Book a(argv[1]),b(argv[2]);
    int depth=stoi(argv[3]);
    string key,fen;
    size_t n=0,hits=0,rejected=0;
    Solver solver{a,b};
    while(getline(cin,key,'\t')&&getline(cin,fen)){
        if(!key.starts_with("x")||key.size()>216||key.find_first_not_of("xabcdefgh12345678nbrqk")!=string::npos)return 3;
        auto root=parse(fen);
        int clock=halfmove(fen);
        ++n;
        solver.credits=5000;
        auto result=solver.solve(root,clock,depth);
        if(!result.sign)continue;
        // A tag match can only propose a complete proof. Replay from scratch.
        Replay r{result.json};
        try{
            if((r.check(root,clock)?1:-1)!=result.sign||!r.json.empty()){++rejected;continue;}
        }catch(const runtime_error&){++rejected;continue;}
        cout<<key<<'\t'<<result.json<<'\n';
        ++hits;
    }
    cerr<<n<<','<<solver.probes<<','<<hits<<','<<rejected<<'\n';
    return !cout.flush();
}
