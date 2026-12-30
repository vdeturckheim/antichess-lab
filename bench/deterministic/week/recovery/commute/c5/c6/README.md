# Sacrificing a knight and both queenside pawns

The [16...Ra3 comparison](../README.md) left two replies open after
17.Nxa3. Against **17...c6**, White can avoid defeat with **18.Nb5**
cxb5 **19.c6** Nxc6 **20.b4** Nxb4 **21.Rh6**. Both independent
checkers cover every opposing move from 17...c6 on the 6...Qxd7 history.
They agree on 8,642,412 states, 5,722,568 White choices, 23,597,900 Black
moves and 115,753 terminal states.

This combines with the nine White wins to exclude ten of eleven replies
as Black winning continuations. **17...Nc8 remains open**. Cycles in the
policy are allowed. It proves neither a White win nor an exact draw.

## Replay without tablebases

From the repository root on Linux, build both checkers and replay the
compressed policy. Only the proposal stage used tablebase hints.

```bash
week=bench/deterministic/week
p=$week/recovery/commute/c5/c6
pilot=$week/recovery/strike/ten-g3/pilot
t=$(mktemp -d)
(cd "$p" && sha256sum -c SHA256SUMS)
bash "$pilot/build-policy.sh" "$t/policy"
bash "$p/replay.sh" "$t/policy" "$t/check"
```

## Repeating the search

The pilot started three pairs of moves deeper than the final verifier.
Stopping at five pieces gave a candidate for a White win with 21.Nf3.
Expanding its assumed exits exhausted a 36.5 million step budget. We
switched to a safety search down to four pieces. Its 21.Rh6 plan was
ready in 2.14 s. The proposal generator took 77.41 s to replace all
assumptions with White choices. These are wall times on a shared GB10.
See [searches](search.tsv) and [completion costs](stages.tsv).

With WDL pointing to available antichess tables, try the following
commands. Results can vary with the available files. For just the
proposal stage use `gzip -dc "$p/seed.gz" >"$t/seed"` in place of
the pilot invocation. Both checkers still start at the 17...c6 history.

```bash
PILOT_CACHE=1 bash "$pilot/build.sh" "$t/tools"
export PILOT_SIDE=white PILOT_SIGN=1 PILOT_PRUNE=6 WDL_PIECES=6
k=$(cat "$p/history")
"$t/tools/policy-seed" "${k}a3b5c6b5c5c6e7c6b2b4c6b4" 4 24500000 14 2 >"$t/seed"
"$t/policy/propose" "$k" "$t/seed" 19800000 12 /dev/null >"$t/new"
for engine in bits mail; do "$t/policy/$engine" "$k" <"$t/new"; done
```

In the tables, cw2 began at 17...c6. Its c65high completion stopped at
16 million steps. cw3 and cw4 started at 20...Nxb4. Both cw3f (16
million) and cw3big (36.5 million) attempted to complete cw3 as a win.
c6safe used the same cw3 plan as hints for a non-loss and ran out of
safe candidates. The checked result uses safe21 and c6safe4.
