// Recheck every proposed tree. Retain one shortest valid JSON per exact input.
#include "../cache/index.hpp"
extern "C" size_t load_tables();
extern "C" int probe(const uint8_t*,int,int);
struct Record {string fen,proof;int sign=0;};
int main(int argc,char**argv){
    if(argc<2||!load_tables())throw runtime_error("need journals and table directory");
    ifstream input("tasks");
    unordered_map<string,Record> targets;
    string key,fen,tree;
    while(getline(input,key,'\t')&&getline(input,fen))
        if(!targets.emplace(key,Record{fen}).second)throw runtime_error("duplicate key");
    if(!input.eof()||targets.empty())throw runtime_error("inputs");
    for(int j=1;j<argc;j++){
        ifstream journal(argv[j]);
        size_t added=0,replayed=0;
        while(getline(journal,key,'\t')&&getline(journal,tree)){
            auto& rec=targets.at(key);
            Replay r{tree};
            int sign=r.check(parse(rec.fen),halfmove(rec.fen))?1:-1;
            if(!r.json.empty()||(rec.sign&&rec.sign!=sign))throw runtime_error("inconsistent tree");
            added+=!rec.sign;++replayed;
            if(!rec.sign||tree.size()<rec.proof.size())rec.proof=tree;
            rec.sign=sign;
        }
        if(!journal.eof())throw runtime_error("journal read");
        cerr<<argv[j]<<','<<replayed<<','<<added<<endl;
    }
    array<array<size_t,6>,7> counts{};
    ofstream out("private/certificates.tsv"),rows("rows.tsv");
    if(!out||!rows)throw runtime_error("outputs");
    size_t offset=0;
    input.clear();input.seekg(0);
    while(getline(input,key,'\t')&&getline(input,fen)){
        auto& rec=targets.at(key);
        auto p=parse(fen);
        int n=count_if(p.squares,p.squares+64,[](auto x){return x!=0;});
        auto& c=counts.at(n);
        ++c[rec.sign+1];
        if(n==4&&!halfmove(fen)){
            int label=probe(p.squares,p.side,p.ep);
            if(!label)++c[5];
            else if(rec.sign){
                if(label!=rec.sign)throw runtime_error("check WDL "+fen);
                ++c[3];
            }else ++c[4];
        }
        rows<<"c4-deviation\t"<<key<<'\t'<<fen.substr(0,fen.rfind(' '))<<"\t1\t"<<rec.sign<<'\t';
        if(rec.sign){
            out<<key<<'\t'<<rec.proof<<'\n';
            offset+=key.size()+1;
            rows<<"private/certificates.tsv\t"<<offset<<'\t'<<rec.proof.size()<<'\n';
            offset+=rec.proof.size()+1;
        }else rows<<"\t0\t0\n";
    }
    out.close();rows.close();
    if(!input.eof()||!out||!rows)throw runtime_error("output failure");
    for(int i=4;i<=6;i++){
        cout<<i;
        for(auto n:counts[i])cout<<','<<n;
        cout<<endl;
    }
}
