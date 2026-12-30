// Re-encode a four-man symmetry policy using more orbits. The resulting
// stream remains a candidate until both independent replays succeed.
#define ANTICHESS_BITS_LIBRARY
#include "bench/deterministic/week/shortcut/bits.cpp"
#include "kd8/order.hpp"
#include "roots.hpp"
#include <cstdlib>
#include <deque>
#include <charconv>
#include "budget.inc"
using namespace anti;
using namespace std;
namespace {
struct Key {
    uint64_t occupied = 0, code = 0;
    bool operator==(const Key&) const = default;
};
// Pack the literal orientation for the queue, independently of the
// equivalence class used by either visited set.
Key pack(const Board& b) {
    Key key{b.side[0] | b.side[1], uint64_t(2 * (b.ep + 1) + b.turn)};
    require(key.occupied && popcount(key.occupied) <= 12);
    for (Bits cells = key.occupied; cells; cells &= cells - 1) {
        Bits s = bit(low(cells));
        unsigned p = 1;
        while (p <= 6 && !(b.pieces[p] & s)) ++p;
        require(p <= 6);
        key.code = key.code * 16 + p + ((b.side[1] & s) ? 8 : 0);
    }
    return key;
}
Board unpack(Key key) {
    Board b(Position{});
    while (key.occupied) {
        Bits s = bit(63 - __builtin_clzll(key.occupied));
        b.side[(key.code >> 3) & 1] |= s;
        b.pieces[key.code & 7] |= s;
        key.code >>= 4;
        key.occupied ^= s;
    }
    b.turn = key.code & 1;
    b.ep = int(key.code >> 1) - 1;
    return b;
}
unsigned transform(unsigned i, unsigned t) {
    if (t & 4) i = (i >> 3) | ((i & 7) << 3);
    if (t & 2) i ^= 56;
    if (t & 1) i ^= 7;
    return i;
}
struct Oriented { Key key; unsigned t; };
Oriented identify(Key board, unsigned limit) {
    unsigned n = popcount(board.occupied);
    if (n > limit || board.code >> (4 * n + 1)) return {board, 0};
    unsigned pieces[6], squares[6];
    unsigned transforms = 8;
    for (unsigned i = 0; i < n; ++i) {
        pieces[i] = board.code & 15;
        if ((pieces[i] & 7) == Pawn) transforms = 2;
        squares[i] = 63 - __builtin_clzll(board.occupied);
        board.code >>= 4;
        board.occupied ^= bit(squares[i]);
    }
    Oriented best{{0, UINT64_MAX}, 0};
    for (unsigned t = 0; t < transforms; ++t) {
        unsigned sorted[6];
        for (unsigned i = 0; i < n; ++i) {
            auto code = 64 * pieces[i] + transform(squares[i], t);
            auto j = i;
            while (j && sorted[j-1] > code) {
                sorted[j] = sorted[j-1];
                --j;
            }
            sorted[j] = code;
        }
        uint64_t value = 2 + board.code;
        for (unsigned j = 0; j < n; ++j) value = (value << 10) | sorted[j];
        if (value < best.key.code) best = {{0, value}, t};
    }
    return best;
}
// Old actions are orientation independent. Promotion types are unchanged
// by file reflection. More general transformations never involve pawns.
uint16_t action(Move m, unsigned t) {
    return 1 + 8 * (transform(m.from,t) * 64 + transform(m.to,t)) + m.promotion;
}
struct Seen {
    size_t cap, used = 0;
    vector<Key> keys;
    vector<uint16_t> choices;
    Seen(size_t n, bool record):cap(n), keys(n + n/3 + 16), choices(record ? keys.size() : 0) {}
    size_t find(Key k) const {
        uint64_t v = (k.occupied * 0x9e3779b97f4a7c15ULL) ^ k.code;
        v ^= v >> 30;
        v *= 0xbf58476d1ce4e5b9ULL;
        v ^= v >> 27;
        size_t pos = (__uint128_t(v) * keys.size()) >> 64;
        while (keys[pos].occupied || keys[pos].code) {
            if (keys[pos] == k) break;
            if (++pos == keys.size()) pos = 0;
        }
        return pos;
    }
    bool put(Key k) {
        auto i = find(k);
        if (keys[i] == k) return false;
        require(used < cap);
        keys[i] = k;
        ++used;
        return true;
    }
};
void traverse(const vector<Key>& starts, Seen& old, Seen& visited, unsigned threshold, unsigned owner, bool read) {
    deque<Key> queue;
    auto push = [&](Key board) {
        if (visited.put(identify(board,threshold).key)) queue.push_back(board);
    };
    for (auto k : starts) push(k);
    size_t choices = 0, edges = 0, terminals = 0;
    while (!queue.empty()) {
        auto actual = queue.front();
        auto b = unpack(actual);
        queue.pop_front();
        require(b.side[owner^1]);
        MoveBuffer<MaxMoves> list;
        expand(b,tables,list);
        require(list.count >= 0 && list.count <= MaxMoves);
        if (!b.side[owner] || !list.count) {
            require(!b.side[owner] || b.turn == owner);
            ++terminals;
            continue;
        }
        sort(list.moves, list.moves + list.count, [](Move a,Move b) {return uciOrder(a) < uciOrder(b);});
        if (b.turn != owner) {
            edges += list.count;
            for (int i = 0; i < list.count; ++i) push(pack(b.after(list.moves[i])));
            continue;
        }
        auto id = identify(actual, 4);
        auto index = old.find(id.key);
        require(old.keys[index] == id.key);
        auto& code = old.choices[index];
        int i = 0;
        if (read) {
            i = cin.get();
            require(i >= 0 && i < list.count && !code);
            code = action(list.moves[i], id.t);
        } else {
            require(code);
            while (i < list.count && code != action(list.moves[i],id.t)) ++i;
            require(i < list.count && i < 256);
            cout.put(char(i));
        }
        ++choices;
        push(pack(b.after(list.moves[i])));
    }
    if (read) require(cin.peek() == EOF && !cin.bad());
    cerr << "states " << visited.used << " choices " << choices
         << (owner ? " white_moves " : " black_moves ") << edges << " terminals " << terminals << '\n';
}
}
int main(int argc,char** argv) try {
    ios::sync_with_stdio(false);
    cin.tie(nullptr);
    require(argc == 3 || (argc == 4 && string_view(argv[3]) == "black"));
    auto arg = string_view(argv[2]);
    require(arg=="4" || arg=="5" || arg=="6");
    vector<Key> roots;
    for (auto& key : policyRoots(argv[1])) {
        Audit a{{},{}};
        roots.push_back(pack(a.start(key).board));
    }
    Seen old(replayBudget(),true);
    traverse(roots, old, old, 4, argc == 4, true);
    // An ordinary board must occur literally. Up to four men, the
    // source traversal already handles every legal orientation in its
    // orbit, so the later action lookup must use the same orbit key.
    if (const char* path = std::getenv("POLICY_TARGETS")) {
        roots.clear();
        for (auto& key : policyRoots(path)) {
            Audit a{{},{}};
            auto root = pack(a.start(key).board);
            auto vertex = identify(root,4).key;
            require(old.keys[old.find(vertex)] == vertex);
            roots.push_back(root);
        }
    }
    Seen joined(replayBudget(),false);
    traverse(roots, old, joined, arg[0]-'0', argc == 4, false);
    return !cout.flush();
} catch (const std::exception& e) {
    std::cerr << e.what() << '\n';
    return 1;
}
