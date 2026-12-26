# Why 14...a4 matters

After [12.Rxb2 a5 13.Qxe6](../qxa2/), Black has two captures. Against 13...Bxe6, 14.Rb4 wins under the listed table values. Against 13...fxe6, choose 14.e4. Of Black's twelve legal replies, eleven lose by the strategies here. The [move-15 proofs](../fifteen/white/) cover 14...a4.

The [replay log](results.csv) also gives ten losing alternatives to 14.e4. Each is a terminal proof without a table lookup. For example, 14.Nh3 allows 14...Ba6. This leaves 14.Rd2, 14.Rb4, 14.Ra2 and 14.e3 unclassified by this collection.

## Replay

Run `bash proving-c4/fourteen/verify.sh` from the repository root with Bash, C++23, Cargo, curl and SHA-256 support. Set ANTICHESS_TABLES to an absolute directory containing the [197 required files](SHA256SUMS) to skip downloads. The public [giveaway tables](https://tablebase.lichess.ovh/tables/antichess/) occupy 6,658,256,400 bytes for this check.

The C++ replay starts from the initial position. It checks every opposing move and every incoming edge to a table entry. The Rust probe requires full White wins at 1,587 distinct positions with a reset clock. The bxe6 row starts after 13...Bxe6. Four-character rows start after White's move 14 and eight-character rows after Black's response to 14.e4.
