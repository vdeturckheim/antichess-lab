// Seed an optional private continuation database from the miss journal.
// Only a canonical mover, pieces and en passant state enter the cache.
#define ANTICHESS_CHECK_LIBRARY
#include "../../check.cpp"
#include "../book.hpp"
#include "continuation.hpp"

int main(int argc,char**argv) try {
    if(argc!=2 || !argv[1][0] || setenv("RESUME_DB",argv[1],1))
        throw std::runtime_error("preload PRIVATE_DB < misses");
    std::ios::sync_with_stdio(false);
    std::cin.tie(nullptr);
    auto& state=continuation::state;
    state.open();
    std::string row;
    size_t n=0;
    while(std::getline(std::cin,row)) {
        std::istringstream in(row);
        std::string position,side,ep,tail;
        unsigned pn,dn,effort,cap,offered;
        if(!(in>>position>>side>>ep>>pn>>dn>>effort>>cap>>offered) ||
           (in>>tail) || pn>1000000000 || dn>1000000000 || effort>cap)
            throw std::runtime_error("invalid miss row");
        auto p=anti::parse(position+" "+side+" - "+ep+" 0 1");
        state.seed(ledger::identity(p),pn,dn,effort,cap,offered);
        ++n;
    }
    if(!n || !std::cin.eof() || std::cin.bad())
        throw std::runtime_error("empty or unreadable miss journal");
    state.commitSeed();
    std::cerr<<"seeded "<<n<<" estimates\n";
} catch(const std::exception& e) {
    std::cerr<<e.what()<<'\n';return 1;
}
