// Read-only sampler. Run in build/<worker>/focus on the Linux worker.
#include "proving-c4/kd8/candidates/prefix.hpp"
#include <array>
#include <ctime>
#include <algorithm>
#include <filesystem>
using namespace std;
string position(const Position& p){
    string s;
    for(int i=0;i<64;i++)s+=".PNBRQK..pnbrqk"[p.squares[i^56]];
    return s;
}
void clip(string dir){
    ifstream file(dir+"/estimates",ios::ate);
    auto size=file.tellg();
    if(size<0){cout<<"[]";return;}
    file.seekg(max<streamoff>(0,streamoff(size)-18000));
    string line,key,choice;
    long long pn,dn,n,result,most=-1;
    while(getline(file,line)){
        istringstream in(line);
        if(in>>key>>pn>>dn>>n>>result && key.starts_with("x") && n>=most && key.size()<=216){
            choice=key;most=n;
        }
    }
    vector<string> frames;
    try {
        Prefix p{parse("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1")};
        size_t i=1,ply=0;
        if(dir=="lane"){p=afterKd8();i=5;ply=22;}
        frames.push_back("[\""+position(p.board)+"\",\"\","+to_string(ply)+"]");
        while(i<choice.size()){
            auto moves=legal(p.board);
            string m;
            for(int j=0;j<moves.count;j++){
                auto u=Replay::uci(moves.items[j]);
                if(choice.compare(i,u.size(),u)==0){m=u;break;}
            }
            if(m.empty()) throw runtime_error("path");
            p=p.next(m); i+=m.size();
            frames.push_back("[\""+position(p.board)+"\",\""+m+"\","+to_string(++ply)+"]");
        }
    } catch(...){frames.clear();}
    cout<<"[";
    for(size_t i=0;i<frames.size();i++)cout<<(i?",":"")<<frames[i];
    cout<<"]";
}
void lane(string dir,long long end){
    ifstream file(dir+"/log");
    if(!file)throw runtime_error("missing log");
    string row,job,mode,word;
    map<string,array<int,3>> seeds;
    long long stamp=0,last=0,verified=0,joins=0,active=0,paths=0,total=0;
    array<long long,65> bins{};
    int wave=0;
    while(getline(file,row)){
        if(row.starts_with("verified ")){
            istringstream s(row);long long v,j,a,p;
            if(s>>word>>v>>word>>j>>word>>p>>word>>word>>word>>a){verified=v;joins=j;paths=p;active=a;}
        }else if(dir=="d6-48" && row.starts_with("xc2c4") ){
            istringstream s(row);array<int,3> x;
            if(s>>word>>x[0]>>x[1]>>x[2] && word.size()==21 && word.find_first_not_of("xabcdefgh12345678")==string::npos)
                seeds[word.substr(17)]=x;
        }else if(row.find(" waves/")!=string::npos){
            istringstream s(row); long long t;
            if(s>>t>>job>>mode && sscanf(job.c_str(),"waves/%d/",&wave)==1) stamp=t;
        }else if(stamp && !row.empty() && isdigit(row[0]) && row.find(',')!=string::npos){
            replace(row.begin(),row.end(),',',' ');
            istringstream s(row);long long n;string skip;
            if(!(s>>skip>>skip>>skip>>skip>>skip>>skip>>n))continue;
            last=stamp;total+=n;
            auto b=(stamp-(end-65*60));
            if(b>=0 && b<65*60)bins[b/60]+=n;
            stamp=0;
        }
    }
    if(mode.find_first_not_of("abcdefghijklmnopqrstuvwxyz0123456789")!=string::npos)mode="";
    cout<<"{\"last\":"<<last<<",\"wave\":"<<wave<<",\"mode\":\""<<mode<<"\",\"verified\":"<<verified
        <<",\"joined\":"<<joins<<",\"active\":"<<active<<",\"paths\":"<<paths<<",\"total\":"<<total<<",\"rates\":[";
    for(int i=5;i<65;i++){
        long long sum=0;for(int j=i-4;j<=i;j++)sum+=bins[j];
        cout<<(i==5?"":",")<<sum/300000000.0;
    }
    cout<<"],\"seeds\":{";
    bool first=true;
    for(auto&[k,x]:seeds){if(!first)cout<<",";first=false;cout<<"\""<<k<<"\":["<<x[0]<<","<<x[1]<<","<<x[2]<<"]";}
    cout<<"},\"frames\":";clip(dir);cout<<"}";
}
int main(int argc,char**argv){
    if(argc!=2)return 1;
    auto end=stoll(argv[1]);
    cout<<"{\"focus\":";lane("lane",end);cout<<",\"d6\":";lane("d6-48",end);cout<<"}\n";
}
