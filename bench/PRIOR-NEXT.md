# Six opening questions and a test for forced sacrifices

**Evidence reviewed 25 December 2026.** The [Solution Explorer](https://antichess.onrender.com/)
shows question marks for **c4, Nh3, a4, b3, g3 and g4**. [Watkins's
proof of 1.e3](https://doi.org/10.3233/ICG-170017) settles the initial
position without requiring the values of these alternatives. The
[named index](https://antichess.onrender.com/openings/) and
[Andrejić's overview](https://perpetualcheck.com/antichess/openings.php)
are useful for distinguishing known analyses from gaps. Section numbers
below refer to that overview.

This review rechecked the public root and used our existing
[direct FEN audit](frontier/public-audit.tsv) and
[branch survey](OPEN-QUESTIONS.md#narrow-branches-worth-splitting-across-machines)
for the dynamic pages. A fragment URL alone returned the root in the web
reader. We did not obtain fresh evaluations of the individual endpoints.
An unscored parent can have known descendants. An `unknown` in a search
file means only that the run produced no proof. The following are
**experiments to run**, with no priority claims.

## 1. Split the Wizard by the first compulsory capture

After **1.c4 b5 2.cxb5**, the prior survey marked four replies uncertain.
The [direct queries](frontier/public-audit.tsv#L22-L23) confirmed the
positions after **2…d6** (VariantDemon, §2.26) and **2…e6** (Swiss,
§2.27), with no scored continuation in those responses.

The [initial screen](frontier/results/children/results.csv#L106-L149)
tested 22 White moves against each defense. The [second sweep](frontier/results/residual2/results.csv#L87-L116)
added Black wins after **3.Qb3, 3.Nh3 and 3.g3** against d6. The
[third sweep](frontier/results/third/results.csv#L73-L100) left the
following list. A Black win after one White move eliminates that move.
A White win after any one of them eliminates the corresponding Black
defense.

| Defense | Black wins through these screens | White moves still to test |
|---|---:|---|
| [2…d6](https://antichess.onrender.com/#pgn=c4_b5_cxb5_d6) | 11/22 | a3, a4, Na3, b3, b4, b6, Qa4, Qc2, f3, f4, g4 |
| [2…e6](https://antichess.onrender.com/#pgn=c4_b5_cxb5_e6) | 5/22 | a3, a4, Na3, Nc3, b3, b4, b6, Qa4, Qc2, e3, e4, f3, f4, Nh3, g4, h3, h4 |

* Try **2…d6 3.g4 Bxg4** and **2…e6 3.b4 Bxb4** first. Each forces
  a bishop out along the diagonal opened by the last pawn move.
* **2…e6 3.a3 Bxa3** leaves White three captures. Search **4.Rxa3,
  4.Nxa3 and 4.bxa3** independently. A single White strategy suffices.
* Against either pawn defense **3.b6** gives Black **3…axb6** or
  **3…cxb6**. Proving the sacrifice works for White requires both.
* The other two candidate defenses lead to **2…Ba6 3.bxa6 Nxa6**
  and **2…Na6 3.bxa6 Bxa6**. White's rook is blocked by a2.
  For a control, substitute **1.a4 b5 2.axb5**. The open file adds
  **3.Rxa6** as a choice in both lines. After the Black recapture
  the other White unit captures on a6. Against **2…d6** or **2…e6**
  the open file instead forces **3.Rxa7 Rxa7**.

## 2. Resolve both sides of a king sacrifice

After **1.Nh3 e6 2.b4 Bxb4**, compare the [Sportsment](https://antichess.onrender.com/#pgn=Nh3_e6_b4_Bxb4_d3)
and [Stayalive](https://antichess.onrender.com/#pgn=Nh3_e6_b4_Bxb4_d4)
attacks (§§1.25–26). **3.d3** and **3.d4** both clear d2 on the
b4–c3–d2–e1 diagonal. **3…Bxe1 4.Qxe1** is compulsory. The two
resulting positions differ only in the location of White's d-pawn.
The [large search](frontier/results/almost/results.csv#L30-L31)
failed to certify a White win from either capture on e1. A useful
change of direction is to try a Black strategy after Qxe1 and split
its defenses. A proof for either color lifts through the forced moves.

Avoid conflating this with the Dragon Attack **3.Ng5 Qxg5 4.g4**,
already credited to Steenhuis in 2019 (§1.23). There is also **3…Bxd2**
after Ng5. The published line alone cannot settle the earlier fork.

## 3. Reuse positions across the other openings

| Priority | Start and continuation | Why search it |
|---|---|---|
| 1 | **1.b3 e6 2.Na3 Bxa3 3.Bxa3** versus **2.Ba3 Bxa3 3.Nxa3** | Both [local trials](frontier/results/third/results.csv#L33-L35) were unknown. The first transposes to the Steenhuis win **1.Na3 e6 2.b3** (§§1.14–15). The capture resets the halfmove clock. The second leaves a different survivor on a3. |
| 2 | **1.g3 c5 2.d4 cxd4 3.Qxd4 g5 4.Bxg5 Qa5 5.Qxh8** | The Hervetlse Race (§1.39) has an [unscored public parent](frontier/public-audit.tsv#L37). The [three queen captures](frontier/results/third/results.csv#L542-L544) **Qxa2, Qxe1, Qxg5** are all outstanding in this screen. White strategies against all three would settle this parent. |
| 3 | **1.g4 g6 2.c4** and **1.g3 Nh6 2.c4** | Each has a second move order starting **1.c4**. In both, test **2…d5 3.cxd5 Qxd5**. See [Jarosz](frontier/results/third/results.csv#L621) and [Wanderertom](frontier/results/third/results.csv#L578) (§§1.20, 1.34). |
| 4 | **1.g4 g6 2.b3 f5 3.gxf5 gxf5** | The [same target](frontier/results/third/results.csv#L611) arises via **1.b3 g6 2.g4 f5**. The two captures are forced. |

For transpositions, compare legal en passant rights, clocks and path
history before reusing a certificate. Replay from each actual prefix.
For example, the FEN after a double pawn push may include a target
even when there is no legal en passant capture.

## 4. What is established about forced sacrifices and promotion?

[Andrejić, chapter I](https://perpetualcheck.com/antichess/ChapterI.pdf#page=4)
describes *sweeping*, where one enemy piece repeatedly takes material.
[Beasley's historical survey](https://www.jsbeasley.co.uk/vchess/losingendlit.pdf#page=13)
records his 1996 study of unique winning or drawing promotions. The same
survey discusses a 1930 Sunyer study with three knights against a lone
pawn and separate continuations for the promotion choices. These are
direct precedents for studying the five choices. They do not by themselves
give a classification of the joint outcomes of ten moves on two squares.

A useful elementary lemma follows from the [compulsory capture
rule](https://lichess.org/variant/antichess). Suppose Black's only man
is a pawn and Black makes a promotion capture. Test attacks on its
destination **after** removing the victim and vacating the pawn's old
square. If White can capture there, every legal White move takes
Black's last man. All five promotions on that square therefore win
immediately for Black, regardless of the type chosen. Conversely,
one nonwinning promotion suffices to rule out such an attack. Five
winning promotions alone do not imply an attack.

This explains why the [sheltered study](pawn/captures/sheltered/)
can reuse all **31 × 31** patterns with a nonwinning choice on each
square from the [unrestricted study](pawn/captures/MIXED.md).
It also gives a shortcut for the [exactly six White men](pawn/captures/sheltered/exact/)
question. The three unordered pairs missing from that witness collection
all have a nonwinning choice on both squares. Any unrestricted witness
for one of those pairs is automatically sheltered. An exhaustive absence
result in either domain would settle that pair in the other. This argument
uses a binary win versus non-win classification. It cannot distinguish
a forced loss from a draw.

The [complete six-White sweep](pawn/captures/wdl/SIX.md) now supplies that test. Two of those three pairs occur, both with independently verified witnesses. The NBR/RK pair is absent from the enumeration. Thus exactly 1,022 ordered winning subsets occur at six even when immediate captures are excluded, subject to the enumeration limits in that report.
