# Recovering an opponent's candidate moves

`counter` reruns the pilot DFPN search for a given side. If the search
returns a zero in the opposing direction, it walks that tree to suggest
moves for the opponent. A slot limit alone gives no proposal. Even a
zero can depend on pruning, repetition or a table exit. **Only a completed
strategy accepted by both independent verifiers establishes a win.**

## Small control

Use the [pilot build](../build.sh) on Linux. Set `WDL` to an existing
nonempty antichess table directory. The loader requires it even though
this control makes zero probes. A directory with only the 784-byte
`KNvK.stbz` from the [example manifest](../example.sha256) sufficed.

```bash
p=bench/deterministic/week/recovery/strike/ten-g3/pilot
t=$(mktemp -d)
bash "$p/build.sh" "$t/bin"
bash "$p/counter/test.sh" "$t/bin" "$t/control"
```

The [test](test.sh) builds the extractor and recovers the short Black
win from [the pilot test](../test.sh). It targets White in both cases
with a four-piece exit threshold, `PILOT_PRUNE=6`, 4,096 slots, profile
14 and scale 0. Both plans contain the same full history. The finisher
and both Black verifiers confirm the following results.

| Start | White-target expansions | First Black move in recovered strategy | Checked states | Black choices | Height in plies |
|---|---:|---|---:|---:|---:|
| Before ...Kd5 | 128 | e6d5 | 15 | 7 | 14 |
| After ...Kd5 | 97 | f7f5 | 14 | 6 | 13 |

The test also requires an empty proposal and a nonzero exit for a
four-slot unresolved run and a successful search for Black at the
original position.

## Use on another history

```bash
bash "$p/counter/build.sh" "$t/bin" "$t/counter"
PILOT_SIDE=white PILOT_SIGN=-1 PILOT_PRUNE=6 \
    "$t/counter" "$key" 4 4096 14 0 >"$t/plan" 2>"$t/search"
```

Here `key` is the full UCI history prefixed by `x`. Arguments after it
are the exit piece count, slots, profile and scale. `PILOT_SIDE` is the
search target. `PILOT_SIGN=1` means that side moves first and `-1`
means its opponent does. On success, stdout gives one complete history
per proposed leaf, preserving incoming paths to repeated boards.
The first diagnostic row reports proof and disproof numbers, expansions,
used slots, reuse, table probes and known results.

Discard output on any error. For completion, switch the side **and**
reverse the sign. The example therefore uses `PILOT_SIDE=black` and
`PILOT_SIGN=1` with `finish`. Use the same full prefix and check every
result with `black/verify` and `black/verifybits` as in the test.
