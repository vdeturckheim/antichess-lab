# Black can avoid losing after 11...Kd8 12.e4

The certificate starts from standard antichess after 1.c4 b5 2.cxb5 e6 3.Nc3 d5 4.Nxd5 Qxd5 5.Qc2 Qxd2 6.Kxd2 Ne7 7.Qxc7 Nbd7 8.Qxa7 Rxa7 9.b4 Rxa2 10.Rxa2 Ba6 11.bxa6 Kd8 12.e4.

**12...Nc5 rules out a forced White win**, conditional on the specified WDL tablebases. The `black` bound in `results.csv` denotes Black nonloss. This one-sided certificate leaves open whether Black can force a win and says nothing about the other White moves after 11...Kd8.

## The defense

After 12...Nc5 13.bxc5 Nf5 14.exf5 Bxc5 15.fxe6 Bxf2 16.exf7 Bxg1 17.Rxg1 Rg8 each White move through 17.Rxg1 is forced. White then has five legal captures on g8. The replay includes promotions to queen, rook, bishop, knight and king.

After 18.fxg8=N Ke7 19.Nxe7 h5 the verifier checks 31 White replies. The four knight retreats 20.Ng8, 20.Nd5, 20.Nc6 and 20.Nc8 are each answered by 20...g5. The strategy continues until a terminal or a fresh tablebase position is reached.

## Verification

Run `bash verify.sh` in this directory with C++23, Cargo supporting Rust 2024, xz, curl and SHA-256 utilities. It fetches 104 WDL files totaling 3,974,306,752 bytes from the [Lichess antichess collection](https://tablebase.lichess.ovh/tables/antichess/). To use local copies set `ANTICHESS_TABLES` to their absolute directory. The script checks every SHA-256 fingerprint.

The square-array verifier replays the entire legal history and the depth-first strategy from `streams/`. UCI entries select one Black move. A dash requires every legal White reply in sorted order. An asterisk permits a table cut only immediately after a capture or pawn move, including on revisits. Shared states reuse their continuations. The verifier rejects cycles, unsafe clocks, repetitions after loss of en passant rights and any White terminal win. The DAG contains 2,539,099 states. Its longest path to a terminal or table cut is 46 plies with at most 10 consecutive quiet plies.

Shakmaty independently probes all 245,912 distinct cuts at halfmove zero and converts the outcome to Black's perspective. There are 124,484 wins and 121,428 draws. The verifier accepts only strict Win and Draw. A loss or either cursed or blessed outcome fails.

Run `bash cross-check.sh` without tables to compare every generated legal move list against Shakmaty. This second check exercises move generation independently of table probing.
