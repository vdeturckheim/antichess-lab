// One private Unix socket per worker. Only paths to the caller's scratch files
// cross the socket. A closed connection never counts as a completed batch.
#include <sys/socket.h>
#include <sys/un.h>
#include <unistd.h>
#include <poll.h>
#include <cstdlib>
#include <string>
#include <sstream>
#include <iostream>
#include <cstring>
int main(int argc, char **argv) try {
  sockaddr_un addr{};
  addr.sun_family = AF_UNIX;
  std::strcpy(addr.sun_path, ".frontier/socket");
  int fd = socket(AF_UNIX, SOCK_SEQPACKET | SOCK_CLOEXEC, 0);
  if (fd < 0) return 2;
#ifdef FRONTIER_CLIENT
  if (argc != 5 || !getenv("SCORES") || !getenv("PROOFS")) return 2;
  if (connect(fd, (sockaddr*)&addr, sizeof(addr))) return 3;
  std::ostringstream req;
  req << argv[1] << ' ' << argv[2] << ' ' << argv[3] << ' ' << argv[4]
      << ' ' << getenv("PROOFS") << ' ' << getenv("SCORES") << ' '
      << (getenv("FRONTIER_TT") ? 1 : 0);
  auto msg = req.str();
  if (msg.size() >= 8192 || send(fd,msg.data(),msg.size(),MSG_NOSIGNAL) != ssize_t(msg.size())) return 4;
  char ok;
  return recv(fd,&ok,1,0)==1 && ok=='1' ? 0 : 5;
#else
  check(cudaSetDeviceFlags(cudaDeviceScheduleBlockingSync));
  unlink(addr.sun_path);
  if (bind(fd,(sockaddr*)&addr,sizeof(addr)) || listen(fd,4)) return 2;
  pollfd wait{fd,POLLIN,0};
  while (poll(&wait,1,180000)>0) {
    int peer=accept(fd,nullptr,nullptr);
    if(peer<0) break;
    char buf[8192];
    auto n=recv(peer,buf,sizeof(buf),0);
    if(n<=0 || n>=ssize_t(sizeof(buf))) { close(peer); continue; }
    std::istringstream req(std::string(buf,n));
    unsigned budget;
    int repeats,tt;
    std::string policy,dir,proofs,scores;
    if(!(req>>budget>>repeats>>policy>>dir>>proofs>>scores>>tt) || repeats || !budget ||
       !(policy=="bands128" || policy=="counter128" || policy=="material128" ||
         policy=="negamax128" || policy=="bands256" || policy=="counter256" ||
         policy=="material256" || policy=="negamax256")) {close(peer); continue;}
    setenv("PROOFS",proofs.c_str(),1);
    setenv("SCORES",scores.c_str(),1);
    if(tt) setenv("FRONTIER_TT","1",1); else unsetenv("FRONTIER_TT");
    std::ifstream input(dir+"/tasks");
    std::ofstream output(dir+"/out");
    bool ok=input && output && !runFrontier(budget,policy,input,output);
    output.close();
    if(ok && output) send(peer,"1",1,MSG_NOSIGNAL);
    close(peer);
  }
  return 0;
#endif
} catch(const std::exception &e) {
  std::cerr<<e.what()<<'\n';
  return 2;
}
