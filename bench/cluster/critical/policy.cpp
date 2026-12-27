// Narrow research probe for the pinned, uncompressed Maia-1900 network.
// Single position, blank history, no castling. No value or proof interface.
#include "src/fen.hpp"
#include <bits/stdc++.h>
using namespace std;
using namespace anti;
using V=vector<float>;
using S=string_view;
unsigned var(S &s){
    unsigned n=0;
    for(int i=0;i<32;i+=7){
        unsigned char c=s.at(0);
        s.remove_prefix(1);
        n|=(c&127u)<<i;
        if(c<128)return n;
    }
    throw runtime_error("varint");
}
struct Message{
    map<int,vector<S>> parts;
    Message(S s){
        while(!s.empty()){
            auto tag=var(s);
            if((tag&7)==0){var(s);continue;}
            unsigned n=(tag&7)==2?var(s):(tag&7)==5?4:0;
            if(!n||s.size()<n)throw runtime_error("wire format");
            parts[tag>>3].push_back(s.substr(0,n));
            s.remove_prefix(n);
        }
    }
    S operator[](int i)const{return parts.at(i).at(0);}
    float scalar(int i)const{
        float x;
        if((*this)[i].size()!=4)throw runtime_error("float");
        memcpy(&x,(*this)[i].data(),4);
        return x;
    }
    V layer(int i)const{
        if(!parts.contains(i))return {};
        Message m((*this)[i]);
        S data=m[3];
        float lo=m.scalar(1),step=(m.scalar(2)-lo)/65535;
        V v;
        for(size_t j=0;j<data.size();j+=2)
            v.push_back(lo+step*((unsigned char)data[j]+256*(unsigned char)data.at(j+1)));
        return v;
    }
};
void relu(V &x){for(auto &v:x)v=max(0.f,v);}
V conv(const V& x,Message m,bool activate=true){
    auto w=m.layer(1),b=m.layer(2),mu=m.layer(3),var=m.layer(4),
         g=m.layer(5),beta=m.layer(6);
    int in=x.size()/64,out=w.size()/(9*in);
    if(!out||w.size()!=size_t(9*in*out))throw runtime_error("conv shape");
    V y(out*64);
    for(int o=0;o<out;o++){
        float *dst=y.data()+64*o;
        for(int i=0;i<in;i++)for(int dy=-1;dy<=1;dy++)for(int dx=-1;dx<=1;dx++){
            float weight=w[(o*in+i)*9+3*dy+dx+4];
            for(int r=max(0,-dy);r<min(8,8-dy);r++)
                for(int c=max(0,-dx);c<min(8,8-dx);c++)
                    dst[8*r+c]+=weight*x[i*64+(r+dy)*8+c+dx];
        }
        for(int a=0;a<64;a++){
            if(!b.empty())dst[a]+=b.at(o);
            if(!mu.empty())dst[a]=(dst[a]-mu.at(o))*(g.empty()?1:g.at(o))/
                sqrt(var.at(o)+1e-5f)+(beta.empty()?0:beta.at(o));
        }
    }
    if(activate)relu(y);
    return y;
}
V dense(const V& x,V w,V b){
    if(w.size()!=b.size()*x.size())throw runtime_error("dense shape");
    for(size_t i=0;i<b.size();i++)
        b[i]=inner_product(x.begin(),x.end(),w.begin()+i*x.size(),b[i]);
    return b;
}
V infer(Position p,int clock,const Message& net){
    V x(112*64);
    for(int i=0;i<64;i++)if(auto pc=p.squares[i])
        x[64*(kind(pc)-1+6*(color(pc)!=p.side))+(i^(p.side?56:0))]=1;
    for(int i=0;i<64;i++){
        x[108*64+i]=p.side;
        x[109*64+i]=clock;
        x[111*64+i]=1;
    }
    x=conv(x,net[1]);
    for(Message block:net.parts.at(2)){
        auto z=conv(conv(x,block[1]),block[2],false);
        Message se(block[3]);
        V avg(z.size()/64);
        for(size_t i=0;i<z.size();i++)avg[i/64]+=z[i]/64;
        V y=dense(avg,se.layer(1),se.layer(2));
        relu(y);
        y=dense(y,se.layer(3),se.layer(4));
        for(size_t i=0;i<z.size();i++)
            x.at(i)+=z[i]/(1+exp(-y.at(i/64)))+y.at(i/64+avg.size());
        relu(x);
    }
    return conv(conv(x,net[11]),net[3],false);
}
int plane(int x,int y){
    constexpr int dx[]={0,1,1,1,0,-1,-1,-1,1,2,2,1,-1,-2,-2,-1};
    constexpr int dy[]={1,1,0,-1,-1,-1,0,1,2,1,-1,-2,-2,-1,1,2};
    for(int i=0;i<16;i++)for(int n=1;n<=(i<8?7:1);n++)
        if(x==dx[i]*n&&y==dy[i]*n)return i<8?7*i+n-1:56+i-8;
    throw runtime_error("move");
}
int main(int argc,char**argv){
    if(argc!=2)return 1;
    ifstream f(argv[1],ios::binary);
    string data((istreambuf_iterator<char>(f)),{}),key,fen;
    Message net(Message{data}[10]);
    while(getline(cin,key,'\t')&&getline(cin,fen)){
        auto p=parse(fen);
        string s;
        int clock;
        if(!(istringstream(fen)>>s>>s>>s>>s>>clock))return 2;
        auto policy=infer(p,clock,net);
        auto moves=legal(p);
        for(int i=0;i<moves.count;i++){
            auto m=moves.items[i];
            if(m.promotion)continue; // conventional policy cannot rank all five
            int a=m.from^(p.side?56:0),b=m.to^(p.side?56:0);
            int index=plane(b%8-a%8,b/8-a/8)*64+a;
            cout<<key<<char('a'+m.from%8)<<1+m.from/8
                <<char('a'+m.to%8)<<1+m.to/8<<'\t'<<policy.at(index)<<'\n';
        }
    }
}
