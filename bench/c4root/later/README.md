# Follow-up certificates

From the repository root run `bash bench/c4root/check-later.sh` to regenerate both prefixes and independently replay the winning trees.

- [After 1.c4 f5](f5.json.gz), a second round of pooling shortened the strategy from 289,590 to 283,623 nodes. It still starts 2.e4 fxe4. [Rail trials](c4rails.csv) tested the remaining positions after 2.a4. The combined pool also supplies positions reached by different plans.
- [After 1.c4 b5 2.cxb5 d6 3.Qa4 Nf6](nf6.json.gz), 4.Qxa7 Rxa7 5.b6 wins for White. One Black reply to 3.Qa4 is therefore ruled out. The [27-reply screen](c4reverse.csv) recorded 11 White wins and 16 unknowns. Only the Nf6 example is bundled here.

CSV columns follow [the 2...d6 log](../d6.csv) without its header. To regenerate the searches after the [main experiment](../README.md), run `bash bench/c4root/rails.sh` and `bash bench/c4root/reverse.sh queen`.
