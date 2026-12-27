#!/usr/bin/env bash
# Run here after copying the study sources to build/c4gpuearly.
set -euo pipefail
export TMPDIR=/dev/shm
cd "$(dirname "$0")"
repo=$(cd ../.. && pwd)
# Retain the project's CUDA kernel, verifier and node layout unchanged.
# This study uses a single, unsplit batch at a time and one trial per batch.
cat >record.inc <<'CPP'
          if (auto dir=std::getenv("PROOFS")) {
            auto file=std::string(dir)+"/"+keys.at(i)+".json";
            auto pendingFile=file+".partial";
            std::ofstream out(pendingFile);
            out << json.str() << std::endl;
            out.close();
            if(!out || std::rename(pendingFile.c_str(),file.c_str()) != 0)
              throw std::runtime_error("failed to write proof");
          }
CPP
cat >scores.inc <<'CPP'
      if(auto path=std::getenv("SCORES")) {
        std::vector<Node> startNodes(n);
        check(cudaMemcpy2D(startNodes.data(), sizeof(Node), tree,
                           size_t(budget)*sizeof(Node),sizeof(Node),n,
                           cudaMemcpyDeviceToHost));
        std::ofstream out(path);
        for(int i=0;i<n;i++)
          out << keys.at(i) << " " << startNodes[i].proof << " "
              << startNodes[i].disproof << " " << stats[i].expanded
              << " " << results[i] << '\n';
        out.close();
        if(!out) throw std::runtime_error("failed to write scores");
      }
CPP
cat >guard.inc <<'CPP'
#ifndef RESIDENT_CLUSTER
  check(cudaSetDeviceFlags(cudaDeviceScheduleBlockingSync));
#endif
  if(argc!=4 || std::string(argv[2])!="0")
    throw std::runtime_error("use one GPU policy, zero repeats");
  std::string arg=argv[3];
  auto base=arg.substr(0,arg.find_first_of("0123456789"));
  if(base!="material" && base!="negamax" && base!="bands" && base!="counter")
    throw std::runtime_error("only unsplit, non-sharing modes");
CPP
sed -e '/^int main(int argc, char \*\*argv)/r guard.inc' \
    -e '/std::string key, fen;/a\  std::vector<std::string> keys;' \
    -e '/pos.push_back(parse(fen))/a\    if(key.size()>216 || key.find_first_not_of("xabcdefgh12345678nbrqk")!=std::string::npos) throw std::runtime_error("bad path"); keys.push_back(key);' \
    -e '/results\[i\] = nodes\[root\].proof/r record.inc' \
    -e '/std::string outcomes;/r scores.inc' "$repo/tests/batch.cu" >batch.cu
for phrase in 'keys.push_back' 'startNodes.data' 'cudaDeviceScheduleBlockingSync' 'failed to write proof';do
  grep -q "$phrase" batch.cu
done
if [[ ${GENERATE_ONLY:-0} == 1 ]]; then exit 0; fi
"${NVCC:-/usr/local/cuda/bin/nvcc}" -std=c++20 -I"$repo/tests" -arch="${ARCH:-sm_121}" -O3 \
  -DBATCH_PROOF_CAP=131072 -Xcompiler=-mcpu=native,-fopenmp batch.cu -o search.new
mv search.new search
g++ -std=c++20 -O2 -I"$repo" lift.cpp -o lift.new
mv lift.new lift
g++ -std=c++20 -O2 "$repo/bench/frontier/expand.cpp" -o expand
g++ -std=c++20 -O2 "$repo/tests/replay.cpp" -o replay
