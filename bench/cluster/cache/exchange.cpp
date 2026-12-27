#include "index.hpp"
#include "wire.hpp"
Mapping *archive;
Entry *indexData;
string answer(string_view query){
    require(query.size()%8==0&&query.size()<=8192*8);
    string reply;
    for(uint32_t i=0;i<query.size()/8;i++){
        uint64_t h;
        memcpy(&h,query.data()+8*i,8);
        Entry* b=bucket(indexData,h);
        for(int j=0;j<4;j++){
            Entry e=b[j];
            if(e.tag!=uint32_t(h>>32)||!e.len||e.offset>=archive->n ||
               e.len>archive->n-e.offset||e.len>16000000)continue;
            if(reply.size()+e.len>128u*1024*1024)break;
            reply.append((char*)&i,4).append((char*)&e.len,4);
            reply.append(archive->data+e.offset,e.len);
            break;
        }
    }
    return reply;
}
struct Task{string key,fen;uint64_t hash;};
vector<Task> tasks;
sockaddr_in addr[4]{};
int rankId;
int listenOn(){
    int s=rsocket(AF_INET,SOCK_STREAM,0);
    require(s>=0&&!rbind(s,(sockaddr*)&addr[rankId],sizeof(sockaddr_in))&&!rlisten(s,8));
    return s;
}
void serve(int listener){
    bool served[4]={};
    vector<jthread> threads;
    for(int k=0;k<3;k++){
        sockaddr_in src{};socklen_t len=sizeof(src);
        int fd=raccept(listener,(sockaddr*)&src,&len);
        int r=0;
        while(r<4&&src.sin_addr.s_addr!=addr[r].sin_addr.s_addr)++r;
        require(fd>=0&&r<4&&r!=rankId&&!served[r]);
        served[r]=true;
        threads.emplace_back([fd]{
            while(true){
                auto q=getmsg(fd);
                if(q.empty())break;
                put(fd,answer(q));
            }
            rclose(fd);
        });
    }
    rclose(listener);
}
void request(int peer){
    int s=-1;
    if(peer!=rankId){
        auto local=addr[rankId];local.sin_port=0;
        for(int t=0;t<60;t++){
            s=rsocket(AF_INET,SOCK_STREAM,0);
            require(s>=0&&!rbind(s,(sockaddr*)&local,sizeof(local)));
            if(!rconnect(s,(sockaddr*)&addr[peer],sizeof(local)))break;
            rclose(s);s=-1;
            this_thread::sleep_for(chrono::milliseconds(500));
        }
        require(s>=0);
    }
    auto start=Clock::now();
    size_t bytes=0,good=0,rejected=0;
    ofstream hits("hits"+to_string(peer));
    for(size_t base=0;base<tasks.size();base+=8192){
        string q;
        for(size_t i=base;i<min(tasks.size(),base+8192);i++)q.append((char*)&tasks[i].hash,8);
        if(s>=0)put(s,q);
        string reply=s<0?answer(q):getmsg(s);
        bytes+=reply.size();
        string_view left(reply);
        while(!left.empty()){
            uint32_t i,n;
            require(left.size()>=8);
            memcpy(&i,left.data(),4);memcpy(&n,left.data()+4,4);left.remove_prefix(8);
            require(i<q.size()/8&&n&&n<=left.size());
            const auto& task=tasks[base+i];
            auto json=left.substr(0,n);left.remove_prefix(n);
            Replay check{json};
            try{
                bool win=check.check(parse(task.fen),halfmove(task.fen));
                if(!check.json.empty())throw runtime_error("trailing JSON");
                hits<<task.key<<'\t'<<(win?1:-1)<<'\t'<<task.fen<<'\t'<<json<<'\n';
                ++good;
            }catch(const runtime_error&){++rejected;}
        }
    }
    if(s>=0){put(s,"");rclose(s);}
    hits.close();require(hits.good());
    ofstream("peer"+to_string(peer))<<rankId<<','<<peer<<','<<tasks.size()<<','<<bytes<<','<<good<<','<<rejected<<','<<elapsed(start)<<endl;
}
int main(int argc,char**argv){
    require(argc==4&&getenv("HOSTS"));
    rankId=stoi(argv[1]);require(rankId>=0&&rankId<4);
    istringstream hosts(getenv("HOSTS"));
    for(auto& a:addr){
        string ip;hosts>>ip;
        a.sin_family=AF_INET;a.sin_port=htons(stoi(argv[2]));
        require(inet_pton(AF_INET,ip.c_str(),&a.sin_addr)==1);
    }
    Mapping source(argv[3]),cache("index.bin");
    require(cache.n==slots*sizeof(Entry));
    archive=&source;indexData=(Entry*)cache.data;
    jthread server(serve,listenOn());
    ifstream input("targets");
    string key,fen;
    while(getline(input,key,'\t')&&getline(input,fen)){
        require(key.starts_with("x")&&key.find_first_not_of("xabcdefgh12345678nbrqk")==string::npos);
        tasks.push_back({key,fen,fingerprint(parse(fen))});
    }
    require(input.eof()&&!tasks.empty());
    vector<jthread> workers;
    for(int p=0;p<4;p++)workers.emplace_back(request,p);
}
