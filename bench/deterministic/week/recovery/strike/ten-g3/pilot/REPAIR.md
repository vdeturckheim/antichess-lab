# Repairing a large proposed strategy

A single move can send a large proof through a long stretch with no pawn move or capture. The replay programs reject a nonterminal path at 99 quiet plies. A failed proposal can still tell us which decision to change. The tools below never award a win. A claim requires both independent verifiers on the complete, original history.

Build with [build.sh](build.sh) as in the [pilot instructions](README.md). The following test uses the included 72,463-state fixture. After compilation it is offline.

```bash
week=bench/deterministic/week
p=$week/recovery/strike/ten-g3/pilot
t=$(mktemp -d)
bash "$p/build.sh" "$t/bin"
bash "$p/test-splice.sh" "$t/bin" "$t/check"
```

## Inspect a failed traversal

```bash
export PILOT_SIDE=black PILOT_SIGN=-1
"$t/bin/risk" "$key" plan failed.dag 99 100000 >risk.tsv
```

Set `PILOT_SIDE` to the proposed winner. A negative sign starts with the opponent to move. The plan fixes the original pilot's choices. The stream follows the move-only DAG convention with an optional line containing just `?` for a missing decision. Input must be consumed exactly. The arguments after the stream set the maximum quiet suffix and the row limit. Exceeding the row limit fails, so discard partial output.

Each row is one distinct risky position, reached via its first traversal history. It lists history, side to move (0 for White), piece count, maximum suffix length, number of legal moves, risky immediate children in the strategy, origin of the decision and the selected move if any. A suffix stops at the first reset or terminal. The value 254 indicates an unresolved choice reachable before a reset. A reset clears the local clock but a later violation still marks all ancestors. This diagnostic does not apply the opening's clock, check prefix repetition or certify safety. A lower threshold can expose a narrow margin in an otherwise valid strategy.

## Change the strategy

Select an earlier position on a risky path, generate an alternative, and verify that replacement separately. For example, the replacement can change a pilot decision that normal [resume](RESUME.md) deliberately keeps fixed.

```bash
"$t/bin/splice" "$key" failed.dag "$branch" replacement.dag "$t/result"
printf '%s\t1\n' "$key" >"$t/result/manifest"
for v in verify verifybits;do
    "$t/bin/$PILOT_SIDE/$v" "$t/result" <"$t/result/manifest" >"$t/$v.tsv"
done
cmp "$t/verify.tsv" "$t/verifybits.tsv"
awk -v k="$key" -v s="$PILOT_SIGN" '$1!=k || $2!=s || NF!=6 {exit 1}END{if(NR!=1)exit 1}' "$t/verify.tsv"
```

The cut history must extend or equal the original key and reach a board present in the old stream. The replacement must contain no holes. Its decisions take precedence **on every visit to each shared board**. The writer starts from the original position and traverses the resulting strategy afresh, omitting unreachable nodes. It rejects active cycles, illegal inputs and missing decisions. A remaining quiet suffix above 99 yields `unfinished` and exit 3. A candidate named `1.dag` still needs the two full replays above. Output counts are original states, replacement states, resulting states, choices and a suffix risk flag.

For a small parent that needs a large independently verified subproof, build the optional Black template writer below. It emits `unfinished` with a single `?` line for each missing Black choice. It fails on cycles, wrong terminals or other unsupported gaps. Supply this stream to splice with the larger subproof as the replacement. The ordinary join program retains its original behavior.

```bash
g++ -std=c++23 -O3 -DJOIN_TEMPLATE -I. "$week/bridge/join.cpp" -o "$t/template"
JOIN_SELECT=1 "$t/template" "$key" active support "$t/base" >"$t/gaps"
```

## Archive just the move indices

```bash
set -o pipefail
g++ -std=c++23 -O3 -I. "$p/ranks.cpp" -o "$t/ranks"
"$t/ranks" encode "$PILOT_SIDE" "$key" <"$t/result/1.dag" |zstd -q -12 -c >"$t/choices.zst"
zstd -qdc "$t/choices.zst" |"$t/ranks" decode "$PILOT_SIDE" "$key" |cmp - "$t/result/1.dag"
```

A first visit to a decision by the designated side uses one unsigned byte for the zero-based index in lexicographic UCI order. Single legal moves consume no bytes. An index above 255 fails explicitly. The opponent visits all legal moves in UCI order. The exact board identity includes the player and en passant square. Revisited boards use no bytes. The codec reports distinct states, total decisions and forced decisions to standard error. Store the starting history, side and decoded digest separately. The two proof verifiers always operate on the expanded UCI stream.
