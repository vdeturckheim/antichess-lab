// Propose verified proof aliases only for registered, unresolved exact FENs.
#include "path.hpp"
#define main expand_main
#include "bench/frontier/expand.cpp"
#undef main
static string position(const Prefix& p){
    return fen(p.board,p.clock,1+p.path.size()/2);
}
struct Candidate {string key,json;};
int main(int argc,char**argv)try{
    if(argc!=3)throw runtime_error("remap latest.tsv incoming-directory-or-dash");
    bool files=string_view(argv[2])!="-";
    unordered_map<string,vector<Candidate>> byFen;
    size_t invalid=0,loaded=0,same=0,changed=0,rejected=0;
    auto add=[&](const string& key,const string& json){
        try{
            auto p=replayPrefix(key);
            byFen[position(p)].push_back({key,json});
            ++loaded;
        }catch(const runtime_error&){++invalid;}
    };
    if(files){
        for(auto& entry:filesystem::directory_iterator(argv[2])){
            auto file=entry.path();
            if(file.extension()==".json" && file.stem().string().starts_with('x'))
                add(file.stem().string(),"");
        }
    }else{
        string key,json;
        while(getline(cin,key,'\t')&&getline(cin,json))add(key,json);
        if(!cin.eof())throw runtime_error("input error");
    }
    ifstream in(argv[1]);
    string line;
    size_t rows=0;
    while(getline(in,line)){
        ++rows;
        auto tab=line.find('\t');
        if(tab>216 || line.compare(tab,3,"\t0\t")!=0)continue;
        auto pos=line.substr(line.rfind('\t')+1);
        auto it=byFen.find(pos);
        if(it==byFen.end())continue;
        string key=line.substr(0,tab);
        for(auto &c:it->second){
            if(files&&c.key==key){++same;continue;}
            auto json=c.json;
            if(files){
                ifstream proof(filesystem::path(argv[2])/(c.key+".json"));
                if(!getline(proof,json)||proof.peek()!=EOF)continue;
            }
            try{
                auto p=replayPrefix(key);
                if(position(p)!=pos)throw runtime_error("bad destination");
                Replay r{json};r.path=p.path;
                r.check(p.board,p.clock);
                if(!r.json.empty())throw runtime_error("trailing bytes");
                cout<<key<<'\t'<<json<<'\n';
                if(c.key==key)++same;
                else ++changed;
                break;
            }catch(const runtime_error&){++rejected;}
        }
    }
    cerr<<"rows="<<rows<<" loaded="<<loaded<<" invalid="<<invalid<<" same="<<same
        <<" aliases="<<changed<<" rejected="<<rejected<<'\n';
    return rows&&in.eof()&&cout.flush()?0:2;
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
