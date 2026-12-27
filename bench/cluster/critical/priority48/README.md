# Rescuing partial sibling groups in the tactical queue

A verified loss for a child’s side to move is sufficient to certify its parent as a win. The tactical mode in [close.cpp](../close.cpp) requires every open sibling to appear in the unregistered child list. Once one unresolved sibling has been registered, that rule can hide useful refutations. Also, [pull.sh](../pull.sh) caps the list before removing paths previously sent to workers.

This isolated selector keeps the complete-group tactical score. It skips tried paths before the final cap and deduplicates the output by exact FEN. Up to 48 of 384 slots go first to partial groups, one per parent. Their score uses the cascade depth for a hypothetical mover loss and the usual forced captures, material and path length. The wide-group filter uses the total number of open siblings. Forced-capture counts retain the incumbent occupied-destination heuristic, which misses en passant. The move generator still plays it legally.

## Reproduce from the repository root

```sh
bash bench/cluster/critical/priority48/test.sh
g++ -std=c++20 -O3 -I. bench/cluster/critical/priority48/rank.cpp -o /tmp/rank48
/tmp/rank48 private/latest.tsv private/children.tsv ../tried 384 48 >local
```

The last line illustrates the replacement for both selection lines inside a private pull round. Use a consistent snapshot and a newline-terminated history containing one path per line. Use an empty history file for a fresh run. The final arguments are the batch cap and partial-group cap. A nonempty short batch succeeds. An empty selection returns 4. Keep the pool, exact-FEN remapping, isolated lift and certificate replay unchanged. This experiment does not modify any live script.

## Frozen test on one Linux ARM CPU

* The two-rook fixture with one registered sibling produces no incumbent pick. The reserve selects the remaining move and the independent checker accepts the resulting three-node parent win.
* On 2,393 unique FENs from [unseen.tsv.gz](../unseen.tsv.gz) with no registered children, the first 384 rows match the incumbent byte for byte. Marking those paths as tried yields another 384 disjoint picks.
* The test then registers the first generated move per root as unresolved and restricts selection to the 42,405 remaining immediate edges. The incumbent emits zero rows by construction. The reserve selects 48 distinct FENs from distinct parents. Reversing the input edges gives identical output.
* Only after selection does the test extract matching single-move witnesses from [unseen-proofs.tsv.gz](../unseen-proofs.tsv.gz). Nine child certificates pass cold lift. All nine reconstructed parent wins pass standalone replay. Other picks remain unlabelled.

These are archived wins on an artificial frontier. The experiment establishes coverage, with no new 1.c4 result or measured speedup. The next comparison should use the same real mixed frontier, history, node budget and clock limit with reserves 0 and 48. Count distinct previously unresolved parent FENs independently verified per wall second, including ranking and replay time. Check how many full-group closures are displaced before deployment.
