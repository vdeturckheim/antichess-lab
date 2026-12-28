// Private loopback origin for Tailscale Serve. Only serve fixed dashboard files.
#include <arpa/inet.h>
#include <unistd.h>
#include <algorithm>
#include <fstream>
#include <iostream>
#include <sstream>
#include <string>
#include <ctime>
using namespace std;
string readfile(string path){
  ifstream in(path);
  return {istreambuf_iterator<char>(in),{}};
}
void serve(int fd,const string& owner){
  timeval timeout{3,0};
  setsockopt(fd,SOL_SOCKET,SO_RCVTIMEO,&timeout,sizeof timeout);
  setsockopt(fd,SOL_SOCKET,SO_SNDTIMEO,&timeout,sizeof timeout);
  string req;
  char buf[4096];
  while(req.find("\r\n\r\n")==string::npos){
    int n=recv(fd,buf,sizeof buf,0);
    if(n<=0 || req.size()>32768)return;
    req.append(buf,n);
  }
  istringstream headers(req);
  string method,path,version,line,user;
  headers>>method>>path>>version;
  getline(headers,line);
  while(getline(headers,line)&&line!="\r"){
    auto k=line.find(':');
    if(k==string::npos)continue;
    string key=line.substr(0,k);
    for(auto& c:key)c=tolower((unsigned char)c);
    if(key=="tailscale-user-login"){
      user+=line.substr(k+1);
      user.erase(0,user.find_first_not_of(" \t"));
      if(user.ends_with('\r'))user.pop_back();
    }
  }
  string status="200 OK",type="text/html; charset=utf-8",body;
  path=path.substr(0,path.find('?'));
  if(user!=owner||method!="GET")status="403 Forbidden";
  else if(path=="/")body=readfile("mobile.html");
  else if(path=="/full")body=readfile("index.html");
  else if(path=="/view.js"){body=readfile("view.js");type="text/javascript";}
  else if(path=="/data"){body=readfile("data.json");type="application/json";}
  else status="404 Not Found";
  if(status=="200 OK" && body.empty())status="503 Service Unavailable";
  if(path=="/"||path=="/full")cerr<<time(nullptr)<<" "<<path<<" "<<status<<endl;
  auto response="HTTP/1.1 "+status+"\r\nContent-Type: "+type+"\r\nCache-Control: no-store\r\nX-Frame-Options: DENY\r\nConnection: close\r\nContent-Length: "+to_string(body.size())+"\r\n\r\n"+body;
  for(size_t i=0;i<response.size();){
    auto n=send(fd,response.data()+i,response.size()-i,MSG_NOSIGNAL);
    if(n<=0)return;
    i+=n;
  }
}
int main(){
  string owner;
  if(!getline(ifstream("owner"),owner)||owner.empty())return 1;
  int sock=socket(AF_INET,SOCK_STREAM,0),one=1;
  setsockopt(sock,SOL_SOCKET,SO_REUSEADDR,&one,sizeof one);
  sockaddr_in a{};a.sin_family=AF_INET;a.sin_port=htons(48765);a.sin_addr.s_addr=htonl(INADDR_LOOPBACK);
  if(bind(sock,(sockaddr*)&a,sizeof a)||listen(sock,12))return 2;
  for(;;){int fd=accept(sock,nullptr,nullptr);if(fd<0)return 3;serve(fd,owner);close(fd);}
}
