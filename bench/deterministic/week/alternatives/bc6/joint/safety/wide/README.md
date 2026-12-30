# Replaying safety certificates with up to twelve men

These optional Linux checkers use the same byte stream, antichess rules,
history checks, move ordering and independent board representations as the
[compact replay tools](../compact/). They accept positions with at most
**twelve men at the root** and support larger state budgets. The ordinary
eight-man programs and their tests are unchanged.

A successful run certifies that the designated side **can avoid losing**.
Cycles are acceptable for that statement. No table or search engine is
consulted during replay. A successful policy alone cannot establish a win.

## Exact storage limits

* The mailbox queue needs ten bits per occupied square and eight bits for
  the turn and en passant. Twelve men consume all 128 bits. Every leading
  ten-bit unit is nonzero because a piece code is nonzero. The count guard
  executes before each shift, and the final byte of a literal board cannot
  equal the symmetry tag 255.
* The bitboard queue stores occupancy separately. The piece codes, turn
  and en passant consume at most 56 bits of the second word. The visited
  set uses the existing complete occupancy and type keys.
* A move never increases the count, including an antichess promotion to
  a king. Both queues reject a thirteen-man starting board.
* The default cap remains 10 million states. Set `POLICY_STATES` to a
  positive integer at most 768,000,000. Both programs preallocate about
  21.3 bytes per permitted state plus a queue of 16-byte entries. The
  upper cap is an allocation limit. It does not imply a run at that size
  or a guaranteed memory budget.

## Run on Linux

From this directory, with a C++23 compiler and new output names, run

```bash
bash test.sh wide-test
bash build.sh wide-tools
# For a particular black policy, set KEY to the full x-prefixed history.
export POLICY_STATES=50000000
wide-tools/bin/mail "$KEY" black <policy >mail.stats
wide-tools/bin/bits "$KEY" black <policy >bits.stats
cmp mail.stats bits.stats
```

Omit the final `black` argument on both commands for a White policy.
The test builds the two originals as independent controls. It exercises
a thirteen-man suffix and a twelve-man suffix of the same known policy,
compares the accepted counts with the originals, checks invalid move
bytes, truncation, trailing input, a side swap and state caps, then also
covers cycle handling and repetition in the incoming history through the
[shared endpoint regression](../../../../../recovery/strike/nxh3/kd8/test-endpoint.sh).
