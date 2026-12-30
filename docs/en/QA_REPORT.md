# Check report

[Русский](../QA_REPORT.md) · **English**

Three independent roles did the checking: a product critic, a security reviewer and a tester. They worked separately from the developer and set the VERIFIED and REOPENED statuses in [ISSUES.md](ISSUES.md) themselves. They are software agents, not living people. The developer's check of their own fixes is not considered independent here and has the status READY_FOR_REVIEW.

## Full check of 1.2.0, 28 December 2026
Each role was performed by a new agent that had not written the app. All three **read the code and screenshots and did not run the app**. The scores were given before the fixes. The fixes of this round were not independently rechecked: the developer checked them with tests.

| Who | Verdict before the fixes | What they found | What was done |
|---|---|---|---|
| Critic | 7.5 out of 10, accept with conditions | 6 medium, the rest minor | All medium ones fixed; of the minor ones CR-106 remains |
| Security | Accept with conditions | No dangerous holes, 5 remarks at P3 and 7 at P4 | Closed; SEC-74 waits for a phone |
| Tester | **Too early to release** | 3 P1, 5 P2, 15 P3, 10 P4 | All P1 and P2 fixed. QA-143 is open: a conversation with the app minimised on Android |

P1 and P2 are covered by tests, except QA-127: pressing a notification can be checked only on a phone.
New entries: QA-122…144, SEC-71…78, CR-100…106.

## Acceptance of 1.1.4, 28 December 2026
| Who | Windows | Android |
|---|---|---|
| Critic, a Russian reader | YES, with a reservation about machine translation | CONDITIONAL, by code only |
| Critic, an English reader | YES, with the same reservation | CONDITIONAL, by code only |
| Security | ACCEPTED, SEC-64 open | ACCEPTED by code only, debug signature |
| Tester | ACCEPTED | Accepted by tests and APK contents, not run on a device |

Security checked the build before the last translation fixes: those do not touch the network, files or permissions. The critic looked at the build before the QA-100 fix.

The tester's full run on the final code: 706 passed, 4 skipped, 0 failed. Lines from two chapters, the build before CR-91: of 72, 45 correct, 10 inaccurate, 7 wrong, 10 left in the original.
New entries: SEC-67…69, CR-76…93, QA-87…100.

## Acceptance of 1.1.3, 28 December 2026
| Who | Windows | Android |
|---|---|---|
| Critic, a Russian reader | ACCEPTED | CONDITIONAL, by code only |
| Critic, an English reader | CONDITIONAL: CR-59 | CONDITIONAL, by code only |
| Tester | ACCEPTED | CONDITIONAL: not run on a phone, debug signature |
| Security | did not check | did not check |

The tester's full run: 511 passed, 4 skipped, 0 failed. The critic compared 195 lines from four chapters of two titles: no shift.
New entries: CR-59…CR-61, QA-55, QA-56.

## Acceptance of 1.1.2, 27 December 2026
Checked in the roles of Russian and English users: a child of 8, a teenager of 14, adults of 30 and 45, a person of 68 with large text. These are roles, not living people.

| Who | Windows | Android |
|---|---|---|
| Critic | ACCEPTED for Russian and English users | accepted by code, not run on a phone |
| Security | ACCEPTED | CONDITIONAL: memory on a phone not checked, debug signature |
| Tester | ACCEPTED, QA-54 open as a known risk | CONDITIONAL: not run on a phone |

The tester's full run: 505 passed, 4 skipped, 0 failed. The finished archive was unpacked and started: chapter translation, large text, a clean start. APK: version, signature and contents checked, not started.

## Tester, second acceptance, 27 December 2026
Verdict on their snapshot of the code: **REJECTED** until four P1 issues were fixed. They confirmed 20 findings of 23, reopened one (QA-04); two need a phone (QA-22, QA-23). They found 13 new ones (QA-24…QA-36). Their tests were moved into the project: `test/unit/qa2_studio_test.dart`, `test/unit/qa2_spaces_test.dart`, `test/widget/qa2_font_test.dart`.

| What | Method | Expected | Was | Result |
|---|---|---|---|---|
| The whole test suite on their copy | test | no failures | 407 of 407 | PASS |
| 9 closures in the middle of a database update | live app | the database opens | 59 titles of 59 | PASS |
| Voices: a break, a Wi-Fi sign-in page instead of a file, damage, no space | test | resume or refuse | as expected | PASS |
| 29 screens, width 360, large text, two languages | test | nothing cut off | as expected | PASS |
| The same screens, the largest text | test | nothing cut off | 2 cut off | FAIL, fixed (QA-31) |
| Putting old bugs back into the code: do their tests catch them | test | tests fail | 19 failed, 3 checked weakly | tests strengthened |

## Security, second check, 27 December 2026
Verdict: **CONDITIONAL**. There are no serious holes (P0, P1). They confirmed SEC-07 and 12 of their 14 earlier findings, reopened two (SEC-19, SEC-20) and found nine new ones: one P2, five P3 and three P4. They checked with scripts on their own test relay. Real relays, Android and finished builds were not checked.

**Final verdict after the fixes: ACCEPTED.** The reviewer knows of no open P0–P2. The remainder of SEC-20 (P3) is postponed.

## Critic, final acceptance, 27 December 2026
Verdict: **ACCEPTED for simplicity on Windows**. Android was not accepted: nothing was run on a phone. On the built program they checked the first launch, a title page, joining by link, the studio, a room without internet, an empty shelf, large text, the catalog and a channel with an error. They did not check a real friend joining, sound, the microphone or a screen reader. Two small things remain: CR-37 and CR-38.

## Tester, final acceptance, 27 December 2026
Verdict: **CONDITIONAL**. There are no P0 or P1. All earlier findings were confirmed as fixed, except the postponed QA-34 and two that need a phone. They found that "Delete all data" left earlier database copies and site sign-ins (QA-32) and that actions within the same second could get mixed up (QA-37). Conditions for full acceptance: fix QA-32 and check the APK on a phone.

After this verdict the developer fixed QA-32 and QA-37 and covered them with tests (`wipe_test`, `spaces_attack_test`). These two fixes have not been independently rechecked.

## Summary
**CONDITIONAL**: the Windows version can be used, Android has not been checked on a device.
