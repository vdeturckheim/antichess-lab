# A checked refutation of 7...Qxa2

In antichess after **1.c4 Nc6 2.Qc2 f5 3.Qxf5 b5 4.Qxb5 d6 5.Qxc6 d5 6.cxd5 Qxd5 7.Qxe8 Qxa2**, **8.Rxa2 wins for White**. This excludes one Black choice. Black can also play 7...Qxd2 or 7...Qxg2. Those moves, the sibling 7.Qxc7 and the opening remain unresolved by this result. We have no basis to claim priority for this subposition.

## Check the certificate

Use the [week build](../../../README.md) on Linux. The [manifest](manifest) contains the exact move history. [1.dag](1.dag) lists White's choices in first-visit order. The two verifiers regenerate all legal Black replies, including compulsory captures and king promotions. Each checks repetition, draw clocks and termination independently. Verification of this proof requires no neural model, GPU, database or network.

```sh
p=bench/deterministic/week/recovery/pawn
w=$PWD/build/cluster-bin
b=$PWD/build/white-dag
bash "$p/nh4/build.sh" "$w" "$b"
set -o pipefail
for verifier in verify verifybits; do
    "$b/$verifier" "$p/qxa2" <"$p/qxa2/manifest" |cmp - "$p/qxa2/full.sign" || exit 1
done
```

The [replay report](full.sign) records a White win in 767,427 visits to 143,896 distinct states, with 68,669 choices and a longest continuation of 98 plies. The file takes 343,653 bytes. Positions reached more than once use the same move. This is one finite strategy. None of these counts measures search effort or establishes a minimum.

## Rebuild the strategy

```sh
bash "$p/follow.sh" "$w" build/later
bash "$p/qxa2/replay.sh" "$w" "$b" build/later build/refutation
cat build/refutation/answers.sign
```

The [rebuild](replay.sh) requires fresh output paths. It checks 19 archived replies after 8.Rxa2 and reconstructs [8...Bh3](../nc3/) from smaller proofs. The decisive change was trying **18.Nc3** instead of retrying 18.Rg1 against a difficult pawn ending. The new move covers all seven continuations, including ...h5. Dropping the bishop proof in a negative test leaves one uncovered move and produces no certificate.

The first assembly used 806,203 tree nodes from 7...Qxa2. Substituting smaller archived siblings gives 806,096 with the same verdict. The replay also chooses short continuations at shared states, regenerates the compact strategy byte for byte and verifies it again. For local book reuse the output contains the three tree proofs at 8...Bh3, 8.Rxa2 and 7...Qxa2. From the repository root run the following with an existing book.

```sh
bash "$p/share.sh" "$w" build/refutation "$PWD/build/checked.db"
```
