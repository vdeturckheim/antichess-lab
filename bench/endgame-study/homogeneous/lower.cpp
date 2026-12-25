// White win with a first-capture deadline. No rank pruning and no filtering
// of quiet choices. Build the entire three-kings-against-one graph twice.
#define KINGS_LIBRARY
#include "kings.cpp"
using Byte = unsigned char;
std::vector<int16_t> ranks(std::string dir, int count) {
  n = count;
  span = c[64][n];
  std::vector<int16_t> r(32 * span);
  std::ifstream f(dir + "/" + material() + ".i16", std::ios::binary);
  if (!f.read((char *)r.data(), 2 * r.size()) || f.peek() != EOF)
    throw std::runtime_error("rank file");
  return r;
}
int main(int argc, char **argv) try {
  if (argc != 2)
    throw std::runtime_error("usage: lower DIR");
  init();
  auto two = ranks(argv[1], 2), three = ranks(argv[1], 3);
  const U rows = three.size();
  std::vector<Byte> prev(rows), cur(rows), capture(rows);
  std::vector<unsigned> edges, offset(rows + 1);
  // A second solver uses incoming edges and a queue, never the budget loop.
  std::vector<std::vector<unsigned>> parents(rows);
  std::vector<Byte> remaining(rows);
  std::vector<unsigned> distance(rows), queue;
  U positions = 0;
  for (U i = 0; i < rows; ++i) {
    offset[i] = edges.size();
    int bucket = i / 2 / span;
    int k = bucket % 4 + 8 * (bucket / 4);
    U r = i / 2 % span;
    int s = 63;
    bool overlap = false;
    for (int j = 3; j > 0; --j) {
      while (c[s][j] > r)
        --s;
      overlap |= s == k;
      r -= c[s--][j];
    }
    if (overlap) {
      if (three[i])
        throw std::runtime_error("invalid rank");
      continue;
    }
    ++positions;
    auto p = decode(i);
    Board b(p);
    if (boardIndex(b) != i || encode(p) != i)
      throw std::runtime_error("inverse");
    auto ml = legal(p);
    Expansion other;
    expand(b, tables, other);
    if (ml.count != other.count || !ml.count)
      throw std::runtime_error("moves");
    bool takes = p.squares[ml.items[0].to] != 0;
    std::vector<unsigned> a, z;
    if (takes && p.side) {
      n = 2;
      span = c[64][2];
    }
    for (int j = 0; j < ml.count; ++j) {
      bool first = p.squares[ml.items[j].to] != 0,
           second = (bit(other.moves[j].to) & b.side[1 - b.turn]) != 0;
      if (first != takes || second != takes)
        throw std::runtime_error("capture rule");
      if (takes && !p.side)
        continue; // Taking the last Black man loses.
      a.push_back(encode(play(p, ml.items[j])));
      z.push_back(boardIndex(b.after(other.moves[j])));
    }
    n = 3;
    span = c[64][3];
    if (takes) {
      bool forced = p.side;
      for (unsigned child : z)
        if (two.at(child) <= 0)
          forced = false;
      if (forced) {
        distance[i] = 1;
        queue.push_back(i);
      }
    } else {
      remaining[i] = z.size();
      for (unsigned child : z)
        parents[child].push_back(i);
    }
    std::sort(a.begin(), a.end());
    std::sort(z.begin(), z.end());
    if (a != z)
      throw std::runtime_error("successors");
    if (takes) {
      capture[i] = p.side && std::all_of(a.begin(), a.end(), [&](unsigned u) {
                     return two.at(u) > 0;
                   });
    } else
      edges.insert(edges.end(), a.begin(), a.end());
  }
  offset[rows] = edges.size();
  if (positions != 2 * 16 * c[63][3])
    throw std::runtime_error("coverage");
  for (U cursor = 0; cursor < queue.size(); ++cursor) {
    unsigned child = queue[cursor];
    for (unsigned parent : parents[child]) {
      if (distance[parent])
        continue;
      if (parent % 2 && --remaining[parent])
        continue;
      distance[parent] = 1 + distance[child];
      queue.push_back(parent);
    }
  }
  std::cout << "deadline,missing_white_to_move,missing_black_to_move,first_"
               "missing_id,fen\n";
  for (int left = 1; left <= 76; ++left) {
    U missing[2]{}, first = rows;
    for (U i = 0; i < rows; ++i) {
      bool win = capture[i];
      if (offset[i] < offset[i + 1]) {
        win = i % 2;
        for (unsigned j = offset[i]; j < offset[i + 1]; ++j) {
          if (prev[edges[j]] != win) {
            win = !win;
            break;
          }
        }
      }
      if (win != (distance[i] > 0 && distance[i] <= unsigned(left)))
        throw std::runtime_error("reverse search disagrees");
      cur[i] = win;
      bool standard = i % 2 ? three[i] < 0 : three[i] > 0;
      if ((prev[i] && !win) || (win && !standard))
        throw std::runtime_error("inconsistent result");
      if (standard && !win) {
        missing[i % 2] += 4;
        first = std::min(first, i);
      }
    }
    if ((left == 76) != (first == rows))
      throw std::runtime_error("unexpected threshold");
    std::cout << left << "," << missing[0] << "," << missing[1] << ",";
    if (first == rows)
      std::cout << ",";
    else
      std::cout << first << "," << fen(decode(first));
    std::cout << "\n";
    prev.swap(cur);
  }
} catch (const std::exception &e) {
  std::cerr << e.what() << "\n";
  return 1;
}
