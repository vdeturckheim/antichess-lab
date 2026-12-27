#include "index.hpp"
Entry *base;
char *journal;
size_t evicted;
void collect(const Position& p,string_view json,bool){
    uint64_t h=fingerprint(p);
    uint32_t tag=h>>32;
    auto b=bucket(base,h);
    auto slot=b;
    for(int i=0;i<4;i++){
        if(!b[i].len){slot=b+i;break;}
        if(b[i].tag==tag){
            if(b[i].len<=json.size())return;
            slot=b+i;break;
        }
        if(i==3){slot=b+((h>>29)&3);++evicted;}
    }
    if(json.size()<=UINT32_MAX)*slot={tag,uint32_t(json.size()),uint64_t(json.data()-journal)};
}
int main(int argc,char**argv){
    if(argc!=3)throw runtime_error("build all.tsv certificates.tsv");
    Mapping source(argv[2]),cache("index.bin",slots*sizeof(Entry));
    journal=source.data;base=(Entry*)cache.data;
    size_t start=0,rows=0,nodes=0;
    ifstream("cursor")>>start;
    if(start>source.n || (start&&journal[start-1]!='\n'))throw runtime_error("journal changed");
    unordered_map<string,string> fens;
    ifstream in(argv[1]);
    string k,f;
    while(getline(in,k,'\t')&&getline(in,f)){
        auto [it,added]=fens.emplace(k,f);
        if(!added&&it->second!=f)throw runtime_error("key conflict");
    }
    if(!in.eof())throw runtime_error("input");
    string_view tail(journal+start,source.n-start);
    while(!tail.empty()){
        auto end=tail.find('\n');
        if(end==tail.npos)break;
        auto row=tail.substr(0,end);
        auto tab=row.find('\t');
        if(tab==row.npos)throw runtime_error("journal row");
        auto& fen=fens.at(string(row.substr(0,tab)));
        Replay r{row.substr(tab+1)};
        r.visitSubtree=collect;
        r.check(parse(fen),halfmove(fen));
        if(!r.json.empty())throw runtime_error("source");
        nodes+=r.nodes;++rows;
        tail.remove_prefix(end+1);
    }
    ofstream out("cursor.tmp");
    out<<source.n-tail.size()<<endl;
    out.close();
    if(!out||rename("cursor.tmp","cursor"))throw runtime_error("checkpoint");
    cout<<rows<<','<<nodes<<','<<evicted<<','<<source.n-tail.size()<<endl;
}
