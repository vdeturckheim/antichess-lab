// Locate unregistered children of active parents with few open obligations.
// This is a selector only. The final graph rebuild must replay any answers.
#include <charconv>
#include <fstream>
#include <iostream>
#include <stdexcept>
#include <string>
#include <string_view>
#include <unordered_map>
#include <vector>
using namespace std;
static string_view field(string_view& row){
    auto n=row.find('\t');
    if(n==row.npos)throw runtime_error("short row");
    auto text=row.substr(0,n);
    row.remove_prefix(n+1);
    return text;
}
static int number(string_view text){
    int result=0;
    auto r=from_chars(text.begin(),text.end(),result);
    if(r.ec!=errc{}||r.ptr!=text.end())throw runtime_error("bad number");
    return result;
}
int main(int argc,char** argv)try{
    if(argc!=3)throw runtime_error("bridges graph-directory max-open");
    const string graph=argv[1];
    const int limit=number(argv[2]);
    if(limit<1||limit>32)throw runtime_error("max-open must be in 1..32");
    ifstream status(graph+"/status.tsv"),todo(graph+"/todo.tsv"),children(graph+"/children.tsv");
    if(!status||!todo||!children)throw runtime_error("missing graph");
    unordered_map<string,int> byFen;
    vector<size_t> parents(limit+1),missing(limit+1);
    vector<ofstream> output(limit+1);
    for(int n=1;n<=limit;++n){
        output[n].exceptions(ios::failbit|ios::badbit);
        output[n].open("open-"+to_string(n)+".tsv");
    }
    string line;
    while(getline(status,line)){
        string_view row=line;
        field(row);
        if(field(row)!="0")continue;
        int open=number(field(row));
        if(open<1||open>limit)continue;
        field(row);field(row);field(row);
        byFen.emplace(row,open);
    }
    unordered_map<string,int> byPath;
    while(getline(todo,line)){
        string_view row=line;
        auto path=field(row);
        auto it=byFen.find(string(row));
        if(it==byFen.end())continue;
        if(!byPath.emplace(path,it->second).second)throw runtime_error("duplicate active path");
        ++parents[it->second];
    }
    byFen.clear();
    while(getline(children,line)){
        string_view row=line;
        auto key=field(row);
        if(key.size()<5)throw runtime_error("short child path");
        size_t width=key.back()>='1'&&key.back()<='8'?4:5;
        auto it=byPath.find(string(key.substr(0,key.size()-width)));
        if(it==byPath.end())continue;
        output[it->second]<<line<<'\n';
        ++missing[it->second];
    }
    if(!status.eof()||!todo.eof()||!children.eof())throw runtime_error("input failure");
    cout<<"open,active_parents,unregistered_children\n";
    for(int n=1;n<=limit;++n){
        output[n].close();
        cout<<n<<','<<parents[n]<<','<<missing[n]<<'\n';
    }
    return cout.flush()?0:2;
}catch(const exception& e){
    cerr<<e.what()<<'\n';
    return 2;
}
