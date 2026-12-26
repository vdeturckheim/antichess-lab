# GPU screening below 13...fxe6 and 14...a4

This experiment sends every legal position six plies below each input to an independent CUDA proof-number worker. Each worker receives 16,384 node slots. When the GPU reports a win or loss, it extracts the strategy into mapped host memory. The CPU replays it with a separate array-board move generator and the actual incoming halfmove clock. The FEN inputs, including their clocks, refer to the [5...Qxa2 investigation](../../../proving-c4/qxa2/).

| White to move | Paths screened | Local outcomes replayed | Unresolved paths selected | Distinct FENs queued |
|---|---:|---:|---:|---:|
| [14](14.tsv) | 598,918 | 298,364 | 27,635 | 16,087 |
| [15](15.tsv) | 826,089 | 475,388 | 52,974 | 27,055 |

These are search priorities. The local replays start with no ancestor history other than the FEN clock. The queue builder prunes alternatives at positions with an apparent winning move. It merges identical FENs only for scheduling. It cannot certify a parent because a repetition could cross the boundary. Every published root still needs a separate replay of the complete strategy.

## Reproduce on a GB10

From the repository root with CUDA, OpenMP and a C++23 host compiler, run

```sh
NVCC=/usr/local/cuda/bin/nvcc bash bench/c4gpu/front/build.sh
bash bench/c4gpu/front/test.sh
```

The [first](14.csv) and [second](15.csv) logs list cumulative paths, replayed outcomes, rejections for draw risk and elapsed seconds. The timer begins after buffer allocation. Other jobs shared the machine. Timings here cannot establish a CPU versus CUDA speedup.

For another run, pipe a tab-separated key and full FEN into build/front/sweep with arguments for depth, slots per path and batch size. The output gives path, winning color and replayed node count. Supply the original single-row root file and depth to build/front/refine and pipe in that output. The resulting queue is suitable for another sweep. Keys append UCI moves including promotion suffixes.
