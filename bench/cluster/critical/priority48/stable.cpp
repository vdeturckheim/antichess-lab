// Linux reader-side guard for lane/pull/lean-pull.sh. The writer finishes
// status.tsv and todo.tsv before copying status.tsv onto latest.tsv.
#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif
#include <cerrno>
#include <chrono>
#include <filesystem>
#include <iostream>
#include <string>
#include <thread>
#include <fcntl.h>
#include <sys/mman.h>
#include <sys/sendfile.h>
#include <sys/stat.h>
#include <unistd.h>

namespace fs=std::filesystem;
using Clock=std::chrono::steady_clock;
struct FD {
    int fd;
    explicit FD(int f):fd(f){}
    FD(const FD&)=delete;
    ~FD(){if(fd>=0)close(fd);}
};
struct Source {
    fs::path file;
    struct stat before{};
    bool capture(){
        return !stat(file.c_str(),&before) && S_ISREG(before.st_mode) && before.st_size>0;
    }
    static bool sameTime(timespec a,timespec b){
        return a.tv_sec==b.tv_sec&&a.tv_nsec==b.tv_nsec;
    }
    bool same(const struct stat& b) const{
        return before.st_ino==b.st_ino && before.st_dev==b.st_dev &&
            before.st_size==b.st_size && sameTime(before.st_mtim,b.st_mtim)
            && sameTime(before.st_ctim,b.st_ctim);
    }
    bool unchanged() const{
        struct stat s{};
        return !stat(file.c_str(),&s)&&same(s);
    }
    bool newer(const Source& b) const{
        auto t=before.st_mtim,u=b.before.st_mtim;
        return t.tv_sec>u.tv_sec || (t.tv_sec==u.tv_sec&&t.tv_nsec>u.tv_nsec);
    }
    bool copyTo(int out) const{
        FD in(open(file.c_str(),O_RDONLY|O_CLOEXEC));
        struct stat s{};
        char tail;
        if(in.fd<0 || fstat(in.fd,&s) || !same(s) ||
           pread(in.fd,&tail,1,before.st_size-1)!=1 || tail!='\n')return false;
        off_t n=0;
        while(n<before.st_size){
            auto written=sendfile(out,in.fd,&n,before.st_size-n);
            if(written<0&&errno==EINTR)continue;
            if(written<=0)return false;
        }
        return lseek(out,0,SEEK_SET)==0 &&
            !fcntl(out,F_ADD_SEALS,F_SEAL_WRITE|F_SEAL_SHRINK|F_SEAL_GROW|F_SEAL_SEAL);
    }
};
int main(int argc,char**argv)try{
    if(argc!=6)throw std::runtime_error("expected latest todo history limit reserve");
    auto rank=fs::path(argv[0]).parent_path()/"rank48.inner";
    Source latest{argv[1]},todo{argv[2]},status{todo.file.parent_path()/"status.tsv"};
    auto end=Clock::now()+std::chrono::milliseconds(8000);
    for(int attempt=0;Clock::now()<end;attempt++){
        if(attempt)std::this_thread::sleep_for(std::chrono::milliseconds(125));
        if(!latest.capture() || !status.capture() || !todo.capture() ||
           latest.before.st_size!=status.before.st_size ||
           !latest.newer(status) || !latest.newer(todo))continue;
        if(latest.before.st_size>2LL*1024*1024*1024-todo.before.st_size)
            throw std::runtime_error("queue snapshot exceeds 2 GiB limit");
        // Keep only anonymous sealed files. The child selectors reopen
        // /proc/self/fd/N by name. No journal is copied or touched.
        FD first(memfd_create("queue-status",MFD_ALLOW_SEALING));
        FD second(memfd_create("queue-todo",MFD_ALLOW_SEALING));
        if(first.fd<0||second.fd<0)throw std::runtime_error("memfd_create failed");
        if(!latest.copyTo(first.fd)||!todo.copyTo(second.fd)||
           !latest.unchanged()||!todo.unchanged()||!status.unchanged())continue;
        std::string a="/proc/self/fd/"+std::to_string(first.fd);
        std::string b="/proc/self/fd/"+std::to_string(second.fd);
        if(attempt)std::cerr<<"queue snapshot retries "<<attempt<<'\n';
        execl(rank.c_str(),rank.c_str(),a.c_str(),b.c_str(),argv[3],argv[4],argv[5],nullptr);
        throw std::runtime_error("cannot launch rank48.inner");
    }
    std::cerr<<"queue inputs updating, retry at outer boundary\n";
    return 3;
}catch(const std::exception& e){std::cerr<<"queue: "<<e.what()<<'\n';return 2;}
