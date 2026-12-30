// The table is sized once and its keys are immutable. The index of a
// literal key therefore remains a valid queue token after more insertions.
struct IndexedQueue {
    const Flat& graph;
    deque<uint32_t> index;
    deque<Packed> oriented;
    explicit IndexedQueue(const Flat& g) : graph(g) {}
    bool empty() const { return index.empty(); }
    size_t size() const { return index.size(); }
    void push(const Node& n, const Board& b) {
        if (n.occ) {
            index.push_back(static_cast<uint32_t>(&n - graph.data.data()));
        } else {
            // A symmetry-normalized key doesn't retain the move order.
            // One sentinel consumes exactly one literal board in FIFO order.
            index.push_back(UINT32_MAX);
            oriented.emplace_back(b);
        }
    }
    Board take() {
        auto i = index.front();
        index.pop_front();
        if (i != UINT32_MAX) return Packed(graph.data[i]);
        require(!oriented.empty());
        Board b = oriented.front();
        oriented.pop_front();
        return b;
    }
};
