// Probe alternate representations against an immutable compact subtree cache.
// All matches are proposals. Require full opening replay before writing output.
#include "path.hpp"
static string mirror(string_view json){
    string s(json);
    size_t pos=0;
    while((pos=s.find("\"move\":\"",pos))!=string::npos){
        pos+=8;
        for(size_t i:{pos,pos+2})s.at(i)=char('a'+'h'-s.at(i));
    }
    return s;
}
struct Counts {size_t lookups=0,hits=0,verified=0,wins=0;};
int main(int argc,char** argv)try{
    if(argc!=3)throw runtime_error("alternates index.bin certificates.tsv <todo.tsv");
    Mapping cache(argv[1]),journal(argv[2]);
    if(cache.n!=slots*sizeof(Entry))throw runtime_error("wrong index size");
    ofstream offsets;
    if(auto file=getenv("SOURCE_OFFSETS")){
        offsets.open(file);
        offsets.exceptions(ios::failbit|ios::badbit);
    }
    Counts c[4]{};
    bool mirrors=getenv("MIRROR_TRIAL");
    bool alternateOnly=getenv("ALTERNATE_ONLY");
    size_t tasks=0,small=0,ep=0,invalid=0;
    int fewest=64;
    string key,fen;
    while(getline(cin,key,'\t')&&getline(cin,fen)){
        ++tasks;
        auto p=parse(fen);
        int men=count_if(p.squares,p.squares+64,[](auto pc){return pc!=0;});
        fewest=min(fewest,men);
        small+=men<=6;
        ep+=p.ep!=-1;
        auto probe=[&](const Position &q,int mode){
            ++c[mode].lookups;
            uint64_t h=fingerprint(q);
            auto b=bucket((Entry*)cache.data,h);
            for(int k=0;k<4;++k){
                auto e=b[k];
                if(!e.len||e.tag!=uint32_t(h>>32)||e.offset>=journal.n||e.len>journal.n-e.offset)continue;
                ++c[mode].hits;
                string_view json(journal.data+e.offset,e.len);
                Prefix dest;
                try{dest=replayPrefix(key);}
                catch(const runtime_error&){++invalid;return true;}
                if(dest.clock!=halfmove(fen)||dest.board.side!=p.side||dest.board.ep!=p.ep||
                   !equal(p.squares,p.squares+64,dest.board.squares))throw runtime_error("destination FEN mismatch");
                string transformed;
                if(mode>=2){transformed=mirror(json);json=transformed;}
                try{
                    Replay r{json}; r.path=dest.path;
                    bool win=r.check(dest.board,dest.clock);
                    if(!r.json.empty())continue;
                    ++c[mode].verified;
                    if(offsets.is_open())
                        offsets<<e.offset<<'\t'<<dest.clock<<'\t'<<mode<<'\n';
                    c[mode].wins+=win;
                    if(mode || !alternateOnly)cout<<mode<<'\t'<<key<<'\t'<<json<<'\n';
                    return true;
                }catch(const runtime_error&){continue;}
            }
            return false;
        };
        auto family=[&](Position q,int mode){
            if(probe(q,mode))return true;
            // A legal EP difference might change the game. Try candidates in
            // either direction, and validate at the actual destination above.
            auto ep=q.ep;
            if(ep!=-1){q.ep=-1;if(probe(q,mode+1))return true;}
            int rank=q.side?2:5;
            for(int i=8*rank;i<8*(rank+1);++i){
                if(ep==i||q.squares[i]||q.squares[i+(q.side?8:-8)]!=(Pawn|((1-q.side)<<3)))continue;
                q.ep=i;
                if(probe(q,mode+1))return true;
            }
            return false;
        };
        if(family(p,0)||!mirrors)continue;
        auto q=p;
        for(int i=0;i<64;++i)q.squares[i^7]=p.squares[i];
        if(p.ep!=-1)q.ep=p.ep^7;
        family(q,2);
    }
    cerr<<"tasks="<<tasks<<" ep="<<ep<<" invalid_prefix="<<invalid<<" fewest="<<fewest<<" <=6="<<small<<'\n';
    for(int m=0;m<4;++m)cerr<<m<<','<<c[m].lookups<<','<<c[m].hits<<','<<c[m].verified<<','<<c[m].wins<<'\n';
    return cin.eof()&&cout.flush()?0:2;
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
