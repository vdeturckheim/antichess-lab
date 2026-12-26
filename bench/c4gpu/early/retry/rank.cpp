// Predict success on the negamax retry from an inconclusive material pass.
#include <algorithm>
#include <cmath>
#include <iostream>
#include <map>
#include <string>
#include <vector>
using namespace std;
struct Job {
    string arm,key;
    int cap,p,d,work,result;
    bool hit()const{return result!=0;}
    int bin()const{
        auto bucket=[](int n){return min(9,int(log2(max(1,n))/2));};
        return bucket(p)*10+bucket(d);
    }
};
struct Rate {
    int hits=0,n=0;
    double estimate()const{return (hits+1.)/(n+10.);}
};
int main(int argc,char**){
    map<int,vector<Job>> groups;
    map<int,Rate> model;
    Job j;
    while(cin>>j.arm>>j.cap>>j.key>>j.p>>j.d>>j.work>>j.result){
        if(j.p<=0||j.d<=0||abs(j.result)>1)return 1;
        if(j.arm=="b4"){
            auto &r=model[j.bin()];
            ++r.n;r.hits+=j.hit();
        }else if(j.arm=="h3")groups[j.cap].push_back(j);
        else return 1;
    }
    if(!cin.eof()||groups.size()!=(argc==1?2:24)||model.empty())return 1;
    cout<<(argc==1?"budget":"wave")<<",jobs,hits,selected,input,pn,ratio,extreme,work,learned\n";
    for(auto &[cap,v]:groups){
        int n=v.size(),hits=count_if(v.begin(),v.end(),[](auto &x){return x.hit();});
        for(int divisor:{10,4,2}){
            int k=n/divisor;
            cout<<cap<<','<<n<<','<<hits<<','<<k;
            auto assess=[&](auto score){
                auto a=v;
                stable_sort(a.begin(),a.end(),[&](auto &x,auto &y){return score(x)<score(y);});
                cout<<','<<count_if(a.begin(),a.begin()+k,[](auto &x){return x.hit();});
            };
            assess([](auto &){return 0;});
            assess([](auto &x){return x.p;});
            assess([](auto &x){return double(x.p)/x.d;});
            assess([](auto &x){return -abs(log(double(x.p)/x.d));});
            assess([](auto &x){return x.work;});
            assess([&](auto &x){return -model[x.bin()].estimate();});
            cout<<'\n';
        }
    }
}
