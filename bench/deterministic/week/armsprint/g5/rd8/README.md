# Refuting 15...Rd8 in the 12...Rc8 line

**White wins with 16.Kd1.** Both rule checkers accepted the complete strategy after 14.Ke3 and after 14.Ke1. The [compressed certificate](strategy.zst) is 3,604,576 bytes. It expands to **11,355,961 distinct states and 6,936,243 White decisions**, with a longest continuation of 200 plies from this root. No search limit or table label serves as a proof.

```text
1.c4 b5 2.cxb5 d6 3.a4 Nc6 4.bxc6 Nh6 5.g4 Nxg4
6.Qc2 Nxf2 7.Qxh7 Rxh7 8.Kxf2 Rxh2 9.Rxh2 g5
10.Bh3 Bxh3 11.Rxh3 Bh6 12.Rxh6 Rc8 13.Rxd6 Qxd6
14.Ke3 Qxd2 15.Kxd2 Rd8

8  . . . r k . . .
7  p . p . p p . .
6  . . P . . . . .
5  . . . . . . p .
4  P . . . . . . .
3  . . . . . . . .
2  . P . K P . . .
1  R N B . . . N .
   a b c d e f g h
White to move
```

In antichess the king can be offered. After **16.Kd1 Rxd1 17.Bxg5**, the rook has two compulsory knight captures to choose from. The [first proof](../rc8/) settled 17...Rxg1 and all but one continuation of 17...Rxb1. The last one was **17...Rxb1 18.Bxe7 Kxe7 19.Rxb1**.

## How the last branch closed

Black has eleven legal moves at 19.Rxb1. A single winning White response to each one is enough. First we got [six](../rxb1/), then [19...Ke6](../rc8/extra/), [19...a6](../a6/), [19...Ke8](../ke8/) and [19...Kf8](../kf8/). The [ten-reply assembly](../ten/) still failed at exactly one position.

For the remaining **19...Kf6**, planning around 20.Rd1 left two expensive king moves. The [five-piece exit study](../exits/) investigated one of them. Changing White's move to [20.e4](../kf6/) allowed the workers to solve different replies separately and to reuse a plan that began with ...a6. We completed two versions and used the smaller one for assembly.

The eleven independent inputs alone contain 33,267,290 White decision records. The joined proof has far fewer because paths reach common positions and one legal strategy is selected there. The difference also reflects changed choices and a different root. It cannot measure search acceleration. The two rule engines checked the joined stream again with its actual opening history to catch missing replies, cycles and quiet-clock failures.

## What this settles

Black can no longer use **15...Rd8** to refute this White strategy. A [separate short proof](rb8) defeats **15...Rb8** with 16.b3 in both histories. A native screen of all 13 choices at 1.95 million slots per root found that second win in 217 expansions, while ...Rd8 hit its limit. The [screen rows](screen.csv) give the full history, expanded positions, slots used, complete and open counts, and seconds. The two certificates in this folder leave eleven other Black moves outside their scope. The next question is whether any of those moves can beat 15.Kxd2. There is no verdict here on 14.Ke3, 10.Bh3, 3.a4 or 1.c4.

## Check the result offline

Run from the repository root on Linux with Bash, GNU tools, C++23, SQLite and zstd development headers and the zstd CLI. The first replay uses only the parent certificate and both full histories. The second regenerates the legal Black replies and checks ...Rb8. No external tables or cluster services are needed.

```bash
w=bench/deterministic/week
g=$w/armsprint/g5
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/week"
bash "$w/recovery/pawn/nh4/build.sh" "$t/week" "$t/white"
bash "$g/rd8/replay.sh" "$t/white" "$t/parent"
bash "$g/rd8/replies.sh" "$t/week" "$t/siblings"
```

The [direct replay](replay11.time) took 45.72 s including decoder compilation. The [first assembly and verification](time) took 141.01 s with peak RSS 3,281,472 KiB on a Linux GB10. The [array](alt.verify.time) and [bitboard](alt.verifybits.time) checks of the second history ran concurrently. These measurements exclude discovering the component proofs.

## Rebuild from all eleven inputs

Use the same build, then run the following. The ten-input checkpoint intentionally reports one gap. Adding the last certificate must leave zero. The final script compares the rebuilt strategy with the published [digest](sha256) and [signatures](sign).

```bash
bash "$g/rc8/replay.sh" "$t/week" "$t/white" "$t/checked"
bash "$g/ten/assemble.sh" "$t/week" "$t/white" "$t/checked" "$t/ten"
bash "$g/kf6/replay.sh" "$t/white" "$t/kf6"
bash "$g/rd8/assemble.sh" "$t/white" "$t/checked" "$t/ten" "$t/kf6" "$t/rebuilt"
```

Rebuilding from the archived components and checking both opening histories took [170.24 seconds](rebuild.time) after the components had been decoded. The rebuilt strategy matched the original byte for byte.
