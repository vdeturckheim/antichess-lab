# White's choices after 14...a4

Follow [the opening line](../) through 13.Qxe6 fxe6 14.e4 a4. White has 20 legal moves.

```text
rnb5/2p5/4p3/1P6/p3P3/8/1R4PP/5BNR w - - 0 15
```

Nine moves lose outright. The [replay log](results.csv) lists the first winning Black reply in each submitted strategy. For example, 15.Rc2 a3 wins within ten further plies counted from 15.Rc2, including Black's first reply. The largest of the nine strategies has 92 distinct states. A blank row means no terminal proof is supplied here.

A tenth move, 15.Rb3, cannot force a White win under [the listed table values](../rc1/direct/). Ten potential White wins remain. Neither a timeout nor a missing strategy determines the value of a move.

## Replay

Run `bash proving-c4/fifteen/verify.sh` from the repository root. The C++23 verifier replays the prefix from the initial position, enumerates legal moves, then checks each submitted strategy against every legal White response. No external tables are needed for the nine wins. The search used native CPU DFPN with a 24 million arc limit per candidate. The CSV records proof sizes, not elapsed search time.
