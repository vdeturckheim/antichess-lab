# Joining a White strategy against 25...h5

**White wins in this line after 25.axb8=K h5.** White can play **26.g4 hxg4 27.h3 gxh3 28.Rxh3**. The two Black captures are compulsory. The assembled strategy covers every legal Black reply to the rook recapture. Both checkers accepted the [full history](sign) from 25...h5. This resolves one defense to this promotion. It leaves other moves and the opening result outside this certificate.

```text
After 25...h5            After 28.Rxh3            After 28...Kg6

8  . K . . . . . .       8  . K . . . . . .       8  . K . . . . . .
7  . . . . . k . .       7  . . . . . k . .       7  . . . . . . . .
6  . . . . . . . .       6  . . . . . . . .       6  . . . . . . k .
5  . . . . p . p p       5  . . . . p . p .       5  . . . . p . p .
4  . N . . . . . .       4  . N . . . . . .       4  . N . . . . . .
3  . . . . P . P .       3  . . . . P . . R       3  . . . . P . . R
2  . . . . . . . P       2  . . . . . . . .       2  . . . . . . . .
1  . . . . . . N R       1  . . . . . . N .       1  . . . . . . N .
   a b c d e f g h          a b c d e f g h          a b c d e f g h
```

## How the ten replies fit together

Four direct certificates cover **28...e4, ...Ke6, ...Ke7 and ...Ke8**. Five later strategies cover [Kf6](../kf6/reunion), [Kf8](../kf8), [Kg8](../kg8), [Kg7](../kg7) and [g4](../g4). The tenth is the [Kg6 certificate](../kg6/rh7/finite). The assembled proof is fully determined by these archives and the move ordering in the [native join](join.cpp).

The [complete traversal](complete.txt) imported 102,623,071 states across ten overlapping strategies. The union contains 40,012,892 distinct boards. The final strategy reaches **38,317,136 states** and prescribes **23,274,162 White choices**. Its longest continuation has **258 plies**. The [timing measurements](timing.tsv) include two independent checks of the Kg6 input and of the final result. Total time was 145.73 seconds on one GB10 CPU under shared load. The total includes compilation, reading the inputs, assembly and those checks. It excludes earlier searches, creation of the Kg6 input, and building the preexisting White checkers. The total row already includes the four verifier rows.

## Reproduce the result offline

Run from the repository root on Linux with Bash, zstd, C++23 and the usual week build dependencies. The assembly needs no GPU, endgame files or network. All output directories must be new.

```bash
w=bench/deterministic/week
d=$w/alternatives/bc6/overlap/ne7/king/h5/assemble
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/week"
bash "$w/recovery/pawn/nh4/build.sh" "$t/week" "$t/white"
export WHITE_DAG_BIN=$t/white
bash "$w/bridge/forward/build.sh" "$t/forward"
export WHITE_FORWARD_BIN=$t/forward/verifybits
bash "$d/../kg6/rh7/finite/replay.sh" "$t/white" "$t/kg6"
bash "$d/assemble.sh" "$t/week" "$t/final" "$t/kg6/final"
cmp "$d/sign" "$t/final/joined/sign"
cmp "$d/complete.txt" "$t/final/report"
(cd "$t/final/joined" && sha256sum -c -) <"$d/complete.sha256"
```

The third argument to `assemble.sh` must contain `1.dag` and a one-line `sign` for the canonical 28...Kg6 history. Its six tab-separated fields give the full UCI history, the sign for the side to move, unfolded visits, distinct states, decisions and height. Both the array verifier and the independent bitboard verifier must accept the supplied strategy. They then replay the entire result from 25...h5. The script releases `joined/1.dag` and `joined/sign` only after the resulting statistics agree. The forward bitboard checker is optional. Unset `WHITE_FORWARD_BIN` to use the original bitboard verifier.

## Check that the tenth reply matters

```bash
bash "$d/assemble.sh" "$t/week" "$t/partial"
cmp "$t/partial/report" "$d/partial.txt"
(cd "$t/partial" && sha256sum -c -) <"$d/partial.sha256"
bash "$d/negative.sh" "$t/week" "$t/rejection"
```

With only the first nine inputs, the [partial traversal](partial.txt) reaches 35,386,581 states after 28.Rxh3. The **28...Kg6** board is absent even from the union of all nine strategies. The partial stream has a literal question mark at this gap and cannot serve as a certificate. Its [timing file](partial.time) records wall seconds, user seconds, maximum resident KiB and exit code. The rejection test substitutes a proof of ...e4 for ...Kg6 and then changes its label. Both attempts must fail.

The helper reuses the [rank codec](../../../../../../../recovery/strike/ten-g3/pilot/ranks.cpp) and retains exact board keys. Each source gets a fresh traversal marker. When two White choices both win on one board, the join favors the lower remaining height, then the lexicographically earlier UCI move. It rejects active-stack revisits, missing moves, unexpected en passant rights after 28.Rxh3, invalid terminals, excessive quiet clocks, count overflow and trailing input. Full-history checks apply separately to the merged strategy.

## Ten defenses still open after promotion

The [remaining replies](../kg6/rh7/remaining) exclude ...Ke6 and ...h5. Each received a fresh 26.3 million slot pilot search for a White win, split round-robin over four GB10s, with one worker per host. **None yielded a usable plan.** The [ten trials](remaining.tsv) expanded 226,778,190 nodes in 101.37 user CPU seconds combined. These are planning costs only. They neither refute the promotion nor establish any draws.

The columns record worker, Black move, root proof and disproof numbers, expansions, used slots, reuses, probes, hits, wall seconds, user seconds, peak KiB and exit status. For a fresh attempt build the [pilot](../../../../../../../recovery/strike/ten-g3/pilot/), provide local table paths and start from the complete history just before ...h5. The sample below tests ...e4. A different table collection can change the result.

```bash
bash "$w/recovery/strike/ten-g3/pilot/build.sh" "$t/pilot"
export WDL=/path/to/antichess/tables PILOT_SIGN=1 PILOT_SIDE=white
export WDL_PIECES=4 PILOT_PRUNE=6 PILOT_RESET_DEPTH=22 PILOT_PATH_LIMIT=511 PILOT_DEFER_MISSING=1
k=$(cat "$d/../root")
"$t/pilot/pilot" "${k%h7h5}e5e4" 4 26300000 13 4 >"$t/e4.plan"
```
