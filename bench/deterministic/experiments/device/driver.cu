// Appended to the production batch kernels by build.sh.
static_assert(sizeof(Node) == 20);
template <class T> T *allocate(size_t count) {
  T *ptr;
  check(cudaMalloc(&ptr, count * sizeof(T)));
  return ptr;
}

int run(unsigned budget, const std::string &order, const std::string &mode) {
  std::vector<Position> pos;
  std::vector<Board> boards;
  std::vector<int> clocks;
  std::vector<std::string> keys;
  std::string key, fen;
  while (std::cin >> key && std::getline(std::cin, fen)) {
    keys.push_back(key);
    pos.push_back(parse(fen));
    boards.emplace_back(pos.back());
    std::istringstream fields(fen);
    int clock;
    if (!(fields >> key >> key >> key >> key >> clock))
      throw std::runtime_error("missing clock");
    clocks.push_back(clock);
  }
  const size_t n = boards.size(), total = n * budget;
  if (!n || !budget || n > 192 || total > 30000000)
    throw std::runtime_error("outside bounded arena");
  check(cudaSetDeviceFlags(cudaDeviceScheduleBlockingSync));
  auto input = allocate<Board>(n);
  auto lookup = allocate<Tables>(1);
  auto states = allocate<State>(n);
  auto tree = allocate<Node>(total);
  auto pending = allocate<unsigned>(total);
  auto sizes = allocate<unsigned>(n);
  auto packed = allocate<Node>(n * cap);
  check(cudaMemcpy(input, boards.data(), n * sizeof(Board), cudaMemcpyHostToDevice));
  check(cudaMemcpy(lookup, &tables, sizeof(Tables), cudaMemcpyHostToDevice));
  cudaEvent_t begin, end;
  check(cudaEventCreate(&begin));
  check(cudaEventCreate(&end));
  std::vector<unsigned> counts(n);
  std::vector<State> stats(n);
  std::vector<Node> proof(cap);
  int iteration = 0;
  for (char variant : order) {
    const bool memo = variant == 'B';
    if (!memo && variant != 'A') throw std::runtime_error("unknown variant");
    check(cudaMemset(states, 0, n * sizeof(State)));
    check(cudaEventRecord(begin));
    auto launch = [&]<Backend P>() {
      if (memo)
        batch<P,-1><<<n,128>>>(input, states, tree, pending, lookup, budget, nullptr, 1, 0);
      else
        batch<P,0><<<n,128>>>(input, states, tree, pending, lookup, budget, nullptr, 1, 0);
    };
    if (mode == "negamax") launch.template operator()<Backend::negamax>();
    else if (mode == "material") launch.template operator()<Backend::material>();
    else if (mode == "bands") launch.template operator()<Backend::bands>();
    else if (mode == "counter") launch.template operator()<Backend::counter>();
    else throw std::runtime_error("unknown policy");
    check(cudaGetLastError());
    check(cudaEventRecord(end));
    packStrategy<<<n,128>>>(tree, packed, cap, sizes, budget);
    check(cudaGetLastError());
    check(cudaMemcpy(counts.data(), sizes, n * sizeof(unsigned), cudaMemcpyDeviceToHost));
    check(cudaMemcpy(stats.data(), states, n * sizeof(State), cudaMemcpyDeviceToHost));
    float ms;
    check(cudaEventElapsedTime(&ms, begin, end));
    unsigned long long explored = 0, checked = 0;
    std::string outcomes(n, '.');
    unsigned verified = 0, draw = 0, excess = 0;
    std::ofstream file("proof-" + std::to_string(iteration) + ".tsv");
    for (unsigned i = 0; i < n; ++i) {
      explored += stats[i].expanded;
      if (!counts[i]) continue;
      if (counts[i] > cap) { ++excess; continue; }
      check(cudaMemcpy(proof.data(), packed + i * cap, counts[i] * sizeof(Node), cudaMemcpyDeviceToHost));
      Verifier verifier{{proof.data(), counts[i]}};
      std::ostringstream certificate;
      try {
        verifier.check(0, pos[i], clocks[i], certificate);
      } catch (const DrawRisk &) { ++draw; continue; }
      if (!(file << keys[i] << '\t' << certificate.view() << '\n'))
        throw std::runtime_error("write proof");
      outcomes[i] = proof[0].proof ? '-' : '+';
      ++verified;
      checked += verifier.checked;
    }
    file.close();
    if (!file) throw std::runtime_error("write proof");
    std::cout << mode << ',' << budget << ',' << n << ',' << iteration++ << ',' << variant
              << ',' << ms << ',' << explored << ',' << verified << ',' << checked << ','
              << draw << ',' << excess << ',' << outcomes << std::endl;
  }
  return 0;
}
} // namespace anti

int main(int argc, char **argv) {
  return argc != 4 ? 2 : anti::run(std::stoul(argv[1]), argv[2], argv[3]);
}
