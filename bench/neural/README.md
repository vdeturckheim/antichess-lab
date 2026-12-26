# A small antichess outcome predictor

[Results and limitations](../../papers/neural.md) · [Metrics](metrics.csv) · [Calibration](calibration.csv) · [Timing log](timing.log)

The [model](model.txt) returns win, draw and loss estimates for the **side to move**. It was trained on three- and four-piece boards. Use its estimates to order a search. Never use them to eliminate legal moves, set proof values or certify an outcome.

## Inference

Include [oracle.hpp](oracle.hpp) from C++23. No Rust runtime, CUDA or table files are needed at inference. Load the 27,482-byte text model once and share the read-only instance.

```cpp
#include "bench/neural/oracle.hpp"
#include "src/fen.hpp"
#include <iostream>

int main() {
    anti::Oracle model("bench/neural/model.txt");
    auto p = anti::parse("8/8/8/1p6/8/2N5/P7/8 w - - 0 1");
    auto y = model.predict(p);
    std::cout << y.win << ' ' << y.draw << ' ' << y.loss << '\n';
}
```

The overload taking an `anti::Board` skips board conversion. After making a candidate move the predicted player is the opponent. For example, a large loss probability for that player may make the move promising. For terminal positions use the rules directly. The model has no representation of the draw clock or repetition history.

## Reproduce

Run from the repository root on Linux with Bash, GNU coreutils, curl, a C++23 compiler and Rust with Cargo. The run used GCC 13.3 and Rust 1.97 on GB10 ARM64. Set `ARCH_FLAGS=-march=native` on x86.

```sh
bash bench/neural/run.sh
EXTRA=1 bash bench/neural/run.sh
```

The first command trains and evaluates the fixed three-, four- and five-piece panels. The second includes the six-piece test. Either writes under `build/neural-pilot/` unless you set an absolute `OUT`. Add `KEEP_SAMPLE=1` to retain the generated rows as `sample.tsv` for local search experiments. By default they are temporary. Each row contains split ID, label (0 win, 1 draw, 2 loss), material and FEN, separated by tabs. Split 0 is for training. Splits 1 through 4 test three through six pieces respectively.

The script uses `ANTICHESS_TABLES` as a flat cache if set or creates one in the output directory. It fetches missing files from the [Lichess antichess collection](https://tablebase.lichess.ovh/tables/antichess/). The [base manifest](SHA256SUMS) checks 816 files totaling 760,563,264 bytes. The [optional manifest](six.sha256) adds 61 files totaling 1,572,220,880 bytes including capture dependencies. Only pinned files are exposed to Shakmaty. No table files or labeled training rows are redistributed.

The [Rust sampler](sample.rs) reads manifests in order. The [CPU trainer](train.cpp) fits both networks from scratch and verifies that reloading the saved weights leaves predictions unchanged. The [audit](audit.cpp) checks unique FENs, material separation, probability sums and symmetry under color exchange plus rank reversal. The reference model SHA-256 is `9c48c860d34145062f9fde7ef9186ca4389a543885cb2a699412b51e988399a8`. Different compilers, standard libraries or floating point settings may change the weights.
