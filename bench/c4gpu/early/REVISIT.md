# What should follow a failed material search?

Four GB10 workers retried unresolved positions in the 1.c4 search. Each attempt had the same 15 million node allocation per root. Elapsed time includes process startup, certificate writing and replay with lift.base. Each worker ran modes serially and used a fresh proof store for every attempt. Times below sum across machines.

## Switching strategies

We took the first 52 unresolved material256 paths on each worker, in frontier order. The source waves were A 283, B 319, C 307 and D 287.

| Retry | Worker seconds | Verified / 208 | Losses for mover |
|---|---:|---:|---:|
| material256 | 17.193 | 0 | 0 |
| material128 | 25.333 | 3 | 0 |
| material64 | 41.284 | 6 | 1 |
| counter128 | 30.838 | 16 | 7 |

The union covered 19 paths. At a fixed time budget counter128 returned 4.38 times the verified results per second of material128 in this sample. A mover loss gives the parent a winning move. The existing selector already avoids many same-mode retries, so the zero-result row is a control.

## Choosing candidates

We excluded the first 52 failures on each worker. Among remaining material256 failures we selected the 52 smallest values of min(proof number, disproof number) per worker, breaking ties by sorted input line. Estimates only prioritize search.

| Retry | Worker seconds | Verified / 208 | Losses for mover |
|---|---:|---:|---:|
| counter128 | 38.807 | 37 | 7 |
| counter256 | 23.968 | 33 | 6 |
| negamax256 | 21.743 | 25 | 2 |

The union covered 40 paths. Counter256 had the best observed throughput. Counter128 covered more positions. Different samples prevent attribution of the change between rounds to ranking alone. Of the 59 covered paths across both rounds, 47 matched a still-open path and exact FEN when imported. All 47 subsequently appeared solved in the live replay output. These are local subproofs. The outcome of 1.c4 remains unknown here.

## Using idle GPU time

The [overlap controller](overlap.sh) can now increase its auxiliary search by one 192-root chunk when the previous CPU replay lasted at least 3.4 seconds longer than the auxiliary job. It can drop a chunk if the GPU falls behind. The cap is 576 roots. Sequential launches bound the live CUDA allocation, and the controller checks available memory again before each launch. The original bands128 search remains in this lane because the retry experiment used a different population and a five times larger budget.

The first live 384-root round on each worker imported 149 checked certificates in aggregate. All four auxiliary batches finished before main replay. Import and bookkeeping still cost time. This observational check does not measure the effect of memory contention on main replay.

| Worker | Main replay ms | Auxiliary ms | Tail ms | Imported |
|---|---:|---:|---:|---:|
| A | 11107 | 6511 | 227 | 17 |
| B | 11982 | 6905 | 433 | 43 |
| C | 11503 | 6672 | 238 | 46 |
| D | 8636 | 6313 | 255 | 43 |

## Reproduction

Follow the [GB10 build instructions](LANES.md#reproduction) through the change into the build directory. For worker A and trial 1 run

```bash
source_dir="$p/revisit/A"
mkdir trial
cp "$source_dir/revisit1.tsv" trial/tasks
bash "$p/bench-revisit.sh" trial $(cut -d' ' -f1 "$source_dir/revisit1.timing")
```

Repeat in fresh directories for workers A through D and trials 1 and 2. Each [input directory](revisit/) includes the task list, initial path estimates in proof/disproof order, and per-mode signed outcomes for solved paths. Timing rows record mode, milliseconds, verified count, mover losses and summed proof cost in execution order. Scheduling can change near-budget results. The harness rejects contradictory solved verdicts. From the repository root run `bash bench/c4gpu/early/test-overlap.sh` for the overlap integration checks.
