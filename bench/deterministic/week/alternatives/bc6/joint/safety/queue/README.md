# An indexed queue for safety proposals

The [flat proposer](../) stores a complete 16-byte position each time
a newly discovered board enters the queue. For ordinary positions
the table already contains that data. This optional variant saves the
table slot in four bytes. The table is allocated once, its keys
are immutable, and a slot stays live throughout the traversal.

There is one important exception. Small symmetric boards can share
a canonical key, while the policy byte indexes moves sorted on the
actual board. Using the canonical orientation to read a byte could
change the chosen move. The [queue](queue.inc) stores a sentinel
and saves that literal board in a second FIFO. Each sentinel consumes
one board from that FIFO in order.

This variant also sizes the table to `cap + floor(cap/5)` slots and
uses the high half of a 64-by-64-bit product to map the hash into
this range. Collisions still require exact identity checks. The
full-key comparison and 16-byte slot come from [flat.inc](../flat.inc).
The generator accepts 16 through 600,000,000 states and roots with
at most eight pieces. This upper bound is an input guard. A large
request will need sufficient memory for the table and both queues.

## Matched experiment

Run with GCC on Linux and the same [table subset](../tables.sha256)
as the earlier experiment. A generated file can be replayed separately
with the unchanged [policy checkers](../README.md). A budget exit,
partial stream or seed plan does not establish an outcome.

```sh
week=$PWD/bench/deterministic/week
d=$week/alternatives/bc6/joint/safety
bash "$week/recovery/strike/ten-g3/pilot/build-policy.sh" policy
bash "$d/build.sh" policy flat
bash "$d/queue/build.sh" policy indexed
export WDL=/path/to/tables
bash "$d/queue/test.sh" flat indexed fresh-tests
bash "$d/queue/compare.sh" flat indexed fresh-indexed
```

The short test stops both implementations at the same 1,440,000-state
budget. They must return identical traversal logs and identical
nonempty prefixes of the checked stream. On the test machine this
covered 830,506 policy bytes. The indexed binary must also reject
an invalid move index, oversized input board and out-of-range caps.

The [measured trials](times.tsv) use one low-priority CPU thread on
a shared ARM64 GB10. Both variants reconstruct the same 4,613,315
bytes of the verified Black policy, then complete it with a cap of
10,900,000 states. Both outputs in each pair must agree with the
entire checked stream and have identical traversal logs. The
measurements exclude initial seed search and proof verification.

Peak RSS dropped from 310 MiB to 255 MiB, **17.7% lower**, while
the means for two trials each were 30.13 s for flat and 31.10 s
for indexed. The indexed approach reduced memory in this experiment
and showed no speedup. Both table sizing and the queue changed, so
the savings cannot be attributed entirely to the queue. The earlier
table allocated 16,777,216 slots versus 13,080,000 here.
