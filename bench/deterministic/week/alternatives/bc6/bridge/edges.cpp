// Enumerate the Black replies using the independent bitboard rules.
// Each White win in stdin has already been replayed from its full prefix.
// No proof can cover a sibling, even if the board happens to transpose.
#define ANTICHESS_BITS_LIBRARY
#include "bench/deterministic/week/shortcut/bits.cpp"

int main() try {
    set<string> cuts;
    string key;
    int sign;
    while (cin >> key)
        require(bool(cin >> sign) && sign == 1 && cuts.insert(key).second);
    require(cin.eof() && !cin.bad());
    key = "xc2c4b8c6";
    // White's move, then the single reply the policy continues past.
    // At 8.Kxd2 the supplied proofs must account for every covered edge.
    for (auto [move, follow] : vector<pair<string,string>>{
             {"b2b4","c6b4"}, {"d1a4","b4a2"}, {"a4a7","a8a7"},
             {"a1a2","a7a2"}, {"c1b2","a2b2"}, {"e2e3","b2d2"},
             {"e1d2",""}}) {
        key += move;
        Audit audit{{}, {}};
        auto state = audit.start(key);
        audit.push(state);
        require(state.board.turn == 1);
        bool found = false;
        for (auto reply : state.moves()) {
            auto action = uci(reply);
            auto child = key + action;
            string status = cuts.erase(child) ? "verified" : "missing";
            if (action == follow) {
                require(!found && status == "missing");
                found = true;
                status = "continue";
            }
            cout << child << '\t' << status << '\n';
        }
        require(found == !follow.empty());
        key += follow;
    }
    require(cuts.empty() && cout.flush());
} catch (const exception &e) {
    cerr << e.what() << '\n';
    return 1;
}
