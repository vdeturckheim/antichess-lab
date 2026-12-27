// Four homogeneous Linux workers, trusted isolated fabric. One process per node.
#include <arpa/inet.h>
#include <netinet/tcp.h>
#include <rdma/rsocket.h>
#include <unistd.h>
#include <bits/stdc++.h>
using namespace std;
using Clock=chrono::steady_clock;
double elapsed(Clock::time_point t){return chrono::duration<double>(Clock::now()-t).count();}
bool rd;
void require(bool ok){
    if(!ok){perror("cluster operation failed");exit(1);}
}
void transfer(int fd, void *buf, size_t n, bool sending){
    char *p=(char*)buf;
    while(n){
        ssize_t k=sending?(rd?rsend:send)(fd,p,n,0):(rd?rrecv:recv)(fd,p,n,0);
        if(k<0 && errno==EINTR)continue;
        require(k>0);
        p+=k;n-=k;
    }
}
void put(int fd,string_view s){
    uint32_t n=s.size();
    require(n==s.size());
    transfer(fd,&n,4,true);
    transfer(fd,const_cast<char*>(s.data()),n,true);
}
string getmsg(int fd){
    uint32_t n;
    transfer(fd,&n,4,false);
    require(n<=256u*1024*1024);
    string s(n,0);
    transfer(fd,s.data(),n,false);
    return s;
}
#ifdef RESIDENT_CLUSTER
int residentSearch();
#endif
vector<string> batches;
string solve(int i){
    require(i>=0 && i<int(batches.size()));
    ofstream("batch")<<batches[i];
#ifdef RESIDENT_CLUSTER
    if(getenv("WARM")){
        require(system("bash run.sh prepare")==0);
        require(residentSearch()==0);
        require(system("bash run.sh replay")==0);
    } else
#endif
    require(system("bash run.sh")==0);
    ifstream f("job/trees/certificates.tsv");
    require(f.good());
    return string(istreambuf_iterator<char>(f),{});
}
int main(int argc,char**argv){
    require(argc==6 && getenv("HOSTS"));
    rd=string(argv[1])=="rdma";
    int rank=stoi(argv[2]), port=stoi(argv[3]), width=stoi(argv[5]);
    string mode=argv[4];
    int count=mode=="solo"?1:4;
    require(rank>=0 && rank<count && width>0 && 768%width==0);
    bool gather=getenv("FRONTIER_MERGE")!=nullptr;
    if(gather)require(count==4 && getenv("FRONTIER_QUEUE"));
    ifstream in(gather?"local":"tasks");
    string line;
    int rows=0;
    auto load=[&](istream& input){
        batches.clear();rows=0;
        while(getline(input,line)){
            if(rows++%width==0)batches.emplace_back();
            batches.back()+=line+"\n";
        }
    };
    load(in);
    if (getenv("FRONTIER_QUEUE"))
        require(rows>0 && rows<=65536 && (mode=="pool" || mode=="fixed"));
    else require(rows==768 || rows==2304);
    int fd[4]={};
    sockaddr_in addr[4]={};
    istringstream hosts(getenv("HOSTS"));
    for(auto &a:addr){
        string ip;hosts>>ip;
        a.sin_family=AF_INET;
        require(inet_pton(AF_INET,ip.c_str(),&a.sin_addr)==1);
    }
    addr[0].sin_port=htons(port);
    auto tune=[](int s){
        int one=1;
        if(!rd)require(!setsockopt(s,IPPROTO_TCP,TCP_NODELAY,&one,sizeof(one)));
    };
    if(count>1){
        int s=(rd?rsocket:socket)(AF_INET,SOCK_STREAM,0);
        require(s>=0);
        require(!(rd?rbind : ::bind)(s,(sockaddr*)&addr[rank],sizeof(sockaddr_in)));
        if(rank){
            for(int attempt=0;(rd?rconnect:connect)(s,(sockaddr*)&addr[0],sizeof(sockaddr_in));attempt++){
                require(gather && attempt<45);
                (rd?rclose:close)(s);
                this_thread::sleep_for(chrono::seconds(1));
                s=(rd?rsocket:socket)(AF_INET,SOCK_STREAM,0);
                require(s>=0 && !(rd?rbind : ::bind)(s,(sockaddr*)&addr[rank],sizeof(sockaddr_in)));
            }
            tune(s);
            if(gather){
                put(s,accumulate(batches.begin(),batches.end(),string{}));
                auto text=getmsg(s);
                istringstream input(text);load(input);
                ofstream("tasks")<<text;
            }
            while(true){
                string m=getmsg(s);
                if(m=="end"){
                    if(gather)ofstream("merged/certificates.tsv")<<getmsg(s);
                    break;
                }
                if(m=="ping")put(s,"pong");
                else if(m=="bulk")put(s,string(8<<20,'a'));
                else put(s,solve(stoi(m)));
            }
            (rd?rclose:close)(s);
            return 0;
        }
        require(!(rd?rlisten:listen)(s,8));
        for(int i=1;i<4;i++){
            sockaddr_in a{};
            socklen_t len=sizeof(a);
            int c=(rd?raccept:accept)(s,(sockaddr*)&a,&len);
            require(c>=0);
            int j=1;
            while(j<4 && a.sin_addr.s_addr!=addr[j].sin_addr.s_addr)++j;
            require(j<4 && !fd[j]);
            fd[j]=c;tune(c);
        }
        (rd?rclose:close)(s);
    }
    auto parallel=[&](int first,auto fn){
        vector<jthread> threads;
        for(int r=first;r<count;r++)threads.emplace_back(fn,r);
    };
    if(gather){
        string text;
        set<string> seen;
        map<string,string> keys;
        for(int i=0;i<4;i++){
            istringstream lines(i?getmsg(fd[i]):accumulate(batches.begin(),batches.end(),string{}));
            while(getline(lines,line)){
                auto tab=line.find('\t');
                require(tab!=string::npos);
                auto fen=line.substr(tab+1);
                auto [it,added]=keys.emplace(line.substr(0,tab),fen);
                require(added||it->second==fen);
                if(seen.insert(fen).second)text+=line+"\n";
            }
        }
        istringstream input(text);load(input);
        ofstream("tasks")<<text;
        parallel(1,[&](int r){put(fd[r],text);});
    }
    double latency[4]={};
    if(!gather)parallel(1,[&](int r){
        put(fd[r],"ping");require(getmsg(fd[r])=="pong");
        auto t=Clock::now();
        for(int i=0;i<200;i++){put(fd[r],"ping");require(getmsg(fd[r])=="pong");}
        latency[r]=elapsed(t)*5000;
    });
    auto start=Clock::now();
    if(!gather)parallel(1,[&](int r){
        for(int i=0;i<4;i++){
            put(fd[r],"bulk");require(getmsg(fd[r]).size()==8<<20);
        }
    });
    double rate=(gather||count==1)?0:96*8.388608/elapsed(start)/1000;
    int n=batches.size();
    vector<string> results(n);
    atomic<int> next{0};
    int jobs[4]={};
    double finish[4]={};
    start=Clock::now();
    parallel(0,[&](int r){
        for(int k=r;;k+=count){
            int i=mode=="pool"?next.fetch_add(1):k;
            if(i>=n)break;
            if(r){put(fd[r],to_string(i));results[i]=getmsg(fd[r]);}
            else results[i]=solve(i);
            jobs[r]++;
        }
        finish[r]=elapsed(start);
    });
    double work=elapsed(start);
    ofstream out("merged/certificates.tsv");
    size_t bytes=0;
    for(auto& s:results){out<<s;bytes+=s.size();}
    out.close();require(out.good());
    require(system("../lift.base merged verified tasks <tasks 2>check")==0);
    double total=elapsed(start);
    string payload;
    if(gather){
        payload.reserve(bytes);
        for(auto &s:results)payload+=s;
        require(payload.size()<=256u*1024*1024);
    }
    parallel(1,[&](int r){
        put(fd[r],"end");
        if(gather)put(fd[r],payload);
        (rd?rclose:close)(fd[r]);
    });
    ifstream status("verified/status.tsv");
    int wins=0,losses=0,seen=0;
    while(getline(status,line)){
        istringstream row(line);
        string key;int sign;
        require(bool(row>>key>>sign));
        wins+=sign==1;losses+=sign==-1;seen++;
    }
    require(seen==rows);
    cout<<argv[1]<<','<<mode<<','<<width<<','<<work<<','<<total<<','<<wins<<','<<losses<<','<<bytes;
    for(int v:jobs)cout<<','<<v;
    for(double v:finish)cout<<','<<v;
    for(int r=1;r<4;r++)cout<<','<<latency[r];
    cout<<','<<rate<<endl;
}
