#include "index.hpp"
struct Ref {size_t start,len;};
unordered_map<string,Ref> offsets;
void indexRows(const char* file){
    offsets.clear();
    Mapping m(file);
    string_view tail(m.data,m.n);
    while(!tail.empty()){
        size_t end=tail.find('\n'),tab=tail.find('\t');
        if(end==tail.npos||tab>=end)throw runtime_error("journal");
        offsets[string(tail.substr(0,tab))]={m.n-tail.size()+tab+1,end-tab-1};
        tail.remove_prefix(end+1);
    }
}
void emit(string opening,string key,string fen,int sign,string file,Ref r){
    auto space=fen.rfind(' ');
    if(space==fen.npos||bool(sign)!=bool(r.len))throw runtime_error("position");
    cout<<opening<<'\t'<<key<<'\t'<<fen.substr(0,space)<<'\t'<<fen.substr(space+1)<<'\t'
        <<sign<<'\t'<<file<<'\t'<<r.start<<'\t'<<r.len<<'\n';
}
int main(){
    ios::sync_with_stdio(false);
    indexRows("private/certificates.tsv");
    ifstream status("rebuilt/status.tsv");
    string row,key,fen;
    while(getline(status,row)){
        istringstream in(row);
        string s[7];
        for(auto& v:s)if(!getline(in,v,'\t'))throw runtime_error("row");
        Ref r{};
        string file=s[5];
        if(file.starts_with("private/certificates.tsv#")){
            auto i=file.find('#');
            r=offsets.at(file.substr(i+1));file.resize(i);
        }else if(!file.empty()){
            if(!file.starts_with("rebuilt/")||!file.ends_with(".json"))throw runtime_error("join");
            r.len=filesystem::file_size(file)-1;
        }
        emit("c4",s[0],s[6],stoi(s[1]),file,r);
    }
    indexRows("e3/journal");
    Mapping e("e3/journal");
    ifstream roots("e3/roots");
    while(getline(roots,key,'\t')&&getline(roots,fen)){
        auto r=offsets.at(key);
        Replay test{string_view(e.data+r.start,r.len)};
        int sign=test.check(parse(fen),halfmove(fen))?1:-1;
        if(!test.json.empty())throw runtime_error("e3 proof");
        emit("e3",key,fen,sign,"e3/journal",r);
    }
    if(!roots.eof()||!status.eof()||!cout.flush())return 1;
}
