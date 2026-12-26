// A GB10 tmpfs consumes 64 KiB even for an eight-byte proof. Pack the
// separately verified JSON lines into a single append-only TSV on tmpfs.
// External consumers can extract an entry using the path in column one.
std::map<std::string,std::streamoff> offsets;
std::ifstream journal;
std::ofstream appendProof;
std::string archiveName;
void loadJournal(const std::string& dir){
    archiveName=dir+"/certificates.tsv";
    std::ofstream(archiveName,std::ios::app).close();
    journal.open(archiveName);
    if(!journal)throw std::runtime_error("journal open");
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
    appendProof.open(archiveName,std::ios::app);
    if(!appendProof)throw std::runtime_error("journal append");
}
std::string readJson(const std::string& path) {
    std::string line;
    if(path.starts_with(archiveName+"#")){
        auto k=path.substr(archiveName.size()+1);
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
    offsets[k]=appendProof.tellp();
    appendProof<<k<<'\t'<<s<<std::endl;
    if(!appendProof||readJson(ref)!=s)throw std::runtime_error("journal write");
    fs::remove(path);
    path=ref;
}
