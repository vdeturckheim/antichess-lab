// Produce loose files only for checked deltas on registered local paths.
#include "index.hpp"
struct Delta{string json,fen;int sign;bool join;};
vector<string> fields(const string &row){
    vector<string> result;
    istringstream in(row);
    string s;
    while(getline(in,s,'\t'))result.push_back(s);
    if(result.size()!=7)throw runtime_error("status");
    return result;
}
int main(int argc,char**argv){
    if(argc!=2)throw runtime_error("stage live-status.tsv");
    ifstream old("baseline/status.tsv"),now("rebuilt/status.tsv"),live(argv[1]),hits("direct");
    string line,k,j;
    unordered_map<string,string> json;
    while(getline(hits,k,'\t')&&getline(hits,j))json[k]=move(j);
    unordered_map<string,Delta> checked;
    string next;
    size_t joins=0,paths=0;
    while(getline(old,line)){
        auto a=fields(line);
        ++paths;
        do{
            if(!getline(now,next))throw runtime_error("missing registered path");
        }while(next.substr(0,next.find('\t'))<a[0]);
        auto b=fields(next);
        if(a[0]!=b[0]||a[6]!=b[6]||(a[1]!="0"&&a[1]!=b[1]))throw runtime_error("graph conflict");
        if(a[1]!="0"||b[1]=="0")continue;
        if(!a[0].starts_with("x")||a[0].size()>216||
           a[0].find_first_not_of("xabcdefgh12345678nbrqk")!=string::npos)throw runtime_error("key");
        bool join=b[5].starts_with("rebuilt/")&&b[5].ends_with(".json");
        string tree;
        if(join){
            ifstream in(b[5]);
            if(!getline(in,tree)||in.peek()!=EOF)throw runtime_error("join file");
            ++joins;
        }else{
            auto sep=b[5].find('#');
            if(sep==string::npos)throw runtime_error("journal reference");
            tree=json.at(b[5].substr(sep+1));
        }
        Replay r{tree};
        int sign=r.check(parse(b[6]),halfmove(b[6]))?1:-1;
        if(!r.json.empty()||to_string(sign)!=b[1])throw runtime_error("replay");
        checked.emplace(a[0],Delta{move(tree),a[6],sign,join});
    }
    if(!paths||!old.eof()||!hits.eof())throw runtime_error("inputs");
    size_t staged=0;
    ofstream manifest("manifest");
    while(getline(live,line)){
        auto it=checked.find(line.substr(0,line.find('\t')));
        if(it==checked.end())continue;
        auto row=fields(line);
        auto& d=it->second;
        if(row[6]!=d.fen||(row[1]!="0"&&row[1]!=to_string(d.sign)))throw runtime_error("live conflict");
        if(row[1]!="0")continue;
        ofstream out("stage/"+row[0]+".json");
        out<<d.json<<'\n';out.close();
        if(!out)throw runtime_error("stage");
        manifest<<row[0]<<'\t'<<d.sign<<'\t'<<d.join<<'\t'<<d.fen<<'\n';
        ++staged;
    }
    if(!live.eof()||!manifest.flush())throw runtime_error("live");
    cout<<paths<<','<<checked.size()<<','<<joins<<','<<staged<<endl;
}
