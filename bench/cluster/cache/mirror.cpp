// Ring replication over the isolated worker fabric. Validate against the
// original SHA-256 digest collected separately through the SSH controller.
#include "wire.hpp"
int main(int argc,char**argv){
    require(argc==3&&getenv("HOSTS"));
    int rank=stoi(argv[1]);require(rank>=0&&rank<4);
    int next=(rank+1)%4,prev=(rank+3)%4;
    sockaddr_in a[4]{};
    istringstream hosts(getenv("HOSTS"));
    for(auto& h:a){
        string ip;hosts>>ip;
        h.sin_family=AF_INET;h.sin_port=htons(stoi(argv[2]));
        require(inet_pton(AF_INET,ip.c_str(),&h.sin_addr)==1);
    }
    int listener=rsocket(AF_INET,SOCK_STREAM,0);
    require(listener>=0&&!rbind(listener,(sockaddr*)&a[rank],sizeof(sockaddr_in))&&!rlisten(listener,1));
    jthread receiver([&]{
        sockaddr_in addr{};socklen_t len=sizeof(addr);
        int s=raccept(listener,(sockaddr*)&addr,&len);
        require(s>=0&&addr.sin_addr.s_addr==a[prev].sin_addr.s_addr);
        ofstream out("replica.partial",ios::binary);
        size_t total=0;
        while(true){
            auto blob=getmsg(s);
            if(blob.empty())break;
            total+=blob.size();require(total<8ull<<30);
            out<<blob;
        }
        out.close();require(out.good());
        put(s,"received");rclose(s);rclose(listener);
    });
    sleep(2);
    int s=rsocket(AF_INET,SOCK_STREAM,0);
    auto local=a[rank];local.sin_port=0;
    require(s>=0&&!rbind(s,(sockaddr*)&local,sizeof(local)));
    require(!rconnect(s,(sockaddr*)&a[next],sizeof(local)));
    ifstream in("checkpoint.tar.zst",ios::binary);
    string buf(4<<20,0);
    while(in.read(buf.data(),buf.size())||in.gcount())put(s,string_view(buf.data(),in.gcount()));
    require(in.eof());
    put(s,"");require(getmsg(s)=="received");rclose(s);
}
