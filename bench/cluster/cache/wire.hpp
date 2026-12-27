#pragma once
#include <bits/stdc++.h>
using namespace std;
#include <arpa/inet.h>
#include <rdma/rsocket.h>
using Clock=chrono::steady_clock;
double elapsed(Clock::time_point t){return chrono::duration<double>(Clock::now()-t).count();}
constexpr bool rd=true;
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
