// This parameter bounds only the number of distinct replay states.
size_t replayBudget(){
    const char* raw=std::getenv("POLICY_STATES");
    if(!raw)return 10000000;
    std::string_view s(raw);
    size_t n=0;
    auto [end,ec]=std::from_chars(s.data(),s.data()+s.size(),n);
    if(ec!=std::errc{}||end!=s.data()+s.size()||n==0||n>300000000)
        throw std::runtime_error("invalid POLICY_STATES");
    return n;
}
