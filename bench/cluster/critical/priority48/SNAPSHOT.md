# Stable Kd8 queue inputs

The graph writer rebuilds trees-joined/status.tsv and trees-joined/todo.tsv in place, then copies status.tsv to latest.tsv. The independent RDMA queue reads latest.tsv and todo.tsv at different times. A read overlapping a rewrite can see an incomplete final field. Even a complete last line can be a prefix of the file.

## Impact

[Rank logs](notices.csv) cover rounds 221–271 inclusive, 51 rounds on each of four machines. All 204 rank invocations finished with status zero. Forty-three incomplete-row notices occurred across 30 invocations, sometimes more than once per invocation. Of those 30, seven returned fewer than 384 local picks. The other 23 filled the cap. The 30 returned 9,441 of 11,520 possible picks. Among the 174 invocations without that notice, eight were also short, with 64,653 of 66,816 slots filled overall.

These are local selection counts before cross-worker deduplication. Underfill can also reflect candidate scarcity, input mismatches or a selector time limit. These observations cannot assign every missing slot to the race. Checked rows are counts of candidate certificates before final opening replay.

## Guard

[stable.cpp](stable.cpp) assumes the single graph writer and final copy operation described above. It checks file size agreement and requires latest.tsv to be strictly newer than both writer outputs. After checking final newlines, it copies only latest.tsv and todo.tsv into sealed anonymous Linux files, then checks device, inode, nanosecond timestamps and sizes again. The original selectors reopen these sealed files through /proc/self/fd. The run's own history remains a single-writer input. A race aborts that attempt and permits a bounded retry. The graph, transport and proof verifier are unchanged.

The copied pair costs roughly 0.9–1.1 GB of transient RAM per rank on the sampled graphs, capped at 2 GiB. No additional journal copies are made. The initial 2.2 s polling window missed both attempts on worker B in round 273. That worker fell back to one seed. The revised polling window is 8 s. The existing 12 s outer timeout caps each selector invocation including polling and allows a second attempt. Require high-resolution filesystem timestamps. Do not use this wrapper with a writer that preserves timestamps or changes publication order. If changing the writer, a generation-specific directory published atomically and pinned by the reader would avoid even the temporary copies. Separate renames of the two files would still permit a mixed-generation read.

In one paired B trial on an unchanged input (including the latest sibling selector), the guarded command took 5.89 seconds and the direct command 6.66 seconds. Both returned the same 384 rows byte for byte. This single measurement checks compatibility with the existing timeout. No speedup is inferred.

## Reproduce

From the repository root on Linux, use a scratch copy of the installed rank48 as rank48.inner alongside its existing helpers. Run the guard in place of rank48 only in the Kd8 queue. The parent of the todo input must contain status.tsv. Both interfaces take the same five arguments.

```bash
p=bench/cluster/critical/priority48
bash "$p/test-stable.sh"
c++ -std=c++20 -O3 "$p/stable.cpp" -o "$SCRATCH/rank48"
awk -v first=221 -v last=271 -v worker=A -f "$p/notice-audit.awk" "$LOG"
```

The regression test checks that a graph rewrite during selection leaves both input files unchanged for the child selector, rejects writes to the sealed descriptors, waits for a delayed publication, and refuses an unterminated last row.
