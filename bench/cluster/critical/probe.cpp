// Lookup is advisory. Only full replay can remove a task from the GPU batch.
#include "../cache/index.hpp"
int main(int argc,char **argv){
    if(argc!=4)throw runtime_error("probe archive-directory proof-directory scores");
    string home=argv[1],out=argv[2];
    Mapping indexFile((home+"/index.bin").c_str()),archive((home+"/certificates.tsv").c_str());
    if(indexFile.n!=slots*sizeof(Entry))throw runtime_error("index size");
    ofstream scores(argv[3]);
    string key,fen;
    while(getline(cin,key,'\t')&&getline(cin,fen)){
        if(!key.starts_with("x")||key.size()>216||
           key.find_first_not_of("xabcdefgh12345678nbrqk")!=string::npos)
            throw runtime_error("key");
        auto p=parse(fen);
        auto h=fingerprint(p);
        auto entries=bucket(reinterpret_cast<Entry*>(indexFile.data),h);
        bool hit=false;
        for(int i=0;i<4&&!hit;i++){
            auto e=entries[i];
            if(e.tag!=uint32_t(h>>32)||!e.len||e.offset>=archive.n||
               e.len>archive.n-e.offset||e.len>16000000)continue;
            string_view json(archive.data+e.offset,e.len);
            Replay r{json};
            bool win;
            try{win=r.check(p,halfmove(fen));}
            catch(const runtime_error&){continue;}
            if(!r.json.empty())continue;
            string file=out+"/"+key+".json",tmp=file+".partial";
            ofstream f(tmp);
            f<<json<<'\n';
            f.close();
            if(!f||rename(tmp.c_str(),file.c_str()))throw runtime_error("write");
            scores<<key<<(win?" 0 1000000000 0 1\n":" 1000000000 0 0 -1\n");
            hit=true;
        }
        if(!hit)cout<<key<<'\t'<<fen<<'\n';
    }
    return !cin.eof()||!scores.flush()||!cout.flush();
}
