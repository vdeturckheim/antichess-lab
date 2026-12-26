# Working with Antichess Lab

Start with the [research questions](papers/) or the [experiment index](bench/). Commands below assume a Linux shell at the repository root. The Rust atlas and the C++ solver build independently. CUDA is optional for the checks on this page.

## Check an existing result

| Goal | Command | What to expect |
|---|---|---|
| Verify White strategies after 1.c4 | `bash bench/c4root/check.sh` | Four first replies in the archived sample |
| Test proposed refutation 1...b5 2.cxb5 d6 | `bash bench/c4root/check-d6.sh` | A line for each legal White reply, including the gaps |
| Reproduce a small ending and replay a larger one | `bash bench/c4root/rook.sh` | Seven checked strategies |
| Reconstruct the 6.Rxa2 branch | `bash bench/swiss/verify.sh` | 27 White strategies and one open defense |

The first two scripts compile temporary checkers using C++23. They read existing certificates without rerunning proof search. The third script writes scratch files under `build/c4root`. Use a separate checkout for a full experiment while another search is running.

## Build and test changes

For the endgame atlas use `cargo test --release`. For the native search engine use CMake 3.22 or later, a C++23 compiler and Bash.

```sh
cmake -S . -B build/check -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTING=ON
cmake --build build/check --parallel 4
ctest --test-dir build/check --output-on-failure
```

For GPU work use a separate build directory and configure with `-DENABLE_CUDA=ON`. Check the target architecture and memory requirements in the relevant study before starting a large run.

## Add an experiment

1. Choose a descriptive directory under `bench/`. Put the question, inputs, hardware, exact command, expected output and limits in its README. Add a link in the [index](bench/).
2. Store temporary tables, compiled tools and interrupted runs under `build/`. Keep portable inputs, compact proofs, raw measurements and a replay command with the experiment. Record which results were selected and how trials were deduplicated.
3. State the winning side, side to move, position, move history assumptions and clock convention. A forced win requires a strategy against all legal defenses. An exhausted budget leaves an unknown result. A draw requires evidence for both sides.
4. Verify the exported artifact independently. Test an intentionally broken certificate when changing a checker. If using transpositions, replay the proof from each claimed position with its own en passant rights and clock.
5. Report wall time, summed worker time, unique positions and expanded nodes separately. Include unsuccessful attempts. Explain whether timing covers serialization, replay and device transfers.
6. Link a new paper from [papers](papers/) when there is enough evidence to explain a finding. Cite earlier work and distinguish a reproduction from a claim of priority.

Keep private machine details, credentials and data without redistribution rights out of public artifacts.
