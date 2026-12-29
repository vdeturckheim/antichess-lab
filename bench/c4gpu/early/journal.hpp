// A GB10 tmpfs consumes 64 KiB even for an eight-byte proof. Pack the
// separately verified JSON lines into a single append-only TSV on tmpfs.
// External consumers can extract an entry using the path in column one.
#ifdef REUSE_PREFIX
#include "perflift/prefix.hpp"
// Entries appended from loose JSON after mapping must be re-indexed from
// the next snapshot. Restore their old offsets first, even on rollback.
static std::vector<std::pair<std::string,std::streamoff>> provisional;
#endif
#ifdef LIFT_MAPPED
#include <fcntl.h>
#include <sys/mman.h>
#include <unistd.h>
#include <unordered_map>
struct JournalView {
    const char* data=nullptr;
    size_t bytes=0, valid=0;
    ~JournalView(){ if(bytes) munmap(const_cast<char*>(data),bytes); }
    void openFile(const std::string& name){
        auto size=fs::file_size(name);
        if(!size)return;
        int fd=::open(name.c_str(),O_RDONLY);
        if(fd<0)throw std::runtime_error("journal fd");
        auto base=mmap(nullptr,size,PROT_READ,MAP_PRIVATE,fd,0);
        ::close(fd);
        if(base==MAP_FAILED)throw std::runtime_error("journal mmap");
        data=static_cast<const char*>(base);
        bytes=size;
    }
} mappedJournal;
std::unordered_map<std::string,std::streamoff> offsets;
#else
std::map<std::string,std::streamoff> offsets;
#endif
std::ifstream journal;
std::ofstream appendProof;
std::string archiveName;
void loadJournal(const std::string& dir){
    archiveName=dir+"/certificates.tsv";
    std::ofstream(archiveName,std::ios::app).close();
    journal.open(archiveName);
    if(!journal)throw std::runtime_error("journal open");
#ifdef LIFT_MAPPED
    // Only the prefix complete at startup is mapped. Later appends use the stream.
    auto& view=mappedJournal;
    view.openFile(archiveName);
#ifdef REUSE_PREFIX
    view.valid=prefixCache.resume(archiveName,view.data,view.bytes);
    if(!prefixCache.retained)offsets.clear();
    else for(auto& [key,old]:provisional){
        if(old<0)offsets.erase(key);
        else offsets[key]=old;
    }
    provisional.clear();
#endif
    while(view.valid<view.bytes){
        std::string_view row(view.data+view.valid,view.bytes-view.valid);
        auto end=row.find('\n');
        if(end==row.npos){fs::resize_file(archiveName,view.valid);break;}
        row=row.substr(0,end);
        auto tab=row.find('\t');
        if(tab==row.npos)throw std::runtime_error("invalid record");
        offsets[std::string(row.substr(0,tab))]=view.valid;
        view.valid+=end+1;
    }
#ifdef REUSE_PREFIX
    prefixCache.seal(view.data,view.valid);
#endif
#else
    std::string line;
    for(;;){
        auto pos=journal.tellg();
        if(!std::getline(journal,line)){
            if(!journal.eof())throw std::runtime_error("journal read");
            break;
        }
        if(journal.eof()){
            // A process stopped during append still has its source JSON.
            fs::resize_file(archiveName,pos);
            break;
        }
        auto tab=line.find('\t');
        if(tab==std::string::npos)throw std::runtime_error("invalid record");
        offsets[line.substr(0,tab)]=pos;
    }
#endif
    appendProof.open(archiveName,std::ios::app);
    if(!appendProof)throw std::runtime_error("journal append");
}
std::string readJson(const std::string& path) {
    std::string line;
    if(path.starts_with(archiveName+"#")){
        auto k=path.substr(archiveName.size()+1);
#ifdef LIFT_MAPPED
        auto pos=static_cast<size_t>(offsets.at(k));
        if(pos<mappedJournal.valid){
            std::string_view row(mappedJournal.data+pos,mappedJournal.valid-pos);
            auto end=row.find('\n');
            if(end==row.npos || !row.starts_with(k+"\t"))
                throw std::runtime_error("journal index");
            return std::string(row.substr(k.size()+1,end-k.size()-1));
        }
#endif
        journal.clear();
        journal.seekg(offsets.at(k));
        if(!std::getline(journal,line)||!line.starts_with(k+"\t"))
           throw std::runtime_error("journal index");
        return line.substr(k.size()+1);
    }
    std::ifstream f(path);
    if (!std::getline(f,line) || f.peek()!=EOF)throw std::runtime_error("bad JSON "+path);
    return line;
}
void saveJson(const std::string& k,std::string& path){
    auto ref=archiveName+"#"+k;
    if(path==ref)return;
    auto s=readJson(path);
#ifdef REUSE_PREFIX
    auto previous=offsets.find(k);
    provisional.emplace_back(k,previous==offsets.end()?-1:previous->second);
#endif
    offsets[k]=appendProof.tellp();
    appendProof<<k<<'\t'<<s<<std::endl;
    if(!appendProof||readJson(ref)!=s)throw std::runtime_error("journal write");
    fs::remove(path);
    path=ref;
}
