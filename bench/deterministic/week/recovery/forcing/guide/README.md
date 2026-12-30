# From a table lookup to a self-contained endgame proof

The [7...Qxd2 proof](../../pawn/kd2/) needs a White win with five pieces after 22.Ra7 in the 8...h5 line. A local table probe reported a loss for Black, the side to move. The search here produces the actual White choices. Each independent CPU checker can replay them without the tables. The [record](sign) has 107,410 unique positions, 65,982 White moves, 138,690,007,129 visits when unfolded and 103 plies to the longest terminal. This is one solution. The large visit count reflects repeated use of shared positions.

[guide.cpp](guide.cpp) tries moves that make the opponent capture. It then considers distance to a pawn move or capture from [Syzygy](https://github.com/niklasf/shakmaty-syzygy), and can search for a bounded route to one of these moves when distances are unavailable. After each choice it descends into every legal reply. The solver stores moves at first visits and rejects active cycles. A missing table, failed extraction, draw risk or exhausted budget gives no certificate. This guidance is incomplete. Choosing a different winning move can matter even with perfect win/loss hints. Only a complete replay on the original history counts. The generator supports both colors and up to six pieces.

## Reproduce the search on Linux

Use the [week build](../../../README.md), the White [verification tools](../../pawn/nh4/) and a recent Rust toolchain. To verify an existing result without network access use the [parent proof](../../pawn/kd2/) directly.

```sh
p=bench/deterministic/week/recovery/forcing/guide
w=$PWD/build/cluster-bin
b=$PWD/build/white-dag
bash "$p/../../pawn/nh4/build.sh" "$w" "$b"
bash "$p/build.sh" build/guided
bash "$p/fetch.sh" build/guide-tables
bash "$p/test.sh" build/guided/guide "$b" build/guide-tables build/guide-check
```

Use new output paths. The optional [download script](fetch.sh) retrieves 45 files from the [Lichess antichess tables](https://tablebase.lichess.ovh/tables/antichess/) for local use and validates the [hashes](tables.sha256). The proof generator only needs the tables it consults below the root. There is no requirement to probe the five-piece root when enumerating every Black move. No third-party table data is included.

The test uses only that subset and checks the resulting move stream against the archived certificate. It also checks that a one-step budget cannot leave a partial certificate. The stats fields are full history, stream present, budget units spent, plan table entries, states reached, moves emitted and generation microseconds. One fresh run on a shared GB10 took 2,051,061 microseconds for generation alone with 422,035 budget units. The same binary with the broader research tables also produced Black strategies for all 14 histories in [endkeys](../../../bridge/endings/endkeys), checked by both Black verifiers.
