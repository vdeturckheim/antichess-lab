// Single-path hypothetical closures. Never changes proof status.
struct Cascade {
    string storage;
    unordered_map<View,unsigned> open;
    void load(const char *path){
        storage=readAll(path);
        View rows=storage;
        open.reserve(rows.size()/180);
        while(!rows.empty()){
            auto line=field(rows,'\n');
            auto key=field(line,'\t');
            if(field(line,'\t')=="0")open.emplace(key,num(field(line,'\t')));
        }
        if(open.empty())throw runtime_error("empty frontier");
    }
    static View parent(View key){
        size_t n=key.back()>='1' && key.back()<='8'?4:5;
        return key.substr(0,key.size()>n?key.size()-n:0);
    }
    unsigned depth(View key,bool win)const{
        unsigned n=0;
        while(key.size()>4){
            key=parent(key);
            auto it=open.find(key);
            if(it==open.end() || !it->second || (win && it->second!=1))break;
            ++n;
            win=!win;
        }
        return n;
    }
    double bonus(View key,bool black,double whiteDifficulty)const{
        if(open.empty())return 0;
        // The sign of log(pn/dn) is normalized to White at the caller.
        double p=1/(1+exp(clamp(whiteDifficulty,-6.,6.)));
        return 2.5*log1p(depth(key,!black))*p +
               1.6*log1p(depth(key,black))*(1-p);
    }
};
