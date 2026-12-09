# Network Thermocouple Acquisition

Release line: site (unversioned)
Milestone index: 9c39e49
Canonical path: `docs/milestone-9c39e49.md`
Canonical branch or ref: site
Git upstream: origin/site
Remote tracker: [jeonghanlee/measComp milestone 2](https://github.com/jeonghanlee/measComp/milestone/2)
GitHub milestone: Network thermocouple acquisition
Due date: none
Remote milestone observed at: 2026-12-08T16:14:44Z; state: closed; no open issue and five closed issues (#11 to #15)
Recheck remote milestone with `gh api repos/jeonghanlee/measComp/milestones/2`.
Baseline commit: 9c39e491e463fac77f15cfcec16aa8b4a97cbf10

Next session entry point: No row of the Milestone is open and all five issues of GitHub milestone 2 (#11 to #15) are closed and the milestone itself was closed on 2026-12-08; M11 (document the mixed value of the averaging temperature record) is Complete; the Backlog still has M9, narrowed to the two analog input reads at a low priority and still Open, and M10, which is Open: the E-TC fixture (`tests/ETC.pm`, commit 4f9b411, with the three cases `etc-connect`, `etc-sensor` and `etc-reapply-offline` passing) exists and the site uses the E-TC, and the priority of the E-TC array read and diagnostics is low and their scope is decided (2026-12-06: the TC32 functions without the rejection frequency), so plan items 2 to 7 of M10 are a plan that the owner accepted on 2026-12-06 except the cold-junction records, whose shape is an open owner decision, and the closure of the row needs a check on a real E-TC, where the real-E-TC session of 2026-12-07 on the installed 1612c38 (one `ulTIn()` per channel) is recorded in its Closure Evidence and does not close it, and the check of the code of this branch waits for its installation; items 2, 4, 6 and 7 and the calibration records are implemented and verified by the fixture cases T1, T4 and T5, which also passed on the tree of commit f85f228 (code in commit 250828a) on 2026-12-07; M12 (thermocouple settings not sent to the unit after a sensor change or an IOC start with the unit off), M13 (a power-off of the TC-32 of several hours on hardware), M14 (the first value of the thermocouple type and open detection at a start without an autosave file), M15 (Scale, Filter, device information and calibration table records empty after a start with the unit off; the fixture cases of commit 82aca99 reproduce it, and the fix is in commit ee5428e on the branch `fix-cold-start-records`, which passes its fixture cases and waits for the real-unit check by the tcmd session and for the owner to decide the merge) and M16 (repeated writes of the type and open detection at a start and at a recovery) are Open, with their priority undecided except for M15, whose implementation the owner directed on 2026-12-09 without ranking it against the other rows, the first remedy of M12 (the type sent again after the sensor write) is in commit 8729a11 and passes its fixture case T1, the second remedy (a new template that processes the type and open detection records again at a connection, with the asyn record of the port) is in commit 322bc8e and passes its fixture cases T2, and the real-unit run of 2026-12-04 with 1612c38 and ULDAQ 5bf26d9 is recorded under M1. The work for USB boards (M6, the exit of the USB counter poller; M7, the generator transport error; M8, the open-detect result at an input type change; and the gate G1) was retired as Complete on 2026-11-11 because the site has no USB board, and GitHub issues #9 and #10 of M7 and M8 were closed as not planned the same day. The new TC-32 diagnostic records reach the site only after the distribution moves its measComp pin (`SRC_TAG_MEASCOMP`, now `c38974e` in `configure/RELEASE` of the EPICS-env repository) to a commit of this branch, and after the site database of the tcmd repository loads them; the owner asked the EPICS-env session on 2026-11-11 to use the new measComp at its next release, where the pin is the decision of that session's owner, and the tcmd session was told to wait for that. When `tests/TC32.pm` changes, tell the session of the uldaq-env repository (named LAB-uldaq-env on 2026-11-24), whose tests copy the file: the commit that changed it, what changed for a consumer of the fixture, and the SHA-256 of the file after the change; the owner agreed to this on 2026-11-24. The fixture can use the per-channel values and the request shape that the single-request read added to `tests/TC32.pm`.

## Scope

This document assigns issues #11 through #15, found by comparing the driver with ULDAQ 1.2.2, to five work units for the independently maintained `site` branch. It owns their scope, implementation plans, tests, verification results and closure evidence. GitHub retains only the live issue state, labels and milestone assignment. The previous generation, which completed issues #2 through #8, is kept at the prior-state commit named in History.

The common integration environment is Linux with the real measComp driver, EPICS Base 7.0.10, asyn 4.45 and patched ULDAQ 1.2.2. Extend the shipped Perl/Bash tests and retain `tests/reconnect_ioc.cpp`; use external device protocol fixtures, without replacing internal driver, asyn or ULDAQ functions. Record the source commit, dependency identities, assertions, fixture requests and native IOC exit status for each executed check. Checks reproducing a defect must fail for the intended assertion on the affected baseline and pass on the fixed code; setup and build failures do not establish a regression. Compatibility checks and positive controls must pass on both the baseline and fixed code. When a check combines these purposes, record the defect assertion separately from its controls.

**Out of scope:** changes to the ULDAQ library itself, which jeonghanlee/uldaq-env tracks, release numbering, tags, deployment, and a general qualification of Windows, USB or hardware power cycling. Changes to `docs/reconnection.md` and `tests/README.md` belong to the affected work unit when behavior or test invocation changes.

## Milestone

### Work

| ID | Work unit | Type | Status | Ready | Deps | Done when / Evidence |
| --- | --- | --- | --- | --- | --- | --- |
| M1 | Silent device stalls other ports | Carry-forward | Complete | No | | A healthy port keeps polling beside a silent network device; issue #11; [detail](#m1---silent-device-stalls-other-ports) |
| M2 | Persistent read error logging | Carry-forward | Complete | No | | A persistent thermocouple read error is reported once per change; issue #12; [detail](#m2---persistent-read-error-logging) |
| M3 | Single-request thermocouple read and acquisition time | Carry-forward | Complete | No | | One temperature request per scale group per poll with one acquisition timestamp; issue #13; [detail](#m3---single-request-thermocouple-read-and-acquisition-time) |
| M4 | Thermocouple device diagnostics | Carry-forward | Complete | No | | Cold-junction temperatures, mains rejection and calibration information are exposed; issue #14; [detail](#m4---thermocouple-device-diagnostics) |
| M5 | Temperature filter on Linux | Carry-forward | Complete | No | | The documentation states that the temperature filter record has no effect on Linux and names the TC-32 filter control; issue #15; [detail](#m5---temperature-filter-on-linux) |

The row order follows issue numbers and imposes no execution dependency. Current status: five Complete. `Ready` records dependency readiness only. No external prerequisite is established for these rows.

### Milestone Details

#### M1 - Silent Device Stalls Other Ports

Origin: 9c39e49 / M1
Identity History: none
GitHub Issue: [#11](https://github.com/jeonghanlee/measComp/issues/11)
Status: Complete

##### Summary

A network device that stops answering without closing its connection stalls the other ports of the same IOC: with a second TC32 device dropping packets after it had connected, a healthy TC32 port received about half the requests it receives beside a healthy second device (240 to 243 against 481 to 512 in 20 seconds over three runs each) and paused for up to 6.3 seconds instead of 0.76 seconds, in stalls of about 3.1 seconds that repeat every 5.5 seconds. The process-wide `ULMutex` is held for the whole poll and during `connect()`, while ULDAQ waits 3 seconds per connection and command. The shipped fixtures model an offline device as an immediate close, so the case was never exercised.

##### Scope

Space the reconnection attempts of a port by the time its failed attempts take once three consecutive attempts have failed, so a device that stays silent cannot hold the process-wide mutex for more than about a tenth of the time, while a short outage recovers with the existing 5-second retry. Narrowing the mutex per device is not part of this unit.

Out of scope: Changing the vendor timeouts, which jeonghanlee/uldaq-env#3 covers, splitting the process-wide mutex per device, the broadcast discovery wait, and the stalls during the first three attempts of an outage, about 15 seconds, which keep today's behavior.

##### Completion Criteria

- A shipped case runs a healthy TC32 port beside a second TC32 device that is dropped after it has connected, with a healthy-second-device control in the same case set.
- Beginning 25 seconds after the device goes silent, when the retry interval has grown, the healthy port's request count over a 40-second window is at least 80 percent of the control's, and no pause in that window is longer than 4 seconds.
- The first three consecutive failed attempts are each followed by the 5-second interval; after the third and later failures the interval is the larger of 5 seconds and 10 times that attempt's duration, capped at 60 seconds, and a successful connection resets both the interval and the count.
- The silent port is reported disconnected while the device is silent and reconnects with its own value within the capped interval after the device answers again.
- After a second outage long enough for the interval to be spaced, disabling and enabling the silent port again reconnects it within 12 seconds of the device answering.
- The existing cases pass unchanged.
- The linked issue is observed closed, or Closure Evidence records a dated exception limited to issue closure.
##### Dependencies And Decisions

- None. No work or external gate must complete first.
- Decision Date: 2026-11-08. The owner assigned this work to the Network thermocouple acquisition milestone, GitHub milestone 2.
- Decision Date: 2026-11-08. The owner chose to space the retry attempts by their duration and not to split the process-wide mutex per device: the vendor library keeps its device registry in a `std::map` without a lock, so concurrent calls on different devices would need a readers-writer lock and a thread-sanitizer check, and the mutex narrowing is revisited only if the spaced retries prove insufficient. The multiplier of 10 and the cap of 60 seconds are accepted with the plan.
- Decision Date: 2026-11-08. The spacing starts only after three consecutive failed attempts. An attempt to reconnect to an offline device does not fail at once: the vendor connection includes a discovery query and its timeouts, and in the shipped offline fixture an attempt took about 4 to 5 seconds. Spacing from the first failure therefore delayed every reconnection to 30 to 60 seconds and broke the 12-second recovery of the existing `reconnect` and `mac-known-absent` cases, observed on 2026-11-08 with 46 seconds between two attempts. Three attempts at the existing interval keep the recovery of a short outage unchanged.
##### Implementation Plan

Plan Status: accepted
Plan Acceptance: 2026-11-08; accepted by the owner after the first implementation, which spaced every retry from the first failure, was observed to break the recovery of the existing cases and the three-failure rule was proposed in its place.
Implementation Authorization: 2026-11-08; implement and verify the accepted plan items 1 to 3. Amended 2026-11-08 at the owner's direction after the first implementation review: enabling the port or auto-connect again resets the interval and the count, and the silent-device case covers it with a second outage and a test IOC command that enables the second port.
Superseded Plan Artifacts: the plan accepted on 2026-11-08 that spaced every retry from the first failed attempt, superseded the same day after it broke the recovery of the existing cases; its acceptance and authorization no longer apply.

1. In `measCompApp/src/drvMultiFunction.cpp`, measure the duration of each vendor connection attempt inside `connect()` after the process-wide mutex is held, so the wait for the mutex is not counted, count consecutive failed attempts, and keep a per-port retry interval that the reconnect gate uses in place of the fixed `RECONNECT_DELAY`: after the first and second consecutive failures the interval stays `RECONNECT_DELAY`, after the third and later failures it is the larger of `RECONNECT_DELAY` and 10 times that attempt's duration, capped at 60 seconds, and a successful attempt resets the interval and the count. The inventory refresh interval stays below the 5-second minimum, as the MAC rediscovery design requires. Verified by T1 and T2.
2. In `tests/test_reconnect.pl`, add a case where the second device is removed from the network after it has connected, with a control case where it stays healthy, and measure the healthy port's request count and longest pause from the fixture traffic. Verified by T1.
3. In `docs/reconnection.md` and `tests/README.md`, describe the adaptive retry interval and the new cases. Verified by T3.

##### Test Plan

| Label | Layer | Method | Environment | Expected Result |
| --- | --- | --- | --- | --- |
| T1 | Integration | Run the new silent-device case and its healthy control, three runs each, and compare the healthy port's requests and longest pause over the 40-second window that begins 25 seconds after the device goes silent; then make the device answer again and wait for the silent port; after a second spaced outage, disable and enable the silent port and wait for it again. Build the two negative controls of `tests/README.md` once each. | Common integration environment; two TC32 fixtures, the second one removed from the network | Request count at least 80 percent of the control, no pause longer than 4 seconds, the silent port reconnects within the capped interval and within 12 seconds after it is enabled again; the unchanged driver and the unspaced-retry control fail the request assertion, and the control that keeps the spacing on enable fails the enable assertion. |
| T2 | Regression | Run the 18 shipped cases, the 8 endpoint cases and the exit loop, the Perl checks on Debian 13 and Rocky 8 and the compile of the changed C++ files on Rocky 8. | Same environment; Perl 5.40.1 and 5.26.3 | All pass with normal IOC exit and their recovery deadlines unchanged. |
| T3 | Review | Read the changed `docs/reconnection.md` and `tests/README.md` as the operator who sets up the case. | Repository documents | The retry interval, its cap and the remaining first stall are described. |

##### Verification Results

| Label | Observed At | Environment | Result | Evidence |
| --- | --- | --- | --- | --- |
| T1 | 2026-11-08T07:35:35Z to 07:56:13Z | Debian 13; real IOC, Base 7.0.10, asyn 4.45.0, patched ULDAQ 1.2.2; two TC32 fixtures, the second one's address removed from the namespace after it connected | Pass: `silent-device` in four runs on the fixed driver (the README command and three more) passes its 8 assertions and gives 1.72 to 1.78 times the control's requests in the window that begins 25 seconds after the removal, a longest pause of 3.05 to 3.18 seconds; the second port reconnects with 37.25 within 16.9 to 17.5 seconds of the address returning, and within 2.1 to 2.6 seconds after it is enabled again following the second outage. The driver before this change, with the same tests, fails `silent healthy port keeps polling` in all three runs with 0.70 to 0.74 of the control's requests. The `silent-retry-unspaced` control fails the same assertion with 0.70; the `silent-enable-keeps-spacing` control passes the polling assertion with 1.72 and fails `silent second port reconnects promptly after it is enabled again` after 12.3 seconds. | `work/m1-silent/r2/`: `block6.out`, `silent-fixed-*`, `silent-base-*`, `mut-*-run` |
| T2 | 2026-11-08T07:29:30Z to 08:05:48Z | Same environment; Perl 5.40.1 and 5.26.3; Rocky 8 image | Pass: the 14 earlier cases pass 995 assertions, the 4 MAC cases 35 and the 8 endpoint cases 45 with their recovery deadlines unchanged and every IOC exit 0; the exit loop passes 150 of 150; the Perl checks pass on both versions; `drvMultiFunction.cpp` and `tests/reconnect_ioc.cpp` compile on Rocky 8 without error. | `work/m1-silent/r2/` |
| T3 | 2026-11-08 | Repository documents in the working tree of this verification | Pass: `docs/reconnection.md` describes the three five-second attempts, the spacing by ten times the attempt duration, the 60-second cap, the reset on enabling the port or auto-connect again and how long the port must stay disabled, and the remaining stalls that need ULDAQ changes; `tests/README.md` gives the silent-device command, its duration, its original-behavior control and two negative controls. | `docs/reconnection.md` section Silent devices; `tests/README.md` section Silent device case |

Source identity of the run: `drvMultiFunction.cpp` SHA-256 `b4e05e793c0ef94640be6a50c7e41973e520ee6a993eb40ce4ac478ec32934c7`; `test_reconnect.pl` `7c488bd86e5b119dff87609abe8e47103b1e8b99e496fa3a8755a8c21a4a2f7c`; `reconnect_ioc.cpp` `cc832ef9b638ecb09c6b7ff7b9600ec63bee305df9b4a2e2c350bf8d7cb4762e`; `build_reconnect.pl` `c9f049c2ba64934b717e0d27b49fcdd0941cfc472c1ef1da0bb993351478a400`; `exit_loop.bash` `5f4a0f6085a08021f94508424297302de8913745de940d53c2d59786f96f9826`. No source file changed between the start of the run and these hashes. The driver before this change is the committed `0dd4827` `drvMultiFunction.cpp` built with the final tests.

The healthy port's count rises above the control's because the silent port stops polling while it is disconnected, so the ratio measures how much of the window the silent port's attempts block. The original driver's 0.70 to 0.74 lies 0.06 below the 0.8 threshold, and the fixed driver's lowest value lies 0.92 above it.

##### Closure Evidence

- Measured 2026-11-08 with the shipped harness and TC32 fixtures in a network namespace, in a two-port IOC over a 20-second window, three runs per condition: with the second device healthy 481, 512 and 483 requests and a longest pause of 0.71 to 0.76 seconds; with the second device's address removed after it had connected 240, 243 and 242 requests and a longest pause of 6.1 to 6.3 seconds. A comparison with an IOC whose second port was never created (10,302 requests) was an unlike baseline and is not used. The request trace shows 3.1 to 3.2 second stalls every 5.5 seconds, the length of one failed connection attempt under the process-wide mutex. No plan had been accepted at that time; it was accepted on 2026-11-08.
- Observed 2026-11-08 with a first implementation that spaced every retry from the first failure: `reconnect` and `mac-known-absent` exceeded their 12-second recovery deadline, with 46 seconds between two attempts in `reconnect`, while `bounds-tc32-offline`, `bounds-e1608-offline`, `enum-e1608-init`, `mac-tc32-offline` and `endpoint-wrong-port` passed. The local evidence is under `work/m1-silent/early/`.
- Landed: observed 2026-11-08T09:41:22Z after `git fetch`, `origin/site` is at commit 73a116466c52277443b666a3a2fe24588280def8, the same commit as the local `HEAD`, and the six changed paths of that commit (`measCompApp/src/drvMultiFunction.cpp`, `tests/reconnect_ioc.cpp`, `tests/test_reconnect.pl`, `tests/README.md`, `docs/reconnection.md`, `docs/milestone-9c39e49.md`) show no difference between that commit and `origin/site`. Recheck with `git diff 73a1164 origin/site -- <path>`.
- Issue: the owner delegated the issue operations on 2026-11-08; the body was synchronized with the implemented rule and its five acceptance criteria were checked, a closing comment was posted and issue #11 was closed as completed at 2026-11-08T09:31:22Z. The read-back shows state CLOSED, label bug and milestone 2.
- Remaining stalls: the 3-second stall of each attempt to a silent device needs the configurable timeouts of jeonghanlee/uldaq-env#3, which ULDAQ 5bf26d9 provides with the default of 3000 ms and the driver does not set, and the lock cannot be split per device until the vendor registry is protected; both stay outside this unit.

- Observed 2026-11-09 on a real TC-32 by the session that has the device, with the commit 4884b71 built in a scratch copy and one IOC running without a restart: after a network-cable pull of about 208 seconds and a power-off of about 253 seconds the Ti records went INVALID within a second and kept their last value, one read error line appeared at the onset, and the failed-connection lines came first three times 5.12 seconds apart and then 30.5 to 32.3 seconds apart, never above 60 seconds, 8 and 10 of them in all, with `LAST_ERROR_MESSAGE` holding the connection failure until recovery. The records were valid again 15 seconds after the device answered a ping following the power-off, and 33 seconds after it following the cable pull, where the attempt made two seconds after the ping failed and the next retry succeeded; the poll period returned to about 52.5 ms. The device was observed by ping at half-second steps, so onset and return are known to about a second. The effect on a second port could not be observed with one device.

- Observed 2026-11-09 on the same TC-32 by the session that has the device, scratch builds of the commits named: the build before the retry spacing (0dd4827) kept one connection attempt every 5 seconds through a cable pull of about 607 seconds, 120 failed-connection lines 4.86 to 5.12 seconds apart, and the records were valid again about 3.5 seconds after the device answered a ping; build 4884b71 made about 20 lines for the same length of outage by the intervals measured above (arithmetic, not a measurement). In one IOC process without a restart a cable pull and then a power-off each started again with three attempts 5.12 seconds apart before the intervals grew, so the delay returns to five seconds after a successful connection. A power-off of about 7 minutes of the site IOC made 15 failed-connection lines, three at about 5.1 seconds and then 30 to 32 seconds apart.
- Observed 2026-11-09 for a device that stays linked and stops answering: a host rule dropped every packet from the device while the link stayed up and was removed about 11 minutes later. One read error line appeared at the onset (the time at which the rule was added was not recorded, so the delay between the rule and the line is not known), the records went INVALID holding their value, and the failed-connection lines came three times 5.12 seconds apart and then 30.5 to 32.3 seconds apart, 24 in all and none for each poll; each failed attempt took about 3 seconds, so the interval of ten times the attempt was about 30 seconds, and the 60-second cap was not reached. The records were valid at the first attempt after the rule was removed. Reaching the cap needs attempts longer than 6 seconds, which this test did not produce.
- Observed 2026-11-09 during a cable pull when the retry interval was already about 30 seconds: `asynEnable` and `asynAutoConnect` set to 0 and then 1 with the port address -1 restarted the five-second spacing (the next attempt came 5.4 and 5.6 seconds after the previous one, then three attempts at about 5 seconds, then 30 seconds); the same `asynEnable` with the device address 0 did not (the next attempt came 30.3 seconds later), because address 0 is a device address and the port-level connection is address -1. The command with address 0 for auto-connect was not tried. The commands were sent to the IOC console through its socket.
- Observed 2026-12-04 on the same TC-32 by the session that has the device (record: `docs/tcmd_real_device_verification.md` in the `tcmd` repository, commit 543f4cd), with measComp 1612c38 and ULDAQ 5bf26d9 (`libuldaq.so.1.2.2` SHA-256 `606354481400d6252c0037387ddb4eca140795d6cbf324dac578040008b6121e`, the same at the start and at the end). In its section "Loss and recovery with read-only records", with database copies that write no setting to the unit and one IOC process through all the losses: an IOC started with the unit powered off made connection failures only, five attempts 4.1 to 5.1 seconds apart and then about 41 seconds apart, and no read error line; each of three power-offs of about 2 minutes and one cable pull of 5 minutes 26 seconds gave one read error line with `err=7` and then failed-connection lines with `err=98`, three attempts 5.1 seconds apart and then 30.2 to 32.3 seconds apart; in every case 32 of 32 channels were valid again without an IOC restart. In its section "Outage of 2 h 27 min", with the cable out and the unit powered for 2 hours 27 minutes there were 284 failed connection attempts, all `err=98`, the first three 5.1 seconds apart and then 31.3 seconds apart on average and 32.5 seconds at most, none reaching 60 seconds; the IOC process was unchanged (resident size 24720 to 24768 kB, 38 threads, 39 file descriptors) and the log grew from 100493 to 132185 bytes; 32 of 32 channels were NO_ALARM within 2 seconds of the operator's message that the cable was back, and the driver writes no log line at a successful reconnect. In its section "Sensor removed and input disabled on channel 0", run after an IOC start with the unit powered off, a thermocouple removed from channel 0 read -9999 with a LOLO MAJOR alarm at the next 2-second observation and left the other 31 channels unchanged. The intervals agree with the ten-times rule for attempts of about 3 seconds. This is the report of that session; the measComp session did not repeat it.
- Observed 2026-12-04 by the measComp session on the same TC-32 with the installed measComp 1612c38 and ULDAQ 5bf26d9, a 150-second IOC with read-only database copies: 32 of 32 channels valid with no alarm (28.29 to 37.90 degrees Celsius), no read error line and none for channels 32 to 63, `LastErrorMessage` empty.
- Not verified on hardware: the 60-second cap, which needs attempts longer than 6 seconds; a power-off of several hours; and the effect of a silent device on a second port, which needs a second device.

##### GitHub Projection

Title: Keep a silent network device from stalling the other ports of the IOC
Labels: bug
GitHub Milestone: Network thermocouple acquisition (milestone 2)
Observed State: closed
Observed Labels: bug
Observed Milestone: Network thermocouple acquisition (milestone 2)
Last Compared: 2026-11-08T09:41:22Z; remote updated at 2026-11-08T09:31:22Z

#### M2 - Persistent Read Error Logging

Origin: 9c39e49 / M2
Identity History: none
GitHub Issue: [#12](https://github.com/jeonghanlee/measComp/issues/12)
Status: Complete

##### Summary

A TC32 channel outside the common-mode range makes `ulTIn()` return `ERR_CMR_EXCEEDED` on every read, and the poller calls `reportError()` for the channel on every poll: with the fixture reporting the condition on every channel, the IOC printed 3,040 error lines in about five seconds while the records stayed INVALID with their last value.

##### Scope

Report a thermocouple channel's read error once when its status changes, with the channel number in the line, and once when the channel returns to normal at the same error trace level, keeping the per-channel INVALID status on every poll and the open-thermocouple value. The per-channel state starts over when the port connects and when a channel leaves the thermocouple type.

Out of scope: Connection errors, the open-thermocouple value, the other read calls of the poll loop, of which only the analog input reads print on every poll and which M9 tracks, and Windows verification.

##### Completion Criteria

- A persistent condition on a channel produces one error-level line naming the channel when it starts and one error-level line naming the channel when it ends, not one line per poll.
- The channel's record is INVALID while the condition lasts and recovers its value and severity afterwards.
- `LAST_ERROR_MESSAGE` names the condition while it lasts.
- When the port reconnects while the condition lasts, the channel reports it again once.
- A shipped case drives the condition from the TC32 fixture and counts the lines, it fails on the driver before this change, and the existing cases pass unchanged.
- The linked issue is observed closed, or Closure Evidence records a dated exception limited to issue closure.

##### Dependencies And Decisions

- None. No work or external gate must complete first.
- Decision Date: 2026-11-08. The owner assigned this work to the Network thermocouple acquisition milestone, GitHub milestone 2.
- Decision Date: 2026-11-08. The owner chose one line per channel, each naming its channel, over one device-level line: a condition on all 32 channels prints 32 start lines and 32 end lines once, and the operator sees which channel to inspect.
- Decision Date: 2026-11-08. The owner chose to change only the temperature read and to register the same pattern in the other poll-loop reads (`DIn`, `CIn`, `AIn` and the scan status calls) as backlog row M9, because the issue and its verification are scoped to the temperature read and each other read needs its own fixture condition.
- Decision Date: 2026-11-08. The owner chose to print the end line at the error trace level, so that the start and the end appear under the documented trace mask; the existing device-level line "Device returned to normal status" stays at its driver I/O level.
- Decision Date: 2026-11-08. The owner chose to do this work before M3, as work ordering and not as a behavioral constraint: M3 reads the channels with one `ulTInArray()` call and takes the per-channel result from the -9999 and -7777 values, so the state and the line output of this work are kept apart from the read call, and M3 calls them once per channel.

##### Implementation Plan

Plan Status: accepted
Plan Acceptance: 2026-11-08; accepted by the owner after three third-person and three second-person review passes, with one line per channel, only the temperature read, an error-level end line and M2 before M3.
Implementation Authorization: 2026-11-08; implement and verify the accepted plan items 1 to 5.
Superseded Plan Artifacts: none

1. `tests/TC32.pm`: replace the single temperature value that the response repeats for every channel with a per-channel value table, add a persistent common-mode condition for selected channels by returning the value -7777 for them, which the earlier measurement showed ULDAQ reports as the common-mode error (`ERR_CMR_EXCEEDED`), switched on and off while the fixture runs, and describe both in the module's POD. The shipped fixture has neither today, and the existing cases keep one value for all channels. Verified by T1 and T2.
2. `tests/reconnect_ioc.cpp`: add a command that prints `LAST_ERROR_MESSAGE` read through the public asyn interface, because the test IOC does not load the device template that carries that record. Verified by T1.
3. `measCompApp/src/drvMultiFunction.cpp`: add one method that takes a channel and its read status, keeps the last status of every temperature channel and decides whether a line is due, apart from the read call. In the temperature loop call it instead of `reportError()`. A changed failure status goes through `reportError()` with the channel number in its text, which also writes `LAST_ERROR_MESSAGE`. The return of a failed channel to normal prints one error-level line directly with `asynPrint()` and leaves `LAST_ERROR_MESSAGE` alone, so a channel that recovers beside a channel that still fails does not replace the message that names the failure; the existing clearing at the end of a poll that is entirely normal stays. Keep `setParamStatus()` on every poll, the open-thermocouple handling and the connection-error path; clear the state when the port connects and when the loop skips a channel because its type is not thermocouple. Verified by T1 and T2.
4. `tests/test_reconnect.pl`: add the case `read-error`. It switches the condition on for channels 0 and 31, the two channels that have temperature records in the test IOC, counts the driver's lines over a window of at least 8 seconds, which holds at least 100 polls at the measured rate of about 19 polls per second, requires one start line per channel, INVALID records with the held value, `LAST_ERROR_MESSAGE` naming the condition and no further lines, forces a reconnect while the condition lasts and requires one new start line per channel, then switches the condition off on one channel and requires one end line for it, the other channel still INVALID and `LAST_ERROR_MESSAGE` still naming the condition, and finally switches it off on the other channel and requires its end line and recovered records. The IOC must exit normally. Verified by T1.
5. `docs/reconnection.md` and `tests/README.md`: describe the once-per-change reporting and its trace level, the new case with its command and duration, its original-behavior control and one negative control for each rule: report on every poll, keep the state across a reconnect, and print the end line through `reportError()`. Add a section "Static checks" to `tests/README.md` that gives the commands for the syntax and POD check of the four Perl files, their usage checks and the module availability check, run on Debian 13 and in the Rocky 8 image, and for the `g++ -fsyntax-only` compile of the changed C++ files in the Rocky 8 image; later work units refer to it. Verified by T2 and T3.

The state reset for a channel that leaves the thermocouple type has no network fixture that changes the channel type, so it is checked by reading the loop only and the result records that limit.

##### Test Plan

| Label | Layer | Method | Environment | Expected Result |
| --- | --- | --- | --- | --- |
| T1 | Integration | Run `read-error` three times on the changed driver. Build the driver before this change with the final tests and run the case on it. Build the three negative controls of `tests/README.md` once each. | Common integration environment; the TC32 fixture with the common-mode condition | The Completion Criteria hold in all three runs; the driver before this change fails the line-count assertion; each negative control fails its named assertion. |
| T2 | Regression | Run the 27 existing cases and the exit loop with the README commands, the Perl checks on Debian 13 and in the Rocky 8 image and the compile of the changed C++ files in the Rocky 8 image with the commands of the README section "Static checks". | Same environment; Perl 5.40.1 and 5.26.3 | All pass with normal IOC exit and their recovery deadlines unchanged. |
| T3 | Review | Read the changed `docs/reconnection.md` and `tests/README.md` as the operator who sets up the case. | Repository documents | The reporting rule, the trace level, the command, the controls and the static checks are described. |

##### Verification Results

| Label | Observed At | Environment | Result | Evidence |
| --- | --- | --- | --- | --- |
| T1 | 2026-11-09T01:15:19Z to 01:17:17Z | Debian 13; real IOC, Base 7.0.10, asyn 4.45.0, patched ULDAQ 1.2.2; one TC32 fixture with channels 0 and 31 returning -7777 | Pass: `read-error` in three runs on the changed driver (the README command and two more) passes its 13 assertions. In an 8.1-second window of 154 to 157 polls the driver prints 2 error lines, one for channel 0 and one for channel 31, both with error 107 and "Common-mode voltage range exceeded"; the records stay INVALID with 22.5; an injected `bad-size` fault on channel 31 prints a line with error 9 and then a line with error 107; after a forced connection error and reconnect each channel reports once more; the return to normal prints one line per channel and `LAST_ERROR_MESSAGE` keeps naming channel 31 until channel 31 also recovers, then clears. The driver before this change, with the same tests, fails `read error reported once per channel` with 308 lines in 154 polls. The control `read-error-every-poll` fails the same assertion, `read-error-ignores-code-change` fails `a different error on a failing channel is reported again`, `read-error-keeps-state` fails `read error reported again once per channel after reconnect` with one line for channel 31, and `read-error-end-sets-message` fails `LAST_ERROR_MESSAGE keeps naming the failing channel`. The restart of the channel state when a channel leaves the thermocouple type is not exercised, because no fixture changes the channel type; it was checked by reading the loop only. | `work/m2-read-error/r3/`: `block7.out`, `read-error-fixed-*`, `var-*-run` |
| T2 | 2026-11-09T01:06:16Z to 01:26:00Z | Same environment; Perl 5.40.1 and 5.26.3; Rocky 8 image | Pass: the 14 earlier cases pass 995 assertions, the 4 MAC cases 35, the 8 endpoint cases 45 and `silent-device` 8, with every IOC exit 0 and their recovery deadlines unchanged; the exit loop passes 150 of 150; the commands of the README section "Static checks" pass on the host and in the Rocky 8 image, including both usage checks that print `exit 2`, and `drvMultiFunction.cpp` and `reconnect_ioc.cpp` compile there without error. | `work/m2-read-error/r3/`: `block0.out` to `block6.out`, `loop.out`, `static0.out`, `static1.out` |
| T3 | 2026-11-08 | Repository documents in the working tree of this verification | Pass: `docs/reconnection.md` describes the once-per-change lines, their trace level, the INVALID records, the `LAST_ERROR_MESSAGE` rule, the restart at a reconnect and the reads that are not covered; `tests/README.md` gives the `read-error` command and its duration of about 25 seconds, the original-behavior control, four negative controls and the Static checks commands. Every command in the text was executed in the run above and the duration was measured at 21 to 22 seconds. | `docs/reconnection.md` section Persistent thermocouple read errors; `tests/README.md` sections Read error case and Static checks |

Source identity of the run: `drvMultiFunction.cpp` SHA-256 `41861dc736de48e1eacbc1e222e8a5ddb1b27fbf6ef4360b1ebe92e32717404a`; `test_reconnect.pl` `3ff52cd40872327435179c330e18e09d4b8434f104565008237c6f5c8b5498e4`; `reconnect_ioc.cpp` `278377dce6b083681ae57be6185ffdcb6c80d6a71d63998761177ca8b860b005`; `TC32.pm` `f80ff25179f1d64d71fcfc78ef5bcee42e472efbe1fcee1ee34a720d2eb287dc`; `E1608.pm` `621e8daa6c1cad55010dcaa381c3f4722913054c83585d60ab3c1d91f791f930`; `build_reconnect.pl` `c9f049c2ba64934b717e0d27b49fcdd0941cfc472c1ef1da0bb993351478a400`; `exit_loop.bash` `5f4a0f6085a08021f94508424297302de8913745de940d53c2d59786f96f9826`; `tests/README.md` `27768c58266ef04a15ae1ce8698d1fa63f6523415d9288fb91eebab074e59c0f`; `docs/reconnection.md` `6a5979e3faa44e0144f24cc10173a236a0c0f44bed1c41dc8de5de3f7ee71d8a`. No source file changed between the start of the run and these hashes, except that the introduction of the README section "Static checks" was reworded afterwards (`tests/README.md` SHA-256 `5b0e2ca3839187e86f205700275f4b7d494ffce6cf20611efa0009ad91f75fc5`); the extracted command blocks of the README, all ten, are byte-identical to the ones the run executed. The overview comment of the case in `tests/test_reconnect.pl` was reworded afterwards too (`test_reconnect.pl` SHA-256 `47e59cb18186b718e3a0658e0508b78d561dfc65fe6cffa180c78e65979b7112`); the difference to the file the run used is those three comment lines only, and `read-error` passed once more on it with 13 of 13 assertions. The driver before this change is the committed `07dc550` `drvMultiFunction.cpp` built with the final tests.

##### Closure Evidence

- Measured 2026-11-08 with the shipped harness and a temporary fixture variant returning the common-mode sentinel -7777: 3,040 lines in about five seconds, severity INVALID, value held at 22.5. The temporary variant is not in the repository, and `tests/TC32.pm` has no common-mode condition (read 2026-11-08). The plan assumed a poll every 50 ms; the measured rate with a TC32 fixture is about 19 polls per second, because each poll reads every channel, so the case uses an 8-second window and requires at least 100 polls.

- Landed: observed 2026-11-09T08:55:32Z after `git fetch`, `origin/site` is at commit 484166964308df93d2b98a5dffd27e5ca668c485, the same commit as the local `HEAD`, and the six paths changed by the implementation commit af3a71d (`measCompApp/src/drvMultiFunction.cpp`, `tests/TC32.pm`, `tests/reconnect_ioc.cpp`, `tests/test_reconnect.pl`, `tests/README.md`, `docs/reconnection.md`) show no difference between that commit and `origin/site`. Recheck with `git diff af3a71d origin/site -- <path>`.
- Issue: the owner delegated the issue operations on 2026-11-09; the body was synchronized with the implemented behavior and its five acceptance criteria were checked, a closing comment was posted and issue #12 was closed as completed at 2026-11-09T08:52:13Z. The read-back shows state CLOSED, label bug and milestone 2.
- Remaining behavior: the analog input reads of the poll loop still print an error on every poll; row M9 tracks them (corrected 2026-11-11: the digital input, counter and scan status reads already report once per outage). The device value -8888 means an open thermocouple: ULDAQ turns it into the data value -9999 with `ERR_OPEN_CONNECTION`, and the driver already reports -9999 without an error (read in the ULDAQ 1.2.2 source 2026-11-09).

- Observed 2026-11-09 on a real TC-32 by the session that has the device, builds of the commit 4884b71 in scratch copies and one IOC process for each run: with the open detection enabled an empty or cut input reads -9999 as a valid value with no error line, and with it disabled the same input reads ordinary temperatures, up to 1229 C for a cut thermocouple, as valid values with no alarm. A channel set to the disabled type through the asyn parameter `TEMPERATURE_SENSOR` with the ULDAQ value `AI_DISABLED` reads -11111 with no error line and the neighbouring channels do not change; writing the thermocouple type back restores it.
- Observed 2026-11-09 in the same runs: the device applied each change of the open detection about 14 seconds after the write, and in each of those changes the common-mode error of one channel appeared once, with the line `Calling TIn channel 0, err=107 Common-mode voltage range exceeded`, the record INVALID for one update and `LAST_ERROR_MESSAGE` set, and half a second later the line `Channel 0 read returned to normal` and the message cleared; no line repeated for each poll while the input stayed open, for more than three minutes. The cause of the device's report at the change is not known, so the once-per-change reporting and the return-to-normal line are observed on hardware, but a persistent common-mode input was not applied. A power-off of the device in this state recovered with the open detection in effect from the first update.
- The report appeared at each of five changes of the open detection, one of them after a reconnect, and never as a persistent condition.
- Not verified on hardware: a persistent common-mode input. The owner of the device declined the test on 2026-11-10 because it needs a voltage applied to an input to lift it outside the common-mode range, so the case of one line at the onset, the channel INVALID with its held value while the condition lasts, one line at the end and the other channels unaffected is covered by the fixture cases `read-error` and `temperature-array` and their negative controls only. Also not verified: whether the driver or the device kept the open detection across the power-off; the restore is separated only by a variant of the driver without it, which was not run.

##### GitHub Projection

Title: Report a persistent thermocouple read error once instead of on every poll
Labels: bug
GitHub Milestone: Network thermocouple acquisition (milestone 2)
Observed State: closed
Observed Labels: bug
Observed Milestone: Network thermocouple acquisition (milestone 2)
Last Compared: 2026-11-09T08:55:32Z; remote updated at 2026-11-09T08:52:13Z

#### M3 - Single Request Thermocouple Read And Acquisition Time

Origin: 9c39e49 / M3
Identity History: none
GitHub Issue: [#13](https://github.com/jeonghanlee/measComp/issues/13)
Status: Complete

##### Summary

The poller reads the TC32 and E-TC one channel per `ulTIn()`, which ULDAQ implements as a one-channel `tInArray()`, so each channel costs its own request under the process-wide mutex, the channels of one poll are read at different moments, and the driver never sets the asyn timestamp.

##### Scope

Read the thermocouple channels of the network TC32 (board type `ETH_TC32`) with `ulTInArray()` over each contiguous run of channels that share a temperature scale, one request per run per poll. Take each channel's result from the values the call fills in (-7777 for a common-mode error, -9999 for an open thermocouple, -11111 for a disabled channel) and pass it to the per-channel status method added for persistent read error logging. Call `updateTimeStamp()` once per poll so every channel carries the acquisition time, and add a `TSE` macro with the default 0 to `measCompTemperatureIn.template`.

Out of scope: The E-TC device, which keeps its per-channel reads and is registered as row M10, USB thermocouple boards, the default poll period, the posting of unchanged values and Windows.

##### Completion Criteria

- With all channels at one scale, one poll of the TC32 fixture issues one temperature request, counted from the fixture traffic against the digital read of the same poll. With channel 0 at Fahrenheit and channel 31 at Kelvin it issues three, for channel 0, channels 1 to 30 and channel 31.
- The channels keep their values in their own scales: 22.5 C reads 72.5 on the Fahrenheit channel and 295.65 on the Kelvin channel.
- A record scanned `I/O Intr` with `TSE=-2` takes the timestamp of its poll: the timestamp lies within two seconds of the current time, advances from one poll to the next, and is the same for the records of different channels in one poll.
- Within one request an open channel reads -9999 and stays valid, a common-mode channel is INVALID with its held value and a disabled channel reads -11111, without changing the other channels of the request.
- A transport error of a request fails every channel of that request, and a connection error disconnects the port as before.
- The `TSE` macro of the temperature template defaults to 0 and leaves the timestamp source of existing records unchanged.
- A shipped case checks these points and fails on the driver before this change, and the 28 existing cases pass with only the request selection of the fixture and the harness adapted.
- The linked issue is observed closed, or Closure Evidence records a dated exception limited to issue closure.

##### Dependencies And Decisions

- None. No work or external gate must complete first.
- Decision Date: 2026-11-08. The owner assigned this work to the Network thermocouple acquisition milestone, GitHub milestone 2.
- Decision Date: 2026-11-08. The owner ordered M2 before M3 as work ordering, not as a behavioral constraint: M2 added the per-channel value table to `tests/TC32.pm` and the method `reportTemperatureStatus()`, and this work gets each channel's result from the values of one `ulTInArray()` call and passes it to that method.
- Decision Date: 2026-11-09. The owner chose to change the TC32 only and to keep the E-TC on its per-channel reads, because no E-TC protocol fixture exists and a change that no test can exercise would ship unverified; the E-TC is registered as row M10 and the scope of the linked issue is narrowed to the TC32 when it is closed.
- Decision Date: 2026-11-09. The owner chose that only the network TC32 uses `ulTInArray()` and the USB boards keep `ulTIn()` for each channel, because the scope excludes USB thermocouple boards and no USB board is available for verification.
- Decision Date: 2026-11-09. The owner chose to add a `TSE` macro with the default 0 to the temperature template, so that a user can set `TSE=-2` in a database; without it the acquisition time could not be used.

##### Implementation Plan

Plan Status: accepted
Plan Acceptance: 2026-11-09; accepted by the owner after two third-person and one second-person review passes, with the TC32 only, the USB boards unchanged and a `TSE` macro with the default 0.
Implementation Authorization: 2026-11-09; implement and verify the accepted plan items 1 to 6.
Superseded Plan Artifacts: none

1. `tests/TC32.pm`: select the temperature fault on a request whose channel mask includes channel 31, not only on the mask `0x80000000` of a one-channel request, add `set_open(@channels)` and `set_disabled(@channels)` that return the device values -8888 and -9999 for the channels, and describe them in the POD. The existing cases keep their faults. Verified by T1 and T2.
2. `tests/reconnect_ioc.cpp`: load the temperature records of channels 0 and 31 and a third record for channel 1 with `TSE=-2`, and add a command that prints the value, severity, validity and timestamp of a record by name. The third record lets one request show an open, a common-mode and a disabled channel together. Verified by T1.
3. `tests/test_reconnect.pl`: change `channel_requests` of the `read-error` case and the end-of-poll request selection of `digital_window` to select the requests whose mask includes the channel, and add the case `temperature-array`. It counts the temperature requests of polls with all channels at one scale, then with channel 0 at Fahrenheit and channel 31 at Kelvin and checks the three masks and the converted values; requires the timestamp of each record to lie within two seconds of the current time and to advance between two polls, and the records of one poll to share it, so that a driver that never calls `updateTimeStamp()` fails; and switches an open channel 0, a common-mode channel 31 and a disabled channel 1 on in one request and requires -9999 valid, INVALID with the held value and -11111, with the other channels unchanged. It then forces a transport error on the temperature request and requires every channel to fail and the port to recover. The IOC must exit normally. Verified by T1.
4. `measCompApp/src/drvMultiFunction.cpp`: for board type `ETH_TC32` read each contiguous run of one scale with `ulTInArray()` and map the data values to a status for each channel: -7777 to `ERR_CMR_EXCEEDED`, -9999 to a valid reading of -9999 and -11111 to a plain value. Pass each channel's status to `reportTemperatureStatus()`. A call that fails for another reason fails every channel of the run, and a connection error leaves through the existing disconnect path. Call `updateTimeStamp()` once per poll before the callbacks. Keep the `ulTIn()` loop for the other boards, the forced callback, `setParamStatus()` and the meaning of `status` and `inputStatus`. Verified by T1 and T2.
5. `measCompApp/Db/measCompTemperatureIn.template`: add `field(TSE, "$(TSE=0)")` to the temperature record. Verified by T1 and T2.
6. `docs/reconnection.md` and `tests/README.md`: describe the single request per run of one scale, the per-channel meaning of the three device values, the acquisition time and the `TSE` macro, the new case with its command and duration, its original-behavior control and one negative control for each rule: one request per channel, no timestamp, the result taken from the call status, and one scale for all channels. Verified by T3.

The E-TC and USB paths are not changed and no test exercises them, so their unchanged behavior is checked by reading the diff only and the result records that limit.

##### Test Plan

| Label | Layer | Method | Environment | Expected Result |
| --- | --- | --- | --- | --- |
| T1 | Integration | Run `temperature-array` three times on the changed driver. Build the driver before this change with the final tests and run the case on it. Build the four negative controls of `tests/README.md` once each. | Common integration environment; the TC32 fixture with per-channel values | The Completion Criteria hold in all three runs; the driver before this change fails the request-count assertion; each negative control fails its named assertion. |
| T2 | Regression | Run the 28 existing cases and the exit loop with the README commands, the Perl checks and the compile of the changed C++ files with the commands of the README section "Static checks". | Same environment; Perl 5.40.1 and 5.26.3 | All pass with normal IOC exit and their recovery deadlines unchanged. |
| T3 | Review | Read the changed `docs/reconnection.md` and `tests/README.md` as the operator who sets up the case. | Repository documents | The request rule, the device values, the acquisition time, the `TSE` macro, the command and the controls are described. |

##### Verification Results

| Label | Observed At | Environment | Result | Evidence |
| --- | --- | --- | --- | --- |
| T1 | 2026-11-09T17:16:54Z to 17:23:53Z | Debian 13; real IOC, Base 7.0.10, asyn 4.45.0, patched ULDAQ 1.2.2; one TC32 fixture with per-channel values | Pass: `temperature-array` in three runs on the changed driver (the README command and two more) passes its 19 assertions. With all channels at one scale a poll issues one temperature request with the mask `ffffffff` (58 to 59 polls and requests in the 3-second window); with channel 0 at Fahrenheit and channel 31 at Kelvin it issues three, with the masks `00000001`, `7ffffffe` and `80000000` (59 polls, 177 requests); the records read 72.5 and 295.65; the records of one poll share a timestamp, it lies within two seconds of the current time and advances by 1.01 seconds per second; the `TSE` field is 0 for the record loaded without the macro and -2 for the record that sets it; in one request the open channel reads -9999 valid, the disabled channel -11111 and the common-mode channel is INVALID with 22.5, and only channel 31 reports an error; a request that fails with a bad-size response and no connection error fails all 32 channels and leaves the port connected; after a forced transport error every channel fails and the port reconnects. The driver before this change, with the same tests, fails `temperature array one request per poll` with one request for each of the 32 channels. The controls `tin-per-channel` fails the same assertion, `tin-single-scale` fails `temperature array one request per scale run`, `tin-no-timestamp` fails `temperature array timestamp is the time of the poll`, `tin-run-failure` fails `temperature array request failure fails every channel and keeps the port connected`, `tin-tse-default` fails `temperature array TSE macro defaults to 0` with a default of -2, and `tin-call-status` fails `temperature array open channel reads -9999 and stays valid`. The E-TC and USB paths are not exercised by any test; their unchanged behavior was checked by reading the diff only. | `work/m3-array/r5/`: `block8.out`, `array-fixed-*`; `work/m3-array/r6/`: `var-*-run` |
| T2 | 2026-11-09T17:08:27Z to 17:22:23Z | Same environment; Perl 5.40.1 and 5.26.3; Rocky 8 image | Pass: the 14 earlier cases pass 995 assertions, the 4 MAC cases 35, the 8 endpoint cases 45, `silent-device` 8 and `read-error` 13, with every IOC exit 0 and their recovery deadlines unchanged; the exit loop passes 150 of 150; the commands of the README section "Static checks" pass on the host and in the Rocky 8 image, including both usage checks that print `exit 2`, and `drvMultiFunction.cpp` and `reconnect_ioc.cpp` compile there without error. A first full run failed the four digital cases, which is recorded in Closure Evidence, and the run recorded here is the repeat after the correction. | `work/m3-array/r5/`: `block0.out` to `block7.out`, `loop.out`, `static0.out`, `static1.out` |
| T3 | 2026-11-09 | Repository documents in the working tree of this verification | Pass: `docs/reconnection.md` describes the single request per run of one scale, the meaning of the values -9999, -11111 and -7777, the failure of a whole request, the acquisition time, the `TSE` macro with its default and the limit to a network TC32; `tests/README.md` gives the `temperature-array` command and its duration of about 20 seconds, the original-behavior control and six negative controls. Every command in the text was executed in the run above, the macro example is the string the test IOC uses, and the duration was measured at 17 to 18 seconds. | `docs/reconnection.md` section Thermocouple reads and acquisition time; `tests/README.md` section Temperature array case |

Source identity of the run: `drvMultiFunction.cpp` SHA-256 `7fdfcc9ceacfede45c28bad02897c511132f5f4210eec83d20a9a0cfdbd91e77`; `measCompTemperatureIn.template` `e25747a101a3bffbe9fce499ad6fac38593b91093a49d51a839d0093bc62f090`; `test_reconnect.pl` `ef688458c03839c51331087b9ee6ae0f1721273a288c2b5b1fea2edb2e2ac5d1`; `reconnect_ioc.cpp` `92b9fc2e50f150274855b4407ac1735c9f267de21dd0ca9da017347ff416c0d6`; `TC32.pm` `f293d2cb4798702afe3af0909db1d67fd1d5a1e27b8e96666ccbcf3797f5f3ac`; `E1608.pm` `621e8daa6c1cad55010dcaa381c3f4722913054c83585d60ab3c1d91f791f930`; `build_reconnect.pl` `c9f049c2ba64934b717e0d27b49fcdd0941cfc472c1ef1da0bb993351478a400`; `exit_loop.bash` `5f4a0f6085a08021f94508424297302de8913745de940d53c2d59786f96f9826`; `tests/README.md` `48211bdda2929e4f744b6c2a7951006052804133acbf190bbdb98f2a38ece4ca`; `docs/reconnection.md` `319bff5b75cf00aa7d9b5d98e82fd7be4368d81c675f1496e551f9fba2735020`. No source file changed between the start of the run and these hashes; the variants were run again from the same sources in `work/m3-array/r6/`. The driver before this change is the committed `ce193b1` `drvMultiFunction.cpp` built with the final tests.

##### Closure Evidence

- Found 2026-11-08 by reading `AiETc32::tIn()`, `AiETc32::tInArray()`, `AiETc::tInArray()` and the poller; not measured.
- Read 2026-11-09 in the ULDAQ 1.2.2 source: `AiETc32::tInArray` (`src/net/ai/AiETc32.cpp`) maps the device values -7777, -8888 and -9999 to the data values -7777, -9999 and -11111, throws `ERR_OPEN_CONNECTION` before `ERR_CMR_EXCEEDED` when both occur, and takes one scale and a contiguous range; `AiETc::tInArray` (`src/net/ai/AiETc.cpp`) does the same without the common-mode value. In this repository `tests/TC32.pm` selects its temperature fault by the request mask `0x80000000` and `channel_requests` of the `read-error` case counts masks equal to one channel bit; both assume one channel per request. The digital cases found the same assumption in `digital_window` of `tests/test_reconnect.pl` on 2026-11-09, which waits for a request with the mask `0x80000000` to mark the end of a poll; the first full run failed all four with "digital observation poll deadline exceeded".
- The first run of the control `tin-tse-default` passed all assertions instead of failing, because the control script ran every variant with the template of the repository and not with the variant's own copy; the script was corrected and all variants were run again (2026-11-09), which gave the results recorded under T1.

- Landed: observed 2026-11-09T17:31:46Z after `git fetch`, `origin/site` is at commit 95034aa8c14c760614d5578de94dcf169898ab37, the same commit as the local `HEAD`, and the seven paths changed by the implementation commit 01c2ecd (`measCompApp/src/drvMultiFunction.cpp`, `measCompApp/Db/measCompTemperatureIn.template`, `tests/TC32.pm`, `tests/reconnect_ioc.cpp`, `tests/test_reconnect.pl`, `tests/README.md`, `docs/reconnection.md`) show no difference between that commit and `origin/site`. Recheck with `git diff 01c2ecd origin/site -- <path>`.
- Issue: the owner delegated the issue operations on 2026-11-09; the title was narrowed to the TC32, the body was synchronized with the implemented behavior and the narrowed scope and its five acceptance criteria were checked, a closing comment was posted and issue #13 was closed as completed at 2026-11-09T17:30:19Z. The read-back shows state CLOSED, label enhancement and milestone 2.
- Remaining behavior: the E-TC and the USB boards still read one channel per request and keep the processing time as timestamp; row M10 tracks the E-TC, which needed a protocol fixture first; the fixture `tests/ETC.pm` exists since commit 4f9b411 of 2026-12-06.

- Observed 2026-11-09 on a real TC-32 by the session that has the device, with build 4884b71 and the same configuration for builds ce193b1 and 4884b71 over 60 seconds each: the mean poll period was 71.6 ms (839 samples) and 52.5 ms (1,142 samples) with the default pause of 50 ms, so the reading time of a poll fell from about 21.6 ms to about 2.5 ms; all 32 channels read valid temperatures. With `TSE=-2` on three records scanned every second the timestamps did not advance, and after `SCAN` was set to `I/O Intr` they were within a second of the wall clock, identical for channels updated together and advancing with every update. The cause of the first result is in asyn: `asynFloat64Average` sets the record time only for `I/O Intr` records (`devAsynFloat64.c`, `interruptCallbackAverage()` and `processAiAverage()`); the test IOC reproduced it with one record of each scan. The guide, the README and the criterion above were corrected to say so.
- Observed 2026-11-09 on the same TC-32 with scratch builds of 4884b71: for channels 2 and 31 set to Fahrenheit and to Kelvin, the value converted to Celsius matched the readings before and after within 0.05 K, and the neighbouring channels 1, 3 and 30 stayed in Celsius, so a scale in the middle and at the end of the range splits the request correctly; the Volts scale read a raw value and was not compared. For all 32 channels in Celsius the largest difference between the build before and the build after the change, read about a minute apart, was 0.072 K, against a spread of about 0.03 K of one channel over a few seconds. A run of 15 hours 36 minutes, from 2026-11-09 17:24 to 2026-11-10 08:59, covered the same TC-32 with the site IOC built against measComp 4884b71 (the driver code is the same at 217465f) and the 1.5.0 distribution with its vendor ULDAQ: one process without a restart, all 32 inputs fitted with sensors, the open detection enabled, Celsius, the alarm limits 0, 10, 45 and 60, and nobody touched the device or the IOC. `PollTimeMS` read every 10 seconds gave 5,579 samples, no failed read, a mean of 52.91 ms, a range of 51.90 to 53.73 ms and hourly means of 52.81 to 52.96 ms, so no drift. A channel access read of Ti0 to Ti31 every 60 seconds counted no MAJOR, MINOR or INVALID severity, no -9999 and no missing PV in 929 checks. The IOC log held no line of the driver, the device support or asyn and only three autosave writes. Channels 1 to 3 had 56,943 updates each between 25.5 and 29.9 C. At the end the process had used 824.5 seconds of CPU, about 1.5 percent, and 12.8 MB resident; the memory at the start was not recorded, so growth is not assessed.
- Observed 2026-11-09 for the default temperature template of this repository, whose records use `asynFloat64Average` and a one-second scan: at each change of the open detection or of the scale one record publishes a valid value that mixes the two states, such as -4720.89 and -8416.18 at an open detection change (a one-second average of -9999 and the real reading, checked by arithmetic) and 32.39 and 87.40 at a scale change. A site template that sets `DTYP` to `asynFloat64` and `MDEL` to -1 showed no mixed value at the same changes. The shipped suite at 4884b71 was run again on another host with another stack: 29 cases passed, the exit loop passed 150 of 150, and the 12 negative controls of the three fixes each failed at the assertion named in the README.
- Not verified on hardware: the Volts scale against a reference, the E-TC and USB boards, and an outage that lasts hours.

##### GitHub Projection

Title: Read all TC32 thermocouple channels in one request and stamp the acquisition time
Labels: enhancement
GitHub Milestone: Network thermocouple acquisition (milestone 2)
Observed State: closed
Observed Labels: enhancement
Observed Milestone: Network thermocouple acquisition (milestone 2)
Last Compared: 2026-11-11T09:20:12Z; remote updated at 2026-11-09T17:49:00Z

#### M4 - Thermocouple Device Diagnostics

Origin: 9c39e49 / M4
Identity History: none
GitHub Issue: [#14](https://github.com/jeonghanlee/measComp/issues/14)
Status: Complete

##### Summary

ULDAQ implements, and the driver does not expose, the cold-junction temperatures, the TC32 50 or 60 Hz rejection, the calibration table selection and the calibration dates of the network TC32 and E-TC.

##### Scope

For the network TC32 (board type `ETH_TC32`), expose four items. The cold-junction temperatures, 32 values without an EXP-32, are read once per poll with one `ulTInArray()` call over the cold-junction channels `0x80` to `0x80 + 31`, in Celsius. The rejection frequency (50 or 60 Hz) and the calibration table (factory or field) are set and read back through `ulAISetConfig()` and `ulAIGetConfig()` with `AI_CFG_REJECT_FREQ_TYPE` and `AI_CFG_CAL_TABLE_TYPE`, for the base bank and the expansion bank by channel address as the open thermocouple detection is, and are restored after a reconnect as that is. The factory and field calibration dates are read after each connection as the strings of `AI_CFG_CAL_DATE_STR` and `AI_CFG_EXP_CAL_DATE_STR`. The records are two new templates, `measCompTemperatureCJC.template` for each channel and `measCompTemperatureBank.template` for each bank, and only `TC32.substitutions` loads them.

Out of scope: The E-TC, whose counterparts are registered under row M10, other boards, alarm outputs, calibration itself and the expansion bank beyond what the shared code does for it.

##### Completion Criteria

- On the TC32 fixture one poll issues one cold-junction request for all 32 channels, and the cold-junction records show the fixture's value of each channel and follow a change.
- The rejection frequency and the calibration table are set from their records, whose states carry the values 1 and 2, and read back, each changes only its own bit of the device's measurement configuration byte beside the open thermocouple detection, and both are written again after a reconnect that lost the device's configuration.
- The factory date and the field date read after a connection are the fixture's: the factory date and the field date that the fixture holds for the base rejection frequency in effect at the connection. Both are read again after a reconnect, and the field date does not change when the rejection frequency is changed without a reconnect.
- A value other than the two valid ones, written to the rejection frequency or the calibration table, is rejected and changes neither the device nor the readback.
- A failed cold-junction read marks only the cold-junction records and does not change the temperature records.
- The TC32 fixture implements the cold-junction command and configurable calibration dates, a shipped case checks each item, it fails on the driver before this change, and the 29 existing cases pass unchanged.
- No template used by another board changes, and `TC32.substitutions`, which both the USB and the network TC-32 load, is unchanged.
- The linked issue is observed closed, or Closure Evidence records a dated exception limited to issue closure.

##### Dependencies And Decisions

- None. No work or external gate must complete first.
- Decision Date: 2026-11-08. The owner assigned this work to the Network thermocouple acquisition milestone, GitHub milestone 2.
- Decision Date: 2026-11-09. The owner chose to change the TC32 only and to move the E-TC counterparts to row M10, because no E-TC protocol fixture exists; the scope of the linked issue is narrowed to the TC32 when it is closed.
- Decision Date: 2026-11-09. The owner chose new templates loaded by `TC32.substitutions` only, because the existing temperature template is shared by the E-TC and the USB boards, whose databases would otherwise gain records for values they do not have. The choice of the file that loads them is replaced by the decision of 2026-11-10 below.
- Decision Date: 2026-11-09. The owner chose to read the cold-junction temperatures on every poll as the issue asks; the cost is one more request per poll, to be reviewed against the poll time measured on a real TC32.
- Decision Date: 2026-11-09. The owner chose the string items for the calibration dates because they are the documented public items of ULDAQ.
- Decision Date: 2026-11-09. The owner chose to publish the calibration dates as ULDAQ returns them: ULDAQ picks the field date of the base bank at the connection from the rejection frequency the device reports then, and keeps it until the next connection, so the published field date can lag a setting that the driver restores after the connection; the limit is documented and the case checks it. Forcing a second connection to realign the date was rejected as heavier than the date is worth.
- Decision Date: 2026-11-10. The owner chose a new substitutions file for the new records, loaded only for the network TC32 through a commented line in `iocBoot/iocTC32/st.cmd` that the operator enables, and `TC32.substitutions` stays unchanged, because `iocBoot/iocTC32/st.cmd` loads `TC32.substitutions` for the USB and the network TC-32 alike (`boardFamily_` is `USB_TC32` for both), so new records in it would also appear on a USB TC-32, where the driver rejects their writes.
- Decision Date: 2026-11-10. The owner chose to state, as a limit of the real-device check, that the real unit returns the same string for the factory and the field date (Closure Evidence, 2026-11-10), and to keep the fixture requirement that the two dates differ.

##### Implementation Plan

Plan Status: accepted
Plan Acceptance: 2026-11-10; accepted by the owner after the placement of the new records and the date limit were decided and the plan text was revised accordingly, and after the cold-junction request was read on the real TC32; no separate review pass was held before acceptance.
Implementation Authorization: 2026-11-10; implement and verify the accepted plan items 1 to 6.
Superseded Plan Artifacts: none

1. `tests/TC32.pm`: implement the cold-junction command `0x13`, whose payload is the base and expansion channel masks and whose answer is one float for each requested channel, from a per-channel cold-junction table with a default and a method to set a channel; reject a request for the expansion; make the calibration dates of the commands `0x3A` (the factory dates of the base and the expansion) and `0x3C` (four field dates: base at 60 Hz, base at 50 Hz, expansion at 60 Hz, expansion at 50 Hz) configurable, all different; describe both in the POD. The measurement byte of `0x18` and `0x19` already holds the bits of the open detection, rejection and calibration table. Verified by T1 and T2.
2. `tests/reconnect_ioc.cpp` and `tests/build_reconnect.pl`: load the new templates for the two test channels and bank 0 from the directory of the temperature template, print the string value of a record by name, add a command that writes the rejection frequency or the calibration table through the asyn parameter with any integer so that a case can write an invalid value, and add the two new templates to the input list whose hashes the builder records. Verified by T1.
3. `measCompApp/src/drvMultiFunction.cpp`: add the parameters for the cold-junction value, the rejection frequency, the calibration table and the calibration date strings. For `ETH_TC32` read the cold-junction channels once per poll after the temperature read; a cold-junction failure sets only its own parameters to error and is reported once for each change, and a connection error leaves through the existing disconnect path. Write the rejection frequency and the calibration table with the bank index of `setOpenThermocoupleDetect`, keep the written values and write them again in `restoreTemperatureConfig()`. The values are the ULDAQ enumerators, which start at 1: rejection 1 for 60 Hz and 2 for 50 Hz, calibration table 1 for factory and 2 for field. Reject any other value with an error before the device is touched, because `ulAISetConfig()` casts the value without a check and the TC32 treats every value but 50 Hz and the field table as 60 Hz and the factory table. As `thermocoupleType_` is, leave both parameters out of the early parameter update of `writeInt32()`, so that a readback changes only after a successful write. The settings act only for board type `ETH_TC32`, because `boardFamily_` is `USB_TC32` for the USB TC-32 too, and a write on another board is rejected. and read the settings and both dates after each connection and publish the dates as ULDAQ returns them. Verified by T1 and T2.
4. `measCompApp/Db/measCompTemperatureCJC.template`, `measCompApp/Db/measCompTemperatureBank.template` and a new `measCompApp/Db/TC32Network.substitutions`: the cold-junction record for each channel; the rejection frequency, calibration table and the two date records for each bank. The new file is loaded only for the network TC32, by a commented line in `iocBoot/iocTC32/st.cmd` that the operator enables, and `TC32.substitutions` is not changed. Verified by T1, T2 and a check that `TC32.substitutions` and every other substitutions file are unchanged.
5. `tests/test_reconnect.pl`: add the case `temperature-diagnostics`. It counts the cold-junction requests of polls and checks their mask, compares the cold-junction records with distinct fixture values for channels 0 and 31 and follows a change, sets the rejection frequency and then the calibration table and checks the bits of the measurement byte beside an open detection that was set before, forces a connection error with the device configuration reset and requires both bits and the readbacks to come back, compares the factory and field date strings with expected strings built from the fixture's fields in the same format, which is the local time formatted with `%c`, and checks the field date in three steps: it is the 60 Hz date at the first connection, it stays when the rejection frequency is set to 50 Hz without a reconnect, it stays the 60 Hz date after a reconnect that lost the device configuration even though the 50 Hz setting is restored, and it becomes the 50 Hz date after a reconnect that kept the device configuration. It requires the IOC to exit normally. It writes 0 and 3 to each setting through the new command and requires both writes to be rejected with the device byte and the readback unchanged. It also makes the cold-junction read fail with the fixture's `bad-size` fault on the command `0x13` and checks that only the cold-junction records go to error and the temperature records keep their values and severity. Verified by T1.
6. `docs/reconnection.md` and `tests/README.md`: describe the four items, the bank semantics, the Celsius unit of the cold-junction records, the date format (local time formatted with `%c`), the limit that the field date follows the rejection frequency at the connection, the new templates and the case with its command and duration, its original-behavior control and one negative control for each rule: no cold-junction read, no restore of the settings after a reconnect, swapped factory and field dates, a cold-junction failure that also marks the temperature records, and passing an invalid value to the device. Verified by T3.

The expansion bank goes through the same code by channel address and is not exercised, because the fixture models a TC32 without an EXP-32; the result records that limit. Whether the device keeps the rejection frequency and calibration table across a power cycle is a property of the hardware and is not tested here. The real TC32 that was read returns the same string for the factory date and the field date, so a check on that unit can show only that the date is read and published; the fixture, whose dates differ, is what tells the two apart.

##### Test Plan

| Label | Layer | Method | Environment | Expected Result |
| --- | --- | --- | --- | --- |
| T1 | Integration | Run `temperature-diagnostics` three times on the changed driver. Build the driver before this change with the final tests and run the case on it. Build the five negative controls of `tests/README.md` once each. | Common integration environment; the TC32 fixture with the cold-junction command and configurable dates | The Completion Criteria hold in all three runs; the driver before this change fails the cold-junction request assertion; each negative control fails its named assertion. |
| T2 | Regression | Run the 29 existing cases and the exit loop with the README commands, the Perl checks and the compile of the changed C++ files with the commands of the README section "Static checks". | Same environment; Perl 5.40.1 and 5.26.3 | All pass with normal IOC exit and their recovery deadlines unchanged. |
| T3 | Review | Read the changed `docs/reconnection.md` and `tests/README.md` as the operator who sets up the case. | Repository documents | The four items, the bank semantics, the units, the templates, the command and the controls are described. |

##### Verification Results

| Label | Observed At | Environment | Result | Evidence |
| --- | --- | --- | --- | --- |
| T1 | 2026-11-10T21:01:10Z to 21:04:31Z | Debian 13, Perl 5.40.1; the real IOC built by `tests/build_reconnect.pl` against EPICS Base 7.0.10, asyn 4.46.0 and the ULDAQ 1.2.2 of the 1.5.0 distribution, which records uldaq-env a5094ec for it (the library was not rebuilt, and its TCP receive patch was not checked here); one TC32 fixture with the cold-junction command and six different calibration dates | Pass: `temperature-diagnostics` in three runs on the changed driver, 23 of 23 assertions each, IOC exit 0; the driver of HEAD (SHA-256 `7fdfcc9ceacfede45c28bad02897c511132f5f4210eec83d20a9a0cfdbd91e77`) with the final tests fails `temperature diagnostics one cold-junction request per poll` (58 polls, 0 requests); the seven negative controls of `tests/README.md` for this case (the plan named five; two more were added) each fail the assertion named for them, written before the run | The run directories of this session; the source identity below |
| T2 | 2026-11-10T20:48:15Z to 21:00:54Z; Rocky 8 checks 2026-11-11 about 04:40Z | Debian 13, Perl 5.40.1; Rocky 8.10 image `jeonghanlee/rocky8-epics:1.1.0` (digest `9f814c9189370ec637cd4ae736f09bd3dcfdb6c5eb33c5b63547aebe9378770c`; Perl 5.26.3, g++ 8.5.0, EPICS distribution 1.3.0, asyn 4.46.0) | Pass | Done: 30 cases (the 29 earlier and the new one) pass 1,138 assertions with every IOC exit 0; `endpoint-same-ip` 150 of 150 runs; `perl -wc` and `podchecker` of the four Perl files, the module list and the usage exits (0, 0, 2, 2) pass. In the Rocky 8 image with the repository mounted read-only and the network off, `perl -wc` and `podchecker` of the four Perl files pass, no module of the list is missing and the usage exits are 2 and 2; `g++ -fsyntax-only` of `drvMultiFunction.cpp` and `reconnect_ioc.cpp` reports no error and, besides the expected `rset` warnings, two missing-initializer warnings of `iocshFuncDef::usage` on the lines of `configFuncDef` and `showDevicesFuncDef` that predate this change. Limit: the README names the image 1.2.2 with asyn 4.45 as its base; the check ran on the image 1.1.0 with asyn 4.46, and the image 1.2.2 (digest `507b995d50e4`) is on the host but was not used |
| T3 | 2026-11-10T22:49:01Z | Repository documents in the working tree | Pass: the changed passages of `docs/reconnection.md` and `tests/README.md` were read from the seat of an operator in two second-person passes by delegated readers. The 1st read three excerpts and found 8 must-fix and minor items; 11 of its findings were applied after the owner's ruling and the rest were ruled out as coming from the missing context of the excerpts or as wording additions. The 2nd read both complete documents first line to last, checked every name, command, number and path against the files and the real runs of this session, and found no must-fix and no minor finding; it left three info observations, of which the owner had one corrected: the duration of the case, about 25 s, which the runs measured as 14 and 15 s, now reads about 15 s | The 2nd pass read `docs/reconnection.md` SHA-256 `3bee05fe13b59befa85519a68aee3f55f99704b83e33c4abffa758bf3109d7af` and `tests/README.md` `955e67bdf0e1e76a122a4da8ebf9c24a3396e03893d2eb26bdca8818c2cba22d`; after the one-number correction `tests/README.md` is `459d417bd5a3525bbe08e5bdd4abaa94169060ad23adedf29eb066bf9ff2815f` and `docs/reconnection.md` is unchanged |

Source identity of the run: `tests/test_reconnect.pl` SHA-256 `58cd851b913fa624dae0b7713e315d08747340957a5b7c080e5506fba091af84` (the final file, `b7518f8e054f9bb3dc5a8a04e11c18d96ddcd5b0b7a59eb51fda920183ef99ef`, differs only in the condition of the assertion that names the cold junction in `LAST_ERROR_MESSAGE`, which passed for any text before; the 30 cases pass 1,138 assertions and `endpoint-same-ip` 150 of 150 runs on the final file); `tests/TC32.pm` `3a84e5a52e73a14e7cb78fe4904b194f9486d08832e15bbc68b6e93dff598e24`; `tests/E1608.pm` `621e8daa6c1cad55010dcaa381c3f4722913054c83585d60ab3c1d91f791f930`; `tests/build_reconnect.pl` `bb6f160dad324420c82d664af2e56e389689856eeda8a85f60009a66590190b7`; `tests/reconnect_ioc.cpp` `4c059fd9eb2445abe913ebacc9d8377ffda635ffd4b4641d97df1a98965e37fd`; `tests/exit_loop.bash` `5f4a0f6085a08021f94508424297302de8913745de940d53c2d59786f96f9826`; `drvMultiFunction.cpp` `6c013fdb2cb252615731ae0ec008ecbf5a08d28aa15e7ae92656924e9ac5896e`; `measCompTemperatureIn.template` `e25747a101a3bffbe9fce499ad6fac38593b91093a49d51a839d0093bc62f090`; `measCompTemperatureCJC.template` `ad036cdbc4d28aa4b6c645135dd20ed421f0f9b08a814d06ae182c58c8f29cc9`; `measCompTemperatureBank.template` `524343c4d2b05e6a9beaef4fdabf2f9bf527bcd5cf1fa96161c4cb51b76d6b06`; `TC32Network.substitutions` `af947bd984c8c16934637724676504e146e747ae328612a1c45245475c377dda`. The input hashes that the builder recorded for the regression build equal the hashes of the nine files it lists. The final driver adds one statement, which returns from the cold-junction read when the device reports no temperature channels; the 30 cases and the exit loop (150 of 150) were run again on it and passed, while the negative controls, the original-behavior control and the read-only real-device read ran on the driver `ea97fb69` that lacks this statement, and no case reaches the statement.

##### Closure Evidence

- Found 2026-11-08 by reading the ULDAQ `AiETc32` and `AiETc` implementations against the driver; not measured.
- Read 2026-11-09 in the ULDAQ 1.2.2 source: the rejection frequency, the calibration table and the open thermocouple detection are the bits `filter`, `cal` and `otd` of one byte for each bank, read and written whole by `CMD_MEASURE_CONFIG_R` and `CMD_MEASURE_CONFIG_W` (`src/net/ai/AiETc32.cpp`); the cold-junction channels are read with `CMD_CJC_MULTI` (`0x13`) at the channel numbers offset by `0x80`, 32 of them without an EXP-32; the public date items are `AI_CFG_CAL_DATE_STR` and `AI_CFG_EXP_CAL_DATE_STR`. `tests/TC32.pm` has no `0x13` and returns constant dates for `0x3A` and `0x3C`.
- Read 2026-11-09 in the ULDAQ 1.2.2 source: `AiETc32::initialize()` reads the dates once per connection and picks the base field date from the base rejection frequency reported then (`mTc32FieldCalDates[1]` at 50 Hz, `[0]` at 60 Hz), and `getCfg_CalDateStr()` returns that stored value as `strftime("%c")` of the local time; the expansion field date is chosen from the expansion rejection frequency at each call.
- Read 2026-11-09 for the input side: `ulAISetConfig()` casts the written value to `AiRejectFreqType` or `AiCalTableType` without a range check (`src/ulc.cpp`), the enumerators are 1 and 2 (`AI_RFT_60HZ`, `AI_RFT_50HZ`, `AI_CTT_FACTORY`, `AI_CTT_FIELD` in `src/uldaq.h`), and `AiETc32::setCfg_RejectFreqType()` and `setCfg_CalTableType()` store every other value as 60 Hz or the factory table. In `drvMultiFunction.cpp` the thermocouple type template states carry the ULDAQ values (`ZRVL` 1 for Type J), `writeInt32()` updates every parameter before the device write except `thermocoupleType_`, and `boardFamily_` is `USB_TC32` for both `USB_TC32` and `ETH_TC32`.
- Observed 2026-11-10 on a real TC-32 by the session that has the device, with a read-only probe of the 1.5.0 distribution's vendor ULDAQ that used only `ulAIGetConfig()`, `ulAIGetConfigStr()` and `ulTInArray()` and wrote nothing to the device: `ulTInArray()` over the channels `0x80` to `0x9F` in Celsius returned 32 values in one call, 10 of 10 calls succeeded with a mean of 0.97 ms, and the values lay between 29.4 and 30.5 C, rising with the channel number, while the thermocouple channels read 27 to 36 C at the same time; one cold-junction channel alone (`0x80`) took 0.67 ms, and the call over channels 0 to 31 took 1.01 ms, so one more request for each poll costs about 1 ms of device time here, and the cost on the driver side was not measured. The settings read back were rejection frequency 1 (60 Hz), calibration table 1 (factory) and open detection 2 (enabled). `AI_CFG_CAL_DATE_STR` returned the same string for the factory date (index 0) and the field date (index 1) of this unit, so a real unit of this kind cannot show the difference that the fixture dates are meant to show. Not tested: writing the rejection frequency or the calibration table, the expansion bank, and what the device keeps over a power cycle.
- Read 2026-11-10 in the ULDAQ source (`src/net/ai/AiETc32.h` and `AiETc32.cpp` of the `uldaq` repository at e1b9c47, whose latest tag is v1.2.0; the 1.5.0 distribution carries 1.2.2): the measurement byte of each bank holds `otd` in bit 0 (1 disables the detection), `filter` in bit 1 (1 is 50 Hz) and `cal` in bit 2 (1 is the field table), and `initialize()` reads the dates once and picks the base field date from the rejection frequency that the device reports then.
- Captured 2026-11-10 on a real TC32 with a send and receive logging shim on the read-only probe: the cold-junction request `0x13` carries the payload `ffffffff00000000` for the 32 channels and `0100000000000000` for one, and is answered with one little-endian float for each channel (128 bytes for 32); `0x3A` returns 12 bytes and `0x3C` 24 bytes of six-byte dates, the unit's date bytes being `15 03 0b 03 26 13`, which is 2021-03-11 03:38:19. The fixture was compared with these frames in 15 checks (lengths, byte order, refusal of an expansion mask, date shape and setters) and all passed.
- Observed 2026-11-10T20:52Z to 20:54Z on the same real TC32 with the driver of the working tree (a scratch build, only the new records loaded, so that no existing `PINI` record wrote to the device): `<channel>ColdJunction` of channels 0, 1, 2, 15, 28 and 31 read 29.86 to 30.89 C, `Bank0RejectFreq` read 60 Hz, `Bank0CalTable` read Factory, and `Bank0CalDateFactory` and `Bank0CalDateField` both read `Thu Mar 11 03:38:19 2021`; the IOC log held no driver line. The interval between updates of one cold-junction record was 53.79 ms on average over 558 updates, against 52.9 ms for `PollTimeMS` of the site IOC, about 0.9 ms more, measured while a regression ran on the same host and with two different measures, so it is an estimate. The probe read the same settings and dates before and after (rejection 1, table 1, open detection 2, both dates equal); the settings were not written there.
- Limits of the check: of the 23 assertions of `temperature-diagnostics`, 17 are proved able to fail by a negative control: the seven of the first series (one request per poll, the factory date, the rejection frequency set from its record, the restore after a reconnect, the date read again after a reconnect, the rejection of invalid values, the failed read that marks only the cold-junction records) and ten of a second series, each a fresh copy with one literal edit of the driver and the failing assertion named before the run (the cold-junction records showing the fixture values, the field date at the first connection, the open detection write, the calibration table set from its record, the readback, the field date not following a setting, the field date after the reconnect that lost the settings, the report once of a persistent cold-junction failure, the recovery line, and the message of the failure). The message assertion first passed under its edit because its condition lost its place among the arguments of `check()` when the match failed; it was corrected and then failed under the same edit. Six have no negative control: the cold-junction records following a change and the unchanged temperature records, because the edits that break them also break an earlier assertion or the start-up wait, and the test stops at the first failed assertion; the readbacks after a reconnect, which two code paths fill; the field date at 50 Hz after the reconnect that kept the settings, which the edit used did not reach; and the fixture error list and the IOC exit, which check the test tool and the exit that every case and the exit loop already observe. The second series ran on `tests/test_reconnect.pl` `58cd851b`, except the message edit, which ran on the final file. The helper `digital_window` of `tests/test_reconnect.pl` now skips the cold-junction request that ends a poll before its window starts, because the digital cases count the requests after that point and the first regression run failed `digital bit write stops after first error` without it; its assertions are unchanged and the three digital cases pass. The expected date text is built in the C locale, because the IOC never sets a locale. The expansion bank goes through the same code and was not exercised. The run directories are in the session's temporary directory and are not retained.
- Landed: observed 2026-11-11T09:15:36Z after `git fetch`, `origin/site` is at commit e38ae56202d342af35c414bcd099b1a3270ca1f2, the same commit as the local `HEAD`, and the twelve paths changed by the commits c3efe8e to e38ae56 (`.gitignore`, `measCompApp/src/drvMultiFunction.cpp`, `measCompApp/Db/measCompTemperatureCJC.template`, `measCompApp/Db/measCompTemperatureBank.template`, `measCompApp/Db/TC32Network.substitutions`, `iocBoot/iocTC32/st.cmd`, `tests/TC32.pm`, `tests/reconnect_ioc.cpp`, `tests/build_reconnect.pl`, `tests/test_reconnect.pl`, `tests/README.md`, `docs/reconnection.md`, and this register as of that commit) show no difference between `HEAD` and `origin/site`. The implementation is 1d0b251, the correction of the message assertion 101804a, and the documents 1e5c5ea and e38ae56. Recheck with `git diff e38ae56 origin/site -- <path>`.
- Issue: the owner delegated the issue operations on 2026-11-11; the title was narrowed to the network TC32, the body was rewritten for the implemented behavior and its four acceptance criteria were checked, a closing comment was posted and issue #14 was closed as completed at 2026-11-11T09:15:21Z. The read-back shows state CLOSED, reason COMPLETED, label enhancement and milestone 2.
- Remaining behavior: the E-TC counterparts are registered under row M10, which needed a protocol fixture first (the fixture `tests/ETC.pm` exists since commit 4f9b411 of 2026-12-06); the expansion bank has no records and was not exercised.
- Documented after the closure, on 2026-11-11 and outside the Completion Criteria of this row: the user documentation `docs/source/measCompMultiFunctionDoc.rst` describes the five records (commit 2ae358c; it could not be rendered because `sphinx-build` is not installed on the host), and `tests/README.md` names the Rocky 8 image 1.1.0 with asyn 4.46 and the expected compile warnings (commit 872a1c5), which corrects the base that the limit of the T2 result above states as 1.2.2.

##### GitHub Projection

Title: Expose network TC32 cold-junction, rejection and calibration data
Labels: enhancement
GitHub Milestone: Network thermocouple acquisition (milestone 2)
Observed State: closed
Observed Labels: enhancement
Observed Milestone: Network thermocouple acquisition (milestone 2)
Last Compared: 2026-11-11T09:15:36Z; remote updated at 2026-11-11T09:15:21Z

#### M5 - Temperature Filter On Linux

Origin: 9c39e49 / M5
Identity History: none
GitHub Issue: [#15](https://github.com/jeonghanlee/measComp/issues/15)
Status: Complete

##### Summary

The `$(P)$(R)Filter` record writes `TEMPERATURE_FILTER`, which the Windows path passes to `cbTIn()`, but `ulTIn()` has no filter and the Linux path ignores the value, so the setting is accepted and has no effect.

##### Scope

Document that the `Filter` record has no effect on Linux and name the control that the TC-32 has: its only filter is the 50 Hz or 60 Hz noise filter of its A/D converter, set by the rejection frequency record.

Out of scope: Averaging in the driver, the meaning of the Windows option on boards other than the TC-32 (the site has no USB board, so they are not examined), boards not read through `ulTIn()`, and the Windows behavior.

##### Completion Criteria

- `docs/source/measCompMultiFunctionDoc.rst` states that Linux does not use the value of the `Filter` record and that the filter of the TC-32 is set by its rejection frequency record.
- The comment of the Linux read path in `measCompApp/src/drvMultiFunction.cpp` states why the value is not used; the behavior of the driver does not change.
- The existing cases pass unchanged.
- The linked issue is observed closed, or Closure Evidence records a dated exception limited to issue closure.

##### Dependencies And Decisions

- None. No work or external gate must complete first.
- Decision Date: 2026-11-08. The owner assigned this work to the Network thermocouple acquisition milestone, GitHub milestone 2.
- Decision Date: 2026-11-11. The owner chose to document that the `Filter` record has no effect on Linux and to name the filter control of the TC-32, instead of averaging in the driver or connecting the record to the device settings of other boards. No document defines an averaging for the Windows option, the only filter of the TC-32 is its rejection frequency, which the diagnostics records already set, and the site has no USB board, so the other boards are not examined.

##### Implementation Plan

Plan Status: accepted
Plan Acceptance: 2026-11-11; accepted by the owner after the direction was decided on the evidence of the TC-32 documents; no separate review pass was held before acceptance, and the documentation of the new TC-32 records in the rst file is not part of the plan.
Implementation Authorization: 2026-11-11; implement and verify the accepted plan items 1 and 2.
Superseded Plan Artifacts: the plan of 2026-11-08 to average successive readings in the driver

1. In `docs/source/measCompMultiFunctionDoc.rst`, change the `$(P)$(R)Filter` entry of the temperature record table: Linux does not use the value because ULDAQ has no such option; for the TC-32 the filter is the noise filter of its A/D converter, set by the `$(P)Bank0RejectFreq` record of `measCompApp/Db/TC32Network.substitutions`; the option is not examined for other boards. Verified by T1.
2. In `measCompApp/src/drvMultiFunction.cpp`, replace the comment "cbTin has a filter option but ulTin does not?" in the Linux read path by a statement of what ULDAQ offers (the flags `TIN_FF_DEFAULT` and `TIN_FF_WAIT_FOR_NEW_DATA` only) and that the record value is therefore not used. No code changes. Verified by T2.

##### Test Plan

| Label | Layer | Method | Environment | Expected Result |
| --- | --- | --- | --- | --- |
| T1 | Documentation | Read the changed passage of the rst file from the seat of a user who configures a TC-32 and check every statement against its source named in Closure Evidence: the TC-32 User's Guide, the ULDAQ source and `measCompSupport/cbw.h`. | Repository documents in the working tree | The reader can tell that the `Filter` record has no effect on Linux and which record sets the TC-32 filter, and every statement matches its source. |
| T2 | Regression | Compile `drvMultiFunction.cpp`, then run every case of `tests/test_reconnect.pl` and the exit loop with the README commands. | Debian 13 | The file compiles, all cases pass unchanged, every IOC exits normally. |

##### Verification Results

| Label | Observed At | Environment | Result | Evidence |
| --- | --- | --- | --- | --- |
| T1 | 2026-11-11, finished by 10:37:56Z | Repository documents in the working tree | Pass: three second-person reads by delegated readers followed the changed `Filter` entry of the rst file and the comment of the driver, from the seats of a TC-32 user and a maintainer, of a Windows TC-32 user and a Linux USB-2408 user, and of a Linux USB TC-32 user, and checked each statement against the TC-32 User's Guide, the ULDAQ header, the code paths and the record names. The first read found one minor finding (the entry named a record that does not work on Windows) and the second one (it named a record that the driver does not expose for the USB TC-32); both were corrected, and the third found nothing above the floor. Five info items were left unchanged | Source identity: `docs/source/measCompMultiFunctionDoc.rst` SHA-256 `19a7f80f34e7af50597de6094f678df320ff9e3ea601373e0bff0f8c47bc330b` |
| T2 | 2026-11-11T10:24:56Z to 10:37:38Z | Debian 13, Perl 5.40.1; EPICS Base 7.0.10 and asyn 4.46.0 of the 1.5.0 distribution | Pass: the real IOC built by `tests/build_reconnect.pl` with the changed driver (build exit 0); the 30 cases pass 1,138 assertions with every IOC exit 0, and `endpoint-same-ip` passes 150 of 150 runs | Source identity: `drvMultiFunction.cpp` SHA-256 `33356351fc067eeca8e1d3b2a63c060c408ff7b5f6271c05826ccaefe297cf98`; `tests/test_reconnect.pl` `b7518f8e054f9bb3dc5a8a04e11c18d96ddcd5b0b7a59eb51fda920183ef99ef`; the run directory is in the session's temporary directory and is not retained |

##### Closure Evidence

- Found 2026-11-08 by reading the poller and the template; not measured.
- Read 2026-11-11 in the TC-32 User's Guide, chapter Specifications, Table 1: the A/D converter is Delta-Sigma with 24 bits, one for each 16 inputs; the entry "Filtering options" is "50 Hz or 60 Hz noise filtering, software-selectable"; the input bandwidth is 22 Hz with 50 Hz filtering and 26 Hz with 60 Hz filtering; the enabled inputs are converted continuously at the maximum converter rate (Note 1). The guide describes no averaging or other filter option.
- Read 2026-11-11 in the InstaCal board configuration screen of the TC-32, kept in the site's device configuration notes: the Measurement Settings tab offers Reject Frequency, Calibration Coefficients, Detect Open TC and the thermocouple type of each channel, and no filter or averaging setting.
- Read 2026-11-11 in the ULDAQ source: the bit named `filter` of the measurement byte of the TC-32 holds the rejection frequency (set for `AI_RFT_50HZ`), so the filter and the rejection frequency are one setting; the flags of `ulTIn()` are `TIN_FF_DEFAULT` and `TIN_FF_WAIT_FOR_NEW_DATA`.
- Read 2026-11-11 in `measCompSupport/cbw.h`: `FILTER` (0x0000) "Filter thermocouple inputs" and `NOFILTER` (0x0400) "Disable filtering for thermocouple", with no averaging defined. In the early Linux drivers of the board vendor the filter of the USB-TEMP and USB-TC boards is the board setting `FILTER_RATE`, "Filter update rate", with no documented values. The Universal Library documentation of the option could not be read from the host, because the site refused automated requests. Hypothesis, not verified: the Windows option selects a device-side filter; it is not examined for boards other than the TC-32.
- Limit: `sphinx-build` is not installed on the host, so the changed documentation cannot be rendered here.
- Landed: observed 2026-11-11T16:15:34Z after `git fetch`, `origin/site` is at commit a9d1fe05a056f4ecfec0740449ec7c8b15aad06a, the same commit as the local `HEAD`, and the two paths changed by the implementation commit 4b6e49a (`docs/source/measCompMultiFunctionDoc.rst`, `measCompApp/src/drvMultiFunction.cpp`) show no difference between `HEAD` and `origin/site`. Recheck with `git diff 4b6e49a origin/site -- <path>`.
- Issue: the owner delegated the issue operations on 2026-11-11; the title was narrowed to the documentation of the filter record, the body was rewritten for the implemented change and its three acceptance criteria were checked, a closing comment was posted and issue #15 was closed as completed at 2026-11-11T16:15:24Z. The read-back shows state CLOSED, reason COMPLETED, label bug and milestone 2.
- Remaining behavior: the driver does not average readings and does not connect the record to the device settings of other boards; what the Windows option does on them is not established, because the site has no USB board.

##### GitHub Projection

Title: Document that the temperature filter record has no effect on Linux
Labels: bug
GitHub Milestone: Network thermocouple acquisition (milestone 2)
Observed State: closed
Observed Labels: bug
Observed Milestone: Network thermocouple acquisition (milestone 2)
Last Compared: 2026-11-11T16:15:34Z; remote updated at 2026-11-11T16:15:24Z

## Backlog

### Work

| ID | Work unit | Type | Status | Ready | Deps | Done when / Evidence |
| --- | --- | --- | --- | --- | --- | --- |
| M6 | USB counter poller exit race | Carry-forward | Complete | No |  | `drvUSBCTR.cpp` stops and joins its poller before the process exits, as the multifunction driver does, verified by a build and by reading the code; the exit abort is not reproduced without a USB counter; retired on 2026-11-11 because the site has no USB board; [detail](#m6---usb-counter-poller-exit-race) |
| M7 | Generator transport-error handling | Carry-forward | Complete | No | G1 | A transport error in a generator write disconnects the port and the first error code is kept; the network temperature devices are unchanged; retired on 2026-11-11 because the site has no USB board; [detail](#m7---generator-transport-error-handling) |
| M8 | Open-detect result on input type change | Carry-forward | Complete | No | G1 | A connection error from the open-detect call in the input-type branch disconnects the port; retired on 2026-11-11 because the site has no USB board; [detail](#m8---open-detect-result-on-input-type-change) |
| M9 | Persistent errors of the other poll-loop reads | Carry-forward | Open | No |  | The two analog input reads report a persistent error once per change as the temperature read does, or the owner records that they need not; the digital input, counter and scan status reads already report once per outage; the priority is low and the fixture is undecided; [detail](#m9---persistent-errors-of-the-other-poll-loop-reads) |
| M10 | E-TC array read | Carry-forward | Open | No |  | The E-TC reads its channels with one request per poll and exposes its cold-junction temperatures, calibration table and calibration dates, verified with an E-TC protocol fixture; the fixture `tests/ETC.pm` is in commit 4f9b411 and its three cases pass, the site uses the E-TC, and the priority of the array read and the diagnostics is low and their scope is decided on 2026-12-06 as the TC32 functions without the rejection frequency, with an accepted plan that leaves the cold-junction records open; [detail](#m10---e-tc-array-read) |
| M11 | Mixed value at a state change of the averaging temperature record | Carry-forward | Complete | No |  | The user documentation states that the default temperature template publishes one value that mixes the old and the new state at each open-detection or scale change, and which setting avoids it; the default template is unchanged; [detail](#m11---mixed-value-at-a-state-change-of-the-averaging-temperature-record) |
| M12 | Thermocouple settings not sent after a sensor change or an offline start | Carry-forward | Open | No |  | After a channel is set to disabled and back to a thermocouple input, and after an IOC start with the unit off, the driver sends the thermocouple type and open-detect setting to the unit, or the owner records that it need not, verified by reading the type back from the unit; priority undecided, the first remedy (the type sent again after the sensor write) is in commit 8729a11, and the second remedy (a new template with the asyn record of the port) is in commit 322bc8e and passes its fixture cases; issue #16; [detail](#m12---thermocouple-settings-not-sent-after-a-sensor-change-or-an-offline-start) |
| M13 | Long power-off of the TC-32 on hardware | Carry-forward | Open | No |  | A power-off of the TC-32 of several hours with the IOC running is observed, with the retry intervals, the process size and the recovery recorded, or the owner records that it need not; the 60-second cap stays unverified until an attempt lasts longer than 6 seconds; [detail](#m13---long-power-off-of-the-tc-32-on-hardware) |
| M14 | First value of the thermocouple type and open detection at a start without an autosave file | Carry-forward | Open | No |  | The owner decides whether the driver changes the first value of these two parameters (type J and open detection disabled today) or the sites keep carrying the value in their database or autosave file; priority undecided; observed on the real TC-32 and E-TC on 2026-12-07; [detail](#m14---first-value-of-the-thermocouple-type-and-open-detection-at-a-start-without-an-autosave-file) |
| M15 | Scale, Filter and device information records empty after a start with the unit off | Carry-forward | Open | No |  | After an IOC start with the unit off, with or without the reconnect records, the Scale, Filter, PollSleepMS, device information and calibration table records are valid and filled after the first connection without an IOC restart, or the owner records that they need not be; the cause is found by the fixture cases of commit 82aca99, and the fix is in commit ee5428e on the branch `fix-cold-start-records`, passes its fixture cases, and waits for the real-unit check and the merge decision; the owner directed the implementation on 2026-12-09 and has not ranked it against the other rows; observed on the real TC-32 and E-TC on 2026-12-07; [detail](#m15---scale-filter-and-device-information-records-empty-after-a-start-with-the-unit-off) |
| M16 | Repeated writes of the type and open detection at a start and at a recovery | Carry-forward | Open | No |  | The number of type and open-detection writes at an IOC start and at a recovery is reduced, or the owner records that the repeated writes of the same values need not be reduced; priority undecided; counted on the real TC-32 on 2026-12-07; [detail](#m16---repeated-writes-of-the-type-and-open-detection-at-a-start-and-at-a-recovery) |
| G1 | USB board for hardware verification | External gate | Complete | No |  | A USB board that exercises M7 or M8 is available and its model is recorded; retired on 2026-11-11 because the site has no USB board; [detail](#g1---usb-board-for-hardware-verification) |

### Backlog Details

#### M6 - USB Counter Poller Exit Race

Origin: 9c39e49 / M6
Identity History: none
GitHub Issue: none
Status: Complete

##### Summary

`measCompApp/src/drvUSBCTR.cpp` starts a `USBCTRPoller` thread with `epicsThreadCreate()` and its loop runs in `while(1)` with no stop condition and no join, the pattern that makes a two-port multifunction IOC abort while exiting when the vendor library deletes its devices during `exit()`. The same exit race is therefore likely, but it was not reproduced: no device or fixture exercises the USB counter driver here. The file compiles with the `mca` and `scaler` modules of the 1.5.0 distribution (read 2026-11-11).

##### Scope

Give the USB counter driver the same stop and join exit handler as the multifunction driver, and verify it by building the driver and by reading the changed code; the exit abort is not reproduced.

Out of scope: the multifunction driver, which is fixed separately, and Windows.

##### Completion Criteria

- The poller thread of `measCompApp/src/drvUSBCTR.cpp` is joinable, ends when an exit handler asks it, and the handler waits for it before the vendor library releases its devices.
- The measComp support application builds with the change in an environment that provides the `mca` and `scaler` modules.
- The limit that the exit abort was not reproduced for lack of a USB counter is recorded in Closure Evidence.

##### Dependencies And Decisions

- None. The `mca` and `scaler` modules that the build needs are in the 1.5.0 distribution.
- Decision Date: 2026-11-11. The owner chose to verify the change by building the driver and reading the code, accepting that the exit abort is not reproduced without a USB counter, and to update the closed-door record that said the file cannot be compiled.
- Decision Date: 2026-11-11. The owner declined this work because the site has no USB board, and the row is retired.

##### Implementation Plan

Plan Status: draft
Plan Acceptance: none
Implementation Authorization: none
Superseded Plan Artifacts: none

1. In `measCompApp/src/drvUSBCTR.cpp`, create the poller with `epicsThreadCreateOpt` and `joinable` set, add a stop flag and a `stopPoller()` that sets it, wakes the poller and joins it without holding the port lock, register it with `epicsAtExit`, let the loop test the flag, and replace the `epicsThreadSleep()` that ends each pass by a wait on an event that `stopPoller()` signals, as the multifunction driver does. Verified by T1 and T2.
2. In `docs/CLOSED_DOORS.md`, update the record of the build verification of `drvUSBCTR.cpp`: the file compiles with the `mca` and `scaler` modules of the 1.5.0 distribution. Verified by T2.

##### Test Plan

| Label | Layer | Method | Environment | Expected Result |
| --- | --- | --- | --- | --- |
| T1 | Build | Build the measComp support application with the changed `drvUSBCTR.cpp` in a scratch copy made with `git archive`, against the 1.5.0 distribution (`configure/RELEASE.local`, `make CHECK_RELEASE=NO`). | Debian 13, EPICS Base 7.0.10, the 1.5.0 distribution with the `mca` and `scaler` modules | The build exits 0 and `drvUSBCTR.cpp` compiles and links without a new warning. |
| T2 | Review | Read the changed code and the changed closed-door record from the seat of a maintainer who must keep the exit path safe: the stop flag, the join without the port lock held, the exit handler registration and the wait that replaces the sleep. | Repository source in the working tree | The reader can follow the stop and the join and finds no path where the poller uses released state or the join waits on a lock that the poller needs. |

##### Verification Results

| Label | Observed At | Environment | Result | Evidence |
| --- | --- | --- | --- | --- |
| T1 | Not run | Debian 13, the 1.5.0 distribution | Pending | none |
| T2 | Not run | Repository source in the working tree | Pending | none |

##### Closure Evidence

- Observed 2026-11-07 while reviewing the multifunction exit fix: `drvUSBCTR.cpp` lines 434 and 1499 show the thread creation and the unconditional loop. The build verification of this file was declined on 2026-11-06 and is recorded in `docs/CLOSED_DOORS.md`; this row concerns the exit pattern, not that build verification.
- Read 2026-11-11: `g++ -fsyntax-only` of `drvUSBCTR.cpp` with the `mca-687d563`, `scaler-baa8e1c` and ULDAQ headers of the 1.5.0 distribution exits 0 without a warning, so the statement that the file cannot be compiled here no longer holds.
- Read 2026-11-11: the multifunction driver creates its poller with `epicsThreadCreateOpt` and `joinable` set, registers `stopPoller()` with `epicsAtExit` and wakes the poller through an event; the USB counter loop ends each pass with `epicsThreadSleep()` of the poll time, which is 50 ms by default and can be set longer.
- Limit: no device or fixture exercises the USB counter driver here, so the exit abort cannot be reproduced; the owner accepted verification by build and code reading on 2026-11-11.
- Retired 2026-11-11: the owner declined this work because the site has no USB board and runs network TC-32 and E-TC devices only. Waived checks: the build of the measComp support application with the change (T1), the reading of the changed exit path (T2) and the three Completion Criteria; nothing was changed in `drvUSBCTR.cpp`. The finding stays as read: the thread of `USBCTR` runs a `while(1)` loop with no stop condition and no join, and the multifunction driver was fixed in commit 5a0fb27.

##### GitHub Projection

Title: none
Labels: none
GitHub Milestone: none
Observed State: none
Observed Labels: none
Observed Milestone: none
Last Compared: never

#### M7 - Generator Transport Error Handling

Origin: 9c39e49 / M7
Identity History: none
GitHub Issue: [#9](https://github.com/jeonghanlee/measComp/issues/9)
Status: Complete

##### Summary

`writeFloat64()` restarts a running pulse generator or waveform generator with vendor calls and returns `asynError` on a failure without disconnecting the port, unlike `writeInt32()` and `writeUInt32Digital()`. The stop and restart pairs at five sites accumulate their status with a bitwise OR, and 12 of the 21 pairs of different connection-error codes combine into a code that `isConnectionError()` rejects. Found by reading the code on 2026-11-07 and not reproduced. The paths run on the USB boards with a pulse generator (USB-1608G, USB-1608HS-2AO, USB-1808) or an analog output scan, and the digitizer restart also on the network E-1608; the network temperature devices TC32 and E-TC reach none of them.

##### Scope

Add the connection-error disconnect to `writeFloat64()` and keep the first non-zero error code at the five OR sites.

Out of scope: the pulse generator running state in `disconnect()`, whose handling depends on how the vendor library leaves a running timer after a transport loss, the reconnection policy, discovery and the poller.

##### Completion Criteria

- A transport error from a generator stop or restart in `writeFloat64()` disconnects the port and marks the inputs disconnected.
- Different connection-error codes from the stop and the restart still disconnect the port at all five sites.
- The shipped cases, including the network temperature device cases, pass unchanged.
- A hardware check on a USB board with a pulse generator or waveform generator records the disconnect, with the board model and library version.
- The linked issue is observed closed, or Closure Evidence records a dated exception limited to issue closure.

##### Dependencies And Decisions

- G1: the hardware check needs a USB board; the regression checks do not.
- Decision Date: 2026-11-08. The owner decided to fix both this item and M8 and to keep them in the Backlog for now; the USB board is not known to exist.
- Decision Date: 2026-11-11. The owner declined this work because the site has no USB board, and the row is retired.

##### Implementation Plan

Plan Status: draft
Plan Acceptance: none
Implementation Authorization: none
Superseded Plan Artifacts: none

1. In `measCompApp/src/drvMultiFunction.cpp`, replace the OR accumulation at the five sites by a first-error accumulation and add the `isConnectionError()` and `disconnect()` step to `writeFloat64()` after the vendor mutex is released. Verified by T1 and T2.

##### Test Plan

| Label | Layer | Method | Environment | Expected Result |
| --- | --- | --- | --- | --- |
| T1 | Regression | Run every case of `tests/test_reconnect.pl` and the exit loop with the README commands, and the Perl checks and the compile of the changed C++ files in the Rocky 8 image with the commands of the README section "Static checks"; the cases that use the TC32 and E-TC protocol fixtures are the guard for the network temperature devices. | Common integration environment; Rocky 8 image | All pass with normal IOC exit; the changed files compile on Rocky 8. |
| T2 | Hardware | Unplug a USB board with a pulse generator or waveform generator while a generator parameter changes and read the port state and log. | A USB board that has the feature (G1) | The port is disconnected and the inputs are marked disconnected. |

##### Verification Results

| Label | Observed At | Environment | Result | Evidence |
| --- | --- | --- | --- | --- |
| T1 | Not run | Common integration environment | Pending | none |
| T2 | Not run | USB board (G1) | Pending | none |

##### Closure Evidence

- Found 2026-11-07 during a coherence review of the completed work units, confirmed by reading the code and by computing the error-code combinations from `uldaq.h`; not reproduced. No plan is accepted yet.
- Retired 2026-11-11: the owner declined this work because the site has no USB board and runs network TC-32 and E-TC devices only. Waived checks: the regression run (T1), the hardware check on a USB board (T2) and the five Completion Criteria; nothing was changed in `drvMultiFunction.cpp`. The finding stays as read on 2026-11-07.
- Issue: GitHub issue #9 was closed as not planned at 2026-11-11T18:33:27Z with a comment that gives the reason; the read-back shows state CLOSED, reason NOT_PLANNED, label bug and no milestone.

##### GitHub Projection

Title: Disconnect on transport errors when generator settings change and keep the first error code
Labels: bug
GitHub Milestone: none
Observed State: closed
Observed Labels: bug
Observed Milestone: none
Last Compared: 2026-11-11T23:00:44Z; remote updated at 2026-11-11T18:33:27Z

#### M8 - Open Detect Result On Input Type Change

Origin: 9c39e49 / M8
Identity History: none
GitHub Issue: [#10](https://github.com/jeonghanlee/measComp/issues/10)
Status: Complete

##### Summary

When the analog input type changes to thermocouple, `writeInt32()` calls `setOpenThermocoupleDetect()` and drops its return value, while the other callers keep it, so a transport error in that call leaves the port connected and the write reporting success. The call is from the original upstream code and its siblings were changed when the thermocouple settings were made consistent after a reconnect. Found by reading the code on 2026-11-07 and not reproduced. The branch runs only on the USB-2408-2AO, the one board with a configurable input type; the network temperature devices TC32 and E-TC never run it.

##### Scope

Store the result of the open-detect call in the status that the end of `writeInt32()` classifies, keeping the first non-zero error code.

Out of scope: other boards, the restore of the thermocouple settings after a reconnect and the reconnection policy.

##### Completion Criteria

- A connection error from the open-detect call in the input-type branch disconnects the port and `writeInt32()` returns `asynError`.
- A non-transport error from that call returns `asynError` without disconnecting a healthy device.
- The shipped cases, including the network temperature device cases, pass unchanged.
- A hardware check on a USB-2408-2AO records the disconnect when the board is unplugged during the input type switch, with the board model and library version.
- The linked issue is observed closed, or Closure Evidence records a dated exception limited to issue closure.

##### Dependencies And Decisions

- G1: the hardware check needs a USB-2408-2AO; the regression checks do not.
- Decision Date: 2026-11-08. The owner decided to fix both this item and M7 and to keep them in the Backlog for now; the USB board is not known to exist.
- Decision Date: 2026-11-11. The owner declined this work because the site has no USB board, and the row is retired.

##### Implementation Plan

Plan Status: draft
Plan Acceptance: none
Implementation Authorization: none
Superseded Plan Artifacts: none

1. In `measCompApp/src/drvMultiFunction.cpp`, assign the result of the open-detect call in the input-type branch of `writeInt32()` to the status, keeping the first non-zero error code. Verified by T1 and T2.

##### Test Plan

| Label | Layer | Method | Environment | Expected Result |
| --- | --- | --- | --- | --- |
| T1 | Regression | Run every case of `tests/test_reconnect.pl` and the exit loop with the README commands, and the Perl checks and the compile of the changed C++ files in the Rocky 8 image with the commands of the README section "Static checks"; the cases that use the TC32 and E-TC protocol fixtures are the guard for the network temperature devices. | Common integration environment; Rocky 8 image | All pass with normal IOC exit; the changed file compiles on Rocky 8. |
| T2 | Hardware | Unplug a USB-2408-2AO while the input type switches from voltage to thermocouple and read the port state and log. | A USB-2408-2AO (G1) | The port is disconnected and the write returns `asynError`. |

##### Verification Results

| Label | Observed At | Environment | Result | Evidence |
| --- | --- | --- | --- | --- |
| T1 | Not run | Common integration environment | Pending | none |
| T2 | Not run | USB-2408-2AO (G1) | Pending | none |

##### Closure Evidence

- Found 2026-11-07 during a coherence review of the completed work units, confirmed by reading the code and the commit history of the call sites; not reproduced. No plan is accepted yet.
- Retired 2026-11-11: the owner declined this work because the site has no USB board and runs network TC-32 and E-TC devices only. Waived checks: the regression run (T1), the hardware check on a USB-2408-2AO (T2) and the four Completion Criteria; nothing was changed in `drvMultiFunction.cpp`. The finding stays as read on 2026-11-07.
- Issue: GitHub issue #10 was closed as not planned at 2026-11-11T18:33:45Z with a comment that gives the reason; the read-back shows state CLOSED, reason NOT_PLANNED, label bug and no milestone.

##### GitHub Projection

Title: Check the open thermocouple detection result when the analog input type changes
Labels: bug
GitHub Milestone: none
Observed State: closed
Observed Labels: bug
Observed Milestone: none
Last Compared: 2026-11-11T23:00:44Z; remote updated at 2026-11-11T18:33:45Z

#### M9 - Persistent Errors Of The Other Poll-Loop Reads

Origin: 9c39e49 / M9
Identity History: none
GitHub Issue: none
Status: Open

##### Summary

The poll loop of `MultiFunction::pollerThread()` reports a failing read through `reportError()`. The `DIn`, `CIn` and the two scan status reads report only when the previous poll had no error (`if (!prevStatus)`), so they print one line for each outage; the two `AIn` reads call `reportError()` on every poll while a non-connection error persists (`drvMultiFunction.cpp`, read 2026-11-11). The temperature read is changed under M2. The error of an `AIn` read was not reproduced: the TC32 fixture has no analog input, and `tests/E1608.pm` implements the analog input command and inherits the fault injection of `tests/TC32.pm`, but the existing case injects a single end of file on that command, so a fault that keeps failing the read has no case.

##### Scope

Decide whether the two `AIn` reads report a persistent error once per change as M2 does, with which fixture condition, and whether a shared helper replaces the per-read state.

Out of scope: the temperature read, which M2 changes, and connection errors.

##### Completion Criteria

- The owner decides the priority and scope, and the row is then moved to Not started, Deferred or retired with a dated decision.

##### Dependencies And Decisions

- Decision Date: 2026-11-08. The owner chose to register these reads here and to change only the temperature read under M2.
- Decision Date: 2026-11-11. The owner chose to correct the premise of this row, because the other reads already report once per outage, and to narrow it to the two `AIn` reads at a low priority.

##### Implementation Plan

Plan Status: draft
Plan Acceptance: none
Implementation Authorization: none
Superseded Plan Artifacts: none

1. After M2, apply the same once-per-change reporting to the reads the owner selects, with a fixture condition and a counted-lines case for each.

##### Test Plan

| Label | Layer | Method | Environment | Expected Result |
| --- | --- | --- | --- | --- |
| T1 | Integration | For each selected read, drive a persistent error from the fixture and count the driver's lines. | Common integration environment with a fixture condition for the read | One start line and one end line per read; the driver before the change prints one per poll. |

##### Verification Results

| Label | Observed At | Environment | Result | Evidence |
| --- | --- | --- | --- | --- |
| T1 | Not run | Common integration environment | Pending | none |

##### Closure Evidence

- Observed 2026-11-08 while reviewing the plan of M2: the call sites are `reportError()` after `DIn`, `CIn`, `AIn` and the scan status calls in the poll loop.
- Read 2026-11-11: the `if (!prevStatus)` guards of the `DIn`, `CIn`, `AOutScanStatus` and `AInScanStatus` reports come from the upstream commit e32f3c6 of 2020-11-09, "Changes in poller to avoid error storms when device is not available", and were in the code when this row was written (commit 9c39e49); `prevStatus` holds the input status of the previous poll and is cleared when the poll returns to normal. The two `AIn` reports have no such guard. The statement of the 2026-11-08 observation, that these reads print on every poll, therefore holds only for `AIn`.

##### GitHub Projection

Title: none
Labels: none
GitHub Milestone: none
Observed State: none
Observed Labels: none
Observed Milestone: none
Last Compared: never

#### M10 - E-TC Array Read

Origin: 9c39e49 / M10
Identity History: none
GitHub Issue: none
Status: Open

##### Summary

The E-TC network thermocouple device is read one channel per `ulTIn()`, and `AiETc::tIn()` calls `tInArray(channel, channel, ...)`, so each channel costs its own request. `AiETc::tInArray()` reads a range with one `CMD_TIN` request and maps the device values -8888 and -9999 to -9999 and -11111 (`src/net/ai/AiETc.cpp` of ULDAQ 1.2.2, read 2026-11-09). Until commit 4f9b411 of 2026-12-06 `tests/` had no E-TC protocol fixture, so a change to this path could not be exercised; the fixture `tests/ETC.pm` now serves the E-TC discovery and the commands that ULDAQ sends. The working tree of 2026-12-06 reads the E-TC channels through `readTemperatureRuns()` and the fixture cases test that read path (T1); the cold-junction temperatures are not read yet.

##### Scope

Give the E-TC the functions the TC32 has, except the rejection frequency, which `AiETc` does not have: the array read of the channels, the cold-junction temperatures, the calibration table and the calibration dates, with their records, the reread of the calibration table and the dates after a reconnection, and their tests and documents. The E-TC fixture for its discovery, `CMD_TIN` and `CMD_CJC` frames exists since commit 4f9b411.

The fixture was added first, in `tests/ETC.pm` (commit 4f9b411), with three cases of `tests/test_reconnect.pl` that reproduce on the E-TC the thermocouple settings of row M12: `etc-connect`, `etc-sensor` and `etc-reapply-offline`. The array read, the cold-junction records and the calibration records of the E-TC are not part of that commit.

Out of scope: The TC32, which reads its channels in one request under the persistent read error and single-request work, and USB boards.

##### Completion Criteria

- An E-TC poll reads each run of consecutive enabled channels of one scale with one temperature request, which is one request when all channels are enabled at one scale, and the open-thermocouple and disabled-channel values reach the records as they do for a single-channel read.
- The two cold-junction temperatures, the calibration table and the factory and field calibration dates of the E-TC reach records, and the field table written through its record reaches the unit without changing the open detection; the factory-table write is left out because of the ULDAQ defect named in the decision of 2026-12-06.
- At each connection of the port the calibration table written before it is written back to the unit, and the table and the dates are read again; the cold-junction values follow the polls.
- The tests of these three items pass on the E-TC fixture with their negative controls, and the documents describe the E-TC records.
- The owner moves the row to Not started, Deferred or retired with a dated decision.

##### Dependencies And Decisions

- Decision Date: 2026-11-09. The owner chose to change only the TC32 under the single-request work and to register the E-TC here, because no fixture exists for it.
- Decision Date: 2026-11-09. The owner chose to move the E-TC counterparts of the diagnostics work here as well, for the same reason.
- Decision Date: 2026-12-06. The owner stated that the site uses the E-TC and chose to build the E-TC fixture first, for the reproduction on the E-TC of the thermocouple settings of row M12; the array read and the diagnostics of the E-TC stay undecided, and so does the priority of this row.
- Decision Date: 2026-12-06. The owner set the priority of this row to low and chose to keep the row Open until the scope of the array read and the diagnostics of the E-TC is decided; this replaces the undecided priority of the entry above.
- Decision Date: 2026-12-06. The owner chose the scope that keeps the functions of the TC32 on the E-TC: the array read, the cold-junction temperatures, the calibration table and the calibration dates, with their records, the reread of the calibration table and the dates at a connection, and their tests and documents; the rejection frequency is left out because `AiETc` has none. This replaces the undecided scope in the first entry of 2026-12-06 above.
- Open owner decision: the shape of the E-TC cold-junction records. `AiETc` returns two cold-junction values for the whole unit (`CMD_CJC`), where the TC32 has one for each channel, and the source does not say which channels each value belongs to; the options are two records, or eight records that each show the value of a channel group once the pairing is known.
- Decision Date: 2026-12-06. The owner decided that a choice of this row that has a TC32 counterpart is taken as the TC32 does it, and that the session proceeds on that rule without asking. By that rule the closure of this row needs a check on a real E-TC, recorded in the Closure Evidence of this row as the TC32 diagnostics recorded theirs, because the fixture answers from the ULDAQ source; and the E-TC gets the check of an open and a disabled channel that the TC32 has. The rule does not settle the shape of the cold-junction records, because the TC32 has one value for each channel and the E-TC has two values for the whole unit.
- Decision Date: 2026-12-06. `AiETc::setCfg_CalTableType` of ULDAQ 1.2.2 clears `config.otd` (bit 0 of the measurement byte, which disables open detection when set) where its other branch sets `config.cal` (bit 1, which selects the field table), so a write of the factory table leaves the field-table bit set and enables the open detection (`src/net/ai/AiETc.cpp`, read 2026-12-06); T4 observed the byte `03` becoming `02` on the fixture, and the owner chose to report the defect to the ULDAQ owner and to leave the factory-table write of the E-TC out of this row, so the driver does not work around it and the test records the result of the ULDAQ source.
- Decision Date: 2026-12-08. The owner chose to record the real-E-TC session of 2026-12-07 on the installed 1612c38 as an observation in the Closure Evidence of this row and not as closure, to make the real-unit check of the code of this branch (array read, calibration table and dates) when that code is installed, and to register three symptoms seen on the real units as rows M14 to M16.

##### Implementation Plan

Plan Status: accepted
Plan Acceptance: 2026-12-06; the owner accepted item 1 before it was implemented (done in commit 4f9b411) and then accepted items 2 to 7 in this session, except the cold-junction records of items 3 and 5, which wait for the owner's decision on their shape; the real-unit check does not block the implementation, because it concerns the closure of the row, and the factory-table write was decided the same day (left out because of the ULDAQ defect).
Implementation Authorization: 2026-12-06; implement and verify items 2, 4, 6 and 7 and the calibration records of item 5; items 3 and 5 for the cold junction are not authorized until the owner decides the shape of the records.
Superseded Plan Artifacts: none

1. Add an E-TC fixture: `tests/ETC.pm`, the cases `etc-connect`, `etc-sensor` and `etc-reapply-offline`, and the hash of `ETC.pm` in the run inputs of `tests/build_reconnect.pl`. Done in commit 4f9b411 of 2026-12-06; the fixture answers from the ULDAQ source and is not verified on a real E-TC.
2. Array read: in the poll loop of `measCompApp/src/drvMultiFunction.cpp` route the E-TC through `readTemperatureRuns()`, which reads each run of consecutive thermocouple channels of one scale with one `ulTInArray()` call; the `-7777` branch has no source on the E-TC and stays inactive. Verified by T1.
3. Cold junction: read the two E-TC cold-junction values with `ulTIn()` on the cold-junction channels `0x80` and `0x81`, because `ulTInArray()` rejects channel numbers of 8 and above, and read them in each poll, as the TC32 reads its cold junctions, and publish them in records of the shape that the owner decides; a failure that is not a lost connection marks only these records. Verified by T3.
4. Calibration table and dates: let `readTemperatureBankInfo()` and `setBankConfig()`, which writes the calibration table and today refuses every board but the TC32, serve the E-TC with one table for the unit and without a rejection frequency, and read the factory and field calibration dates; add the records of the E-TC. The write of the factory table is left out (the ULDAQ defect of the decision of 2026-12-06). Verified by T4.
5. Records: load the cold-junction and calibration records from `measCompApp/Db/ETC.substitutions`, with an E-TC variant of the calibration template that has no rejection frequency record (`measCompApp/Db/measCompTemperatureCalibration.template`, record name `Unit`).
6. Reconnection: at each connection of the port write the calibration table saved before the connection back to the unit through `restoreTemperatureConfig()`, then read the calibration table and the dates again, as the TC32 does; the cold-junction values are read in each poll and need no step of their own. Verified by T5.
7. Tests and documents: add the cases for items 2 to 6 to `tests/test_reconnect.pl` with their negative controls, extend `tests/ETC.pm` where the fixture lacks a command, let the reconnection case reset the measurement byte and the types of the fixture when it switches the unit on again, and update `tests/README.md` and `docs/reconnection.md`.

##### Test Plan

| Label | Layer | Method | Environment | Expected Result |
| --- | --- | --- | --- | --- |
| T1 | Integration | Run a case on an E-TC fixture and count the temperature requests of one poll, then make one channel open and another one disabled and read their records. | Common integration environment with an E-TC fixture | With all 8 channels enabled at one scale, one temperature request per poll; the driver before the change issues one per channel. The open channel reads -9999 and stays valid, the disabled channel reads -11111 and the other channels keep their value; a driver that fails every channel of a request that reports an open thermocouple fails the check of the open channel. |
| T2 | Integration | Run the cases `etc-connect`, `etc-sensor` and `etc-reapply-offline` of `tests/test_reconnect.pl`: the 8 channels are read, the type written before the sensor of a channel was disabled and enabled again is held, and the types and the open detection of the records reach the unit at the first connection of an IOC started with the unit off. | Common integration environment with the E-TC fixture | The three cases exit 0 with every check passed; the driver without the type resend and the IOC without the reapply template fail the named checks. |
| T3 | Integration | Run a case on the E-TC fixture that holds two distinct cold-junction values and read the cold-junction records; make the `CMD_CJC` answer fail once. | Common integration environment with the E-TC fixture | The records show the two values with severity 0 and the temperature records are unaffected; a failed `CMD_CJC` marks only the cold-junction records. |
| T4 | Integration | Run a case on the E-TC fixture that reads the calibration table and the two calibration dates at the first connection, sets bit 0 (open detection disabled) of the measurement byte of the fixture, writes the Field state and then the Factory state through the record, and reads the byte after each write. | Common integration environment with the E-TC fixture | The records show the table and the dates that the fixture holds, bit 1 of the byte (the field table) is set after the Field state with bit 0 (open detection disabled) unchanged, and after the Factory state the byte shows the result of the ULDAQ defect of the decision of 2026-12-06 (bit 1 still set, bit 0 cleared); the check on that result fails once ULDAQ is corrected. |
| T5 | Integration | Run a case on the E-TC fixture with the unit off at the IOC start and switch it on, write table 2 through the record, then switch the unit off, reset the measurement byte and the types of the fixture as the TC32 cycle case does when it brings the device back, and switch the unit on again; read the table and date records after each connection and the measurement byte of the fixture after the second one. | Common integration environment with the E-TC fixture | The records hold the values of the fixture after the first connection and after the second one (the case changes both dates before the second connection), and bit 1 of the byte (the field table) is set after the second connection; the driver without the restore or without the reread fails the check. |

##### Verification Results

| Label | Observed At | Environment | Result | Evidence |
| --- | --- | --- | --- | --- |
| T1 | 2026-12-06T22:46:03Z to 23:19:55Z | Common integration environment (E-TC fixture, asyn 4.46.0, ULDAQ library of the site environment tree), first run on the uncommitted working tree, rerun on the tree of commit f85f228 extracted with `git archive` | Passed with the change; failed without it | `etc-connect` of `tests/test_reconnect.pl` requires one temperature request with the mask `ff` for the 8 channels at one scale; it passed with exit 0 and 8 checks (at 23:19:26Z, with the channel 0 open reading -9999 with severity 0, the channel 1 disabled reading -11111 and the channel 2 reading 22.5), and the control built from commit 875fc5b (the driver before the change) failed the check `E-TC channels are read with one request` with the masks `01,02,04,08,10,20,40,80` (22:46:03Z); a second control, whose `readTemperatureRuns()` fails every channel of a request that reports an open thermocouple, failed `E-TC open channel reads -9999 and stays valid` with severity 3 and the held value 22.5 (23:19:55Z). The rerun on the tree of commit f85f228, whose code is commit 250828a (`drvMultiFunction.cpp` SHA-256 `7aab79ea…`), passed `etc-connect` with exit 0 and 8 checks (2026-12-07T07:19:05Z), `etc-sensor` with 6, and `etc-reapply-offline` with 5, and the seven TC32 cases of `tests/README.md` passed on the same build with exit 0 (`reconnect` 38 checks, `read-error` 13, `temperature-array` 19, `temperature-diagnostics` 23, `temperature-sensor` 5, `temperature-reapply-offline` 5, `temperature-reapply-cycle` 3; 07:20:05Z to 07:21:12Z). Scratch records: `work/tmp/build-clean/`, `work/tmp/build-etc-6/`, `work/tmp/nc2/build/` and `work/tmp/nc5/build/` |
| T2 | 2026-12-06T18:40:19Z to 18:40:31Z | Common integration environment (E-TC fixture, asyn 4.46.0, ULDAQ library of the site environment tree); first run on the uncommitted working tree, rerun at commit 4f9b411 built from a clean working tree | Passed with the change; failed without each of the two parts | `perl tests/test_reconnect.pl --case NAME IOC DBD TEMPLATE LOG` after the setup of `tests/README.md`; at commit 4f9b411 `etc-connect` passed 5 checks, `etc-sensor` 6 and `etc-reapply-offline` 5, each with exit 0 and no unsupported fixture command. `etc-connect` started with the unit off, then the 8 records showed 22.5 with severity 0 and the masks of the temperature requests were `01` to `80`, one request for each channel. `etc-sensor` held type K on channel 0 after the disable and enable and the other 7 channels kept type J. `etc-reapply-offline` set the 8 type records to the states 0 to 7 and the open detection to Enable while the port was disconnected, and after the unit was switched on the unit held the types 1 to 8 and had open detection enabled. The run inputs of the rebuild carry the SHA-256 of `ETC.pm`, equal to the committed file. Controls on a modified copy of the tree before the commit: without the block of `writeInt32()` that sends the saved type, `etc-sensor` failed "E-TC enabled channel holds the type written before" with the types `0101010101010101` (2026-12-06T08:24:57Z); without the asyn record and the reapply template, `etc-reapply-offline` failed "E-TC reapply types of all 8 channels reach the unit at the first connection" with the measurement byte `01` (2026-12-06T08:25:33Z). The fixture answers from the ULDAQ source, so these runs show what the driver and the template send to an E-TC, not how a real E-TC answers; the array read and the diagnostics of the E-TC are not exercised. Scratch records: `work/tmp/build-etc-3/` and `work/tmp/nc/build/` |
| T3 | Not run | Common integration environment | Pending | none |
| T4 | 2026-12-06T22:54:59Z to 22:55:22Z | Common integration environment (E-TC fixture, asyn 4.46.0, ULDAQ library of the site environment tree), first run on the uncommitted working tree, rerun on the tree of commit f85f228 extracted with `git archive` | Passed with the change; failed without the write path | `etc-calibration` passed 8 checks with exit 0: the factory date `Mon Jan  2 03:04:05 2023` and the field date `Mon Mar  4 05:06:07 2024` of the fixture, the factory table read at the first connection, the Field state written from the record set bit 1 with the byte `03` (bit 0 set before), its readback 2, and the Factory state written from the record left the byte `02`, which is the result of the ULDAQ defect of the decision of 2026-12-06 (bit 1 still set, bit 0 cleared); the control with `setBankConfig()` refusing every board but the TC32 failed the Field-state check with the byte `01` (22:54:14Z). The rerun on the tree of commit f85f228 passed `etc-calibration` with exit 0 and 8 checks (2026-12-07T07:19:12Z). Scratch records: `work/tmp/build-clean/`, `work/tmp/build-etc-5/` and `work/tmp/nc3/build4/` |
| T5 | 2026-12-06T22:54:59Z to 22:55:22Z | Common integration environment (E-TC fixture, asyn 4.46.0, ULDAQ library of the site environment tree), first run on the uncommitted working tree, rerun on the tree of commit f85f228 extracted with `git archive` | Passed with the change; failed without the restore | `etc-calibration-cycle` passed 7 checks with exit 0: started with the unit off, wrote the Field state (byte `02`), the fixture lost its configuration (byte `00`) and changed both dates in a reconnection, then the byte was `02` again, the readback was 2 and the dates read were `Fri May  6 07:08:09 2022` and `Thu Jan  2 03:04:05 2025`; the control that never writes the saved table in `restoreTemperatureConfig()` failed `E-TC calibration table is written back after the reconnection` with the byte `00` (22:53:55Z). The rerun on the tree of commit f85f228 passed `etc-calibration-cycle` with exit 0 and 7 checks (2026-12-07T07:19:22Z). Scratch records: `work/tmp/build-clean/`, `work/tmp/build-etc-5/` and `work/tmp/nc3/build/` |

##### Closure Evidence

- Observed 2026-11-09 while reviewing the plan of the single-request work: `tests/` holds only `TC32.pm` and `E1608.pm`.
- Observed 2026-12-07 by the tcmd session on the lab E-TC (product 312, 8 thermocouple channels) with measComp 1612c38 and ULDAQ 5bf26d9, which read the E-TC with one `ulTIn()` per channel; reported to this session and recorded in the tcmd repository (commit a136d25, `docs/tcmd_real_device_verification.md`, section on the real E-TC of 2026-12-07): the reconnect records sent the type and the open detection at the first connection and the unit read them back; the unit kept the type and the open detection through a power loss of 2 minutes; a healthy `ulTIn()` call took 0.7 ms on average, the first failing call came 3.16 s after the unit stopped answering, and one reconnection attempt took 3.07 s; after an outage of 2 minutes all 8 temperatures returned to NO_ALARM 21.6 to 22.3 s after the power-on command without an IOC restart, with the record of channel 0 showing COMM and the records of channels 1 to 7 showing SCAN during the loss. This does not close the row: the installed driver has no array read, calibration records or cold-junction records, so none of them is observed on a real E-TC, and the check of an open and a disabled channel was not made because no sensor was removed.

##### GitHub Projection

Title: none
Labels: none
GitHub Milestone: none
Observed State: none
Observed Labels: none
Observed Milestone: none
Last Compared: never

#### M11 - Mixed Value At A State Change Of The Averaging Temperature Record

Origin: 9c39e49 / M11
Identity History: none
GitHub Issue: none
Status: Complete

##### Summary

The shipped temperature template `measCompTemperatureIn.template` reads with `asynFloat64Average` and `SCAN` of one second, so one published value is the mean of the samples of one scan. At the moment the open detection or the scale of a channel changes, that mean mixes the samples of the old and the new state and is published as a valid reading. The site database, which uses `asynFloat64` and `MDEL` -1, published no such value in the same transitions. The cause is the mean that the asyn device support `asynFloat64Average` forms from the values published since the record was last processed (read in the asyn R4-46 source on 2026-11-11); the observed values agree with it by arithmetic.

##### Scope

Document in the user documentation that the default temperature record averages the samples of one scan, so the one value published at a change of the open detection or of the scale can mix the old and the new state, and name the setting that avoids it, `DTYP` `asynFloat64`, which the site template sets together with `MDEL` -1. The default template is not changed.

Out of scope: a change of the default of the template, the site repository, the driver read path and the E-TC and USB boards that share the template.

##### Completion Criteria

- The user documentation says that a value published at a change of the open detection or of the scale can mix the two states when the record averages, and names the setting that avoids it.
- The default template is unchanged.

##### Dependencies And Decisions

- Decision Date: 2026-11-10. The owner chose to register the observation as a backlog row with the priority and the remedy undecided.
- Decision Date: 2026-11-11. The owner chose to document the behavior and leave the default template unchanged, because the site template already avoids it, the averaging is an intended default, and the mixed value appears only at the moment a setting changes.

##### Implementation Plan

Plan Status: accepted
Plan Acceptance: 2026-11-11; accepted by the owner after the remedy was decided on the observations of the real TC-32 and the site template; no separate review pass was held before acceptance. The wording of the Scope and of plan item 1 was corrected the same day, after the asyn source showed that only `DTYP` removes the averaging; the scope of the plan did not change.
Implementation Authorization: 2026-11-11; implement and verify the accepted plan item 1.
Superseded Plan Artifacts: none

1. In `docs/source/measCompMultiFunctionDoc.rst`, extend the description of the `$(P)$(R)` temperature record: the default template reads with `asynFloat64Average`, so at a change of the open detection or of the scale the one value that averages samples of both states is published as valid, and a record with `DTYP` `asynFloat64` reads the latest value and publishes no such value; the site sets `MDEL` -1 together with it, and the shipped template fixes `DTYP`, so a modified copy of the template is needed. Verified by T1.

##### Test Plan

| Label | Layer | Method | Environment | Expected Result |
| --- | --- | --- | --- | --- |
| T1 | Documentation | Read the changed passage from the seat of a user who scans a TC-32 with the default template and check each statement against the template and the observations in Closure Evidence. | Repository documents in the working tree | The reader can tell when a mixed value appears and which setting avoids it, and every statement matches its source. |

##### Verification Results

| Label | Observed At | Environment | Result | Evidence |
| --- | --- | --- | --- | --- |
| T1 | 2026-11-11, finished by 2026-11-11T19:14:42Z | Repository documents in the working tree | Pass: three second-person reads by delegated readers followed the changed entry of the record `$(P)$(R)` from the seats of a user who scans a TC-32 with the default template, of a user who must change the template, and of a maintainer who compares the register with the entry and the sources, and checked each statement against the template, the asyn R4-46 source (`devAsynFloat64.c`), the EPICS base source for `MDEL`, the site substitutions and the recorded observations. The first read found one minor finding (the entry did not say where the settings are made, and the shipped template fixes `DTYP` and has no `MDEL`) and the second one (the register still named `DTYP` and `MDEL` together as the avoiding settings); both were corrected, and the third found nothing above the floor. Four info items were left unchanged | Source identity: `docs/source/measCompMultiFunctionDoc.rst` SHA-256 `314a489c36c22b1c597aefcb08e1744864b7e6a3e6d17f8034a40d163b12f682` |

##### Closure Evidence

- Observed 2026-11-09 and 2026-11-10 on the real TC-32 with the measComp-repository IOC (default template, `SCAN` one second, scratch builds of 4884b71): at the open-detection write of 11:26:16 the channel published -4720.89 and, at the reattach about 3 minutes later, -8416.18, each as a valid value without alarm; the cut sensor gave -7887.71 and -8801.9 in the same way; at scale changes one update mixed the units (channel 2: 32.39 and 87.40 from Celsius to Fahrenheit and to Kelvin, 15.66 and 20.51 into and out of Volts; channel 31: 59.77, 211.48, 148.82 and 9.53). Arithmetic, not checked in the code: -4720.89 equals 9 of 19 polls at -9999 and the rest at 29.41, and -8416.18 equals 16 of 19 at -9999 and the rest at 25.70, with about 19 polls in one second.
- Observed 2026-11-09 13:24 to 13:26 on the same device with the site IOC (`tcmd` 498510d, `asynFloat64`, `MDEL` -1) built against measComp 4884b71: the next update after each open-detection and scale change showed the new state with no intermediate value.
- Read 2026-11-11 in the asyn R4-46 source (`devAsynFloat64.c`): `interruptCallbackAverage()` adds each published value to a sum and counts it, and `processAiAverage()` takes the mean and clears both when the record is processed; plain `asynFloat64` has no accumulator and reads the current value. `MDEL` -1 only makes the record post a monitor at every processing and does not change the averaging; the observations of the site record were made with both settings together.
- Read 2026-11-11: the `$(P)$(R)` record of `measCompTemperatureIn.template` has `DTYP` `asynFloat64Average`, and the record table of the user documentation says only that the field should be scanned periodically; the site `TC32-alsu.substitutions` of the `tcmd` repository sets `DTYP=asynFloat64` and `MDEL=-1` for every channel.
- Landed: observed 2026-11-11T19:41:11Z after `git fetch`, `origin/site` is at commit 853295be9000566b6440550572417fd36ec1f859, the same commit as the local `HEAD`, and the path changed by the implementation commit cb05c18 (`docs/source/measCompMultiFunctionDoc.rst`) shows no difference between that commit and `origin/site`. Recheck with `git diff cb05c18 origin/site -- <path>`. There is no linked issue.
- Remaining behavior: the default template is unchanged and still publishes one mixed value at a change of the open detection or of the scale; a user who needs none uses a modified copy of the template with `DTYP` `asynFloat64`. The documentation could not be rendered, because `sphinx-build` is not installed on the host.

##### GitHub Projection

Title: none
Labels: none
GitHub Milestone: none
Observed State: none
Observed Labels: none
Observed Milestone: none
Last Compared: never

#### M12 - Thermocouple Settings Not Sent After A Sensor Change Or An Offline Start

Origin: 9c39e49 / M12
Identity History: none
GitHub Issue: [#16](https://github.com/jeonghanlee/measComp/issues/16)
Status: Open

##### Summary

The write of the temperature sensor of a channel (`temperatureSensor_`) calls only `ulAISetConfig()` with `AI_CFG_CHAN_TYPE` in `MultiFunction::writeInt32()`, and the saved thermocouple type and open-detect setting are sent to the device only at a connection (`restoreTemperatureConfig()`) and by their own writes (`drvMultiFunction.cpp`, read 2026-12-04). On the real TC-32 the session that has the device wrote `AI_DISABLED` and then `AI_TC` to the sensor of channel 0 on 2026-12-04: the reading was valid again within 3 seconds, the unit then held type J on that channel until the type was written again, and an IOC restart with the unit online wrote it again. The driver therefore keeps K in its parameter and in the saved copy while the channel holds J.

The same gap exists when the IOC starts while the unit is powered off. The initialization writes of the records are rejected by asyn with "queueRequest error port not connected", so `writeInt32()` never runs for them and `savedTCType_` and `savedOpenDetect_` stay at -1; `restoreTemperatureConfig()` skips a setting that is -1, so the first connection after the unit is powered on sends no thermocouple type and no open-detect setting, and the unit keeps the state it holds (`drvMultiFunction.cpp` and the asyn message, read 2026-12-04). A power cycle with the IOC running after the settings were written is not affected: the saved values are sent again at the reconnect.

##### Scope

Decide whether the driver sends the saved type and open-detect setting of a channel again after the sensor write that selects a thermocouple, and whether the type and open-detect setting of the records reach the unit at its first connection after an IOC start with the unit off, or whether the behavior is documented instead.

Out of scope: the restore of values written successfully before a connection loss, which sends them again, and the numbering of the site database, which belongs to the `tcmd` repository.

##### Completion Criteria

- The owner decides the priority and accepts the plan, including the second remedy (the new template), whose site use needs the `tcmd` session to load the asyn record in its IOC shell file and to port the record shape into its own template; the row is then moved to Not started, Deferred or retired with a dated decision.

##### Dependencies And Decisions

- Decision Date: 2026-12-04. The owner chose to register the observation as a backlog row with the priority and the remedy undecided.
- Decision Date: 2026-12-04. The owner chose to include in this row the case that the driver does not send the type again after the unit is powered on when the IOC had started with it off.
- Decision Date: 2026-12-05. The owner stated that the value of the record is the source of truth: when a connection is established the IOC writes the settings of the records to the unit, including when the IOC started first and the unit was powered on later.
- Decision Date: 2026-12-05. The owner chose to start with the sensor write (the first remedy of the Implementation Plan), as the measComp session recommended.

##### Implementation Plan

Plan Status: accepted
Plan Acceptance: 2026-12-05; accepted by the owner after two third-person and two second-person review passes on the working tree, with the two remedies of items 1 and 2 as written; the owner approved after both remedies were implemented, so the acceptance was recorded afterwards and not before the work.
Implementation Authorization: 2026-12-05; implement and verify the accepted plan items 1 to 3, recorded after the implementation of items 1 and 2 and not before it; the real-unit verification stays with M1.
Superseded Plan Artifacts: none

1. After the sensor write that selects a thermocouple (`AI_TC`) succeeds, send the saved type of that channel to the unit again and set the type parameter to it; a channel whose saved type is -1 is left alone. The open-detect setting is not sent again, because its per-channel item cannot be read on the real TC-32 and the setting belongs to a channel bank. The change is in commit 8729a11 of 2026-12-05, compiles through `tests/build_reconnect.pl` and passes the case T1 on the fixture; it is not verified on the real unit.
2. Make the records the source of truth at every connection without a change of the driver: the new template `measCompApp/Db/measCompTemperatureInReconnect.template`, loaded once for each channel with the asyn record of the port, processes the records `TCType` and `OpenTCDetect` again when the connect state field `CNCT` of that asyn record changes to connected, so that the values of the records reach the unit even when the IOC started with the unit off. The shipped template `measCompTemperatureIn.template` is not changed. The `tcmd` session keeps its own site template and ports the same record shape when its owner orders it, and its IOC shell file loads `asynRecord.db` for the port before the databases (the owner asked on 2026-12-05; the site IOCs do not load it today). The change is in commit 322bc8e of 2026-12-05 and passes the cases T2 on the fixture; it is not verified on the real unit.
3. Read the type of every channel back from the device or the fixture in the cases T1 and T2.

##### Test Plan

| Label | Layer | Method | Environment | Expected Result |
| --- | --- | --- | --- | --- |
| T1 | Integration | Write the sensor of one channel to disabled and back to a thermocouple after a type has been written, then read the type of every channel from the device or the fixture. | Common integration environment, or the real TC-32 with the session that has it | The channel holds the written type; the driver before the change returns J on that channel. |
| T2 | Integration | Start the IOC with the unit off and the type records at a type other than J, power the unit on, then read the type of every channel from the device or the fixture. | Common integration environment, or the real TC-32 with the session that has it | The unit holds the type of the records; the driver before the change leaves the type the unit already holds. |

##### Verification Results

| Label | Observed At | Environment | Result | Evidence |
| --- | --- | --- | --- | --- |
| T1 | 2026-12-05 | Common integration environment (TC32 fixture, ULDAQ 5bf26d9), commit 8729a11 with a clean working tree | Passed with the change; failed without it | `perl tests/test_reconnect.pl --case temperature-sensor IOC DBD TEMPLATE LOG` after the setup of `tests/README.md`: with the change all five checks passed and channel 0 held type K (2) after the enable; the IOC built from HEAD 207c45b failed the check "enabled channel holds the type written before" with type J (1) on channel 0. The cases reconnect, temperature-diagnostics and temperature-array also exited 0 with the change. Rerun at commit 8729a11, built from that tree, the five checks passed again with exit 0 |
| T2 | 2026-12-05 | Common integration environment (TC32 fixture, ULDAQ 5bf26d9, asyn R4-46); first run on the uncommitted working tree, rerun on commit 322bc8e with a clean working tree | Passed with the template; failed without it | `perl tests/test_reconnect.pl --case temperature-reapply-offline IOC DBD TEMPLATE LOG` and `--case temperature-reapply-cycle` after the setup of `tests/README.md`: with the template, started with the unit off and the 32 type records at the states 0 to 7 and the open detection records at Enable, each channel 0 to 31 held the type of its record and bank 0 the open detection after the unit was switched on, with bank 32 and the channels 32 to 63 unchanged; after a power cycle with the IOC running the same values were restored and none of 33 type writes disagreed with the records. In the first run, without the template records the offline case left type J on all 64 channels; two changes of the template (the link to the type record removed, the input link made passive instead of CP) each failed the same check. The cycle case also passes without the template, because the driver restores the saved values; it guards against a disagreement. The cases temperature-sensor, reconnect, temperature-diagnostics and temperature-array also exited 0. Rerun at commit 322bc8e, built from that tree with a clean working tree: the cases temperature-reapply-offline (5 checks), temperature-reapply-cycle (3), temperature-sensor (5), reconnect (38), temperature-diagnostics (23) and temperature-array (19) all passed with exit 0; the runs without the template and the two changes of the template were not repeated at that commit |

##### Closure Evidence

- Observed 2026-12-04 by the session that has the device (record: `docs/tcmd_real_device_verification.md` in the `tcmd` repository, commit 543f4cd), with measComp 1612c38 and ULDAQ 5bf26d9: after the sensor of channel 0 was written to 1073741824 (`AI_DISABLED`) the channel read -11111 with a LOLO MAJOR alarm within 2 seconds and the other 31 channels were unchanged; after the write of 2 (`AI_TC`) a valid reading returned within 3 seconds, and the unit held type J on that channel until the thermocouple type was written again. This is the report of that session; the measComp session did not repeat it.
- Recorded 2026-12-04 in the same record, section "IOC started before the unit": the initialization writes of OpenTCDetect, Scale, TCType and Filter on 32 channels were all rejected with "port not connected", the setting records kept their loaded values with INVALID severity on all 128 records, no setting is reported as sent at the first connection (see the next bullet for what that rests on); an IOC restart with the unit online wrote them. That `savedTCType_` and `savedOpenDetect_` stay at -1 follows from the source and was not measured. For a power cycle with the IOC running, the record says in its section "Thermocouple type numbering" that the unit kept type K, which agrees with the restore of the saved values at the reconnect. This is the report of that session; the measComp session did not repeat it.
- Reported 2026-12-05 by the session that has the device, in answer to the measComp session, with measComp 1612c38 and ULDAQ 5bf26d9; the type of a channel was read directly with `ulAIGetConfig(AI_CFG_CHAN_TC_TYPE)` after the IOC was stopped, because the unit refuses a second connection. Channel 0 alone: written 1073741824 then 2, direct read index 0 = 1 (J) and indexes 1 to 31 = 2 (K); the unit type just before the test was not read (last read 12 minutes earlier, 32 x K). All 32 channels written 1073741824 then 2: the enable write 9 seconds after the disable and valid readings at the next read 6 seconds after the enable (not a measured delay), direct read 32 x 1 (J) while the 32 records still showed "Type K". A write of "Type K" to the 32 TCType records, which already held "Type K", gave 32 x 2 (K) in the direct read. A power cycle with the IOC running and a packet capture: 32 write frames of the type were sent at the reconnect and the unit had kept its type across the power-off. The raw files are in the working tree of that session, untracked.
- Not shown by those observations: the record "IOC started before the unit" does not show whether a type reached the unit, because the raw value of the record and the type the unit already held were both 1 and no direct read or capture covers that connection; the statement that no setting was sent rests on the rejected writes and the INVALID records. The planned run of 2026-12-07 sets the type records to J while the unit holds K to settle it. Also not observed: a disable and enable followed by a power cycle, the open-detect setting per channel (the per-channel item returns err=24 on this unit; `AI_CFG_OTD_MODE` index 0 and 1 returned 2), and the delay between the enable write and the type change.
- Answered 2026-12-05 by the EPICS-env session (read of its origin/master dbce6a4, nothing built or run): the commit must be pushed before the pin can take it, because the build and the module check clone from the fork; its patch on measComp meets no change of 1612c38..8729a11; the module check `tools/module-check/guest-meascomp-reconnect.bash` runs a fixed table of 30 cases that does not hold `temperature-sensor`, so the case does not run until a line is added there; a record that uses the existing macros of `measCompTemperatureIn.template` needs nothing beyond the pin, and a new required macro is to be announced.
- Answered 2026-12-05 by the `tcmd` session (read of its working tree): the site database loads its own copy `tcmdApp/Db/measCompTemperatureIn-alsu.template`, one row per channel through `TC32-alsu.substitutions` and `ETC-alsu.substitutions`, with 26 records per channel and no record-count limit; the copy under `$(MEASCOMP)/db` is built to `TC32.db` but not used for the lab unit, so a change of the shipped template reaches the site only when `tcmd` ports it. Points to respect: the type record `TCType` is restored by autosave before PINI, so a later re-process sends the restored value; `OpenTCDetect` has no PINI and no autosave, and a helper record writes Enable once at start, which an offline start rejects, so VAL is expected to stay 1 (expected, not observed); the re-process must send the current value of the record and must not re-read the driver, because the driver value would replace the value of the record at initialization; internal site records are named with a leading underscore; at each reconnection 64 more writes would go to the unit, next to the 32 type writes that the driver already sent at the reconnect of 2026-12-04, whose value and order must agree; not checked: which record of `measCompDevice-alsu.template` reports the connection state. The run of 2026-12-07 with the owner at the unit uses 1612c38 as installed and tests neither 8729a11 nor a template change.
- Issue: the owner delegated the issue operations on 2026-12-04 and issue #16 was created from a body that states the two cases, the cause and three acceptance criteria. The read-back shows state OPEN, label bug, assignee jeonghanlee and no milestone.

##### GitHub Projection

Title: Send thermocouple settings to the unit
Labels: bug
GitHub Milestone: none
Observed State: open
Observed Labels: bug
Observed Milestone: none
Last Compared: 2026-12-05T03:18:51Z; remote updated at 2026-12-05T03:14:46Z

#### M13 - Long Power-Off Of The TC-32 On Hardware

Origin: 9c39e49 / M13
Identity History: none
GitHub Issue: none
Status: Open

##### Summary

The real-unit run of 2026-12-04 held the cable out for 2 hours 27 minutes with the unit powered, and three power cycles, but did not leave the unit powered off for hours. A powered-off unit may answer the connection differently from a unit that is powered with the cable out, so the attempt duration, the retry interval and the 60-second cap are known only for the cases that ran (see the observations of M1).

##### Scope

Decide whether to observe a power-off of the TC-32 of several hours with the IOC running, and record the attempt durations, the retry intervals, the process size and the recovery.

Out of scope: the second port, which needs a second device, and the fixture.

##### Completion Criteria

- The owner decides whether the observation is made, and the row is then moved to Not started, Deferred or retired with a dated decision.

##### Dependencies And Decisions

- Decision Date: 2026-12-04. The owner chose to register this observation as a backlog row with the priority undecided.

##### Implementation Plan

Plan Status: draft
Plan Acceptance: none
Implementation Authorization: none
Superseded Plan Artifacts: none

1. With the owner at the unit, run an IOC with read-only database copies, switch the power off for the agreed time, and record each attempt with its start, duration and error code, and the process size at the start and at the end.

##### Test Plan

| Label | Layer | Method | Environment | Expected Result |
| --- | --- | --- | --- | --- |
| T1 | Hardware | Power the TC-32 off for several hours with the IOC running, then power it on. | The lab TC-32, measComp 1612c38 or later, ULDAQ 5bf26d9 | Records INVALID during the outage and valid after the unit answers, retry intervals of at most 60 seconds, no growth of the process. |

##### Verification Results

| Label | Observed At | Environment | Result | Evidence |
| --- | --- | --- | --- | --- |
| T1 | Not run | The lab TC-32 | Pending | none |

##### Closure Evidence

- Not run: the 2026-12-04 run of the session that has the device kept the unit powered during its longest outage and did not test a power-off of hours (reported by that session).

##### GitHub Projection

Title: none
Labels: none
GitHub Milestone: none
Observed State: none
Observed Labels: none
Observed Milestone: none
Last Compared: never

#### M14 - First Value Of The Thermocouple Type And Open Detection At A Start Without An Autosave File

Origin: 9c39e49 / M14
Identity History: none
GitHub Issue: none
Status: Open

##### Summary

With an empty autosave directory the driver constructor gives every channel the thermocouple type J and open detection disabled (`measCompApp/src/drvMultiFunction.cpp` lines 1063 and 1066, read 2026-12-08), and an asyn output record takes its first value from the driver parameter. A site database whose record has PINI therefore writes type J to the unit at the first start. The tcmd session observed on 2026-12-07 that the first start on the real TC-32 changed a unit that held type K to type J, one channel at a time, and reported that the first start on the real E-TC writes type J to a unit that already held J; its site template avoids the open detection case with a second record that writes Enable once. This session did not run the first-start write on an E-TC.

##### Scope

Decide whether the driver changes the first value of the thermocouple type and the open detection (a default for each port, or the value read from the unit at the first connection), or the sites keep carrying the value in their database or autosave file.

Out of scope: the type sent again after a sensor change or an offline start (row M12), and the autosave handling of the IOC.

##### Completion Criteria

- The owner decides, and the row is then moved to Not started, Deferred or retired with a dated decision.

##### Dependencies And Decisions

- Decision Date: 2026-12-08. The owner chose to register this observation as a backlog row with the priority undecided.

##### Implementation Plan

Plan Status: draft
Plan Acceptance: none
Implementation Authorization: none
Superseded Plan Artifacts: none

1. Decide first; no implementation until the owner moves the row.

##### Test Plan

| Label | Layer | Method | Environment | Expected Result |
| --- | --- | --- | --- | --- |
| T1 | Integration | Start the test IOC with an empty autosave directory against a fixture unit that holds type K and open detection enabled, and read the unit after the first connection. | Common integration environment with the TC32 or the E-TC fixture | The unit holds what the owner's decision requires; before any change it holds type J on each channel. |

##### Verification Results

| Label | Observed At | Environment | Result | Evidence |
| --- | --- | --- | --- | --- |
| T1 | Not run | Common integration environment | Pending | none |

##### Closure Evidence

- Not run: the first-start write is reported by the tcmd session from the real TC-32 and the real E-TC of 2026-12-07 (tcmd commits c4cbd19 and a136d25).

##### GitHub Projection

Title: none
Labels: none
GitHub Milestone: none
Observed State: none
Observed Labels: none
Observed Milestone: none
Last Compared: never

#### M15 - Scale, Filter And Device Information Records Empty After A Start With The Unit Off

Origin: 9c39e49 / M15
Identity History: none
GitHub Issue: none
Status: Open

##### Summary

The tcmd session reported on 2026-12-07 that, when an IOC is started while the unit is off and the unit is switched on later, the Scale and Filter records stay INVALID and the device information records stay empty (model number 0, text records empty, poll sleep INVALID) after the first connection, until the IOC is restarted with the unit on, which clears them. It saw this on the real TC-32 and on the real E-TC, both with measComp 1612c38, and the result was the same with and without the reconnect records (tcmd 543f4cd and 781e09c), so those records neither cause nor fix it. With the unit on at the IOC start it saw no such state on either device. The tcmd session also reported that the E-TC calibration table record (`UnitCalTable`) stays in the Factory state with severity INVALID for a whole run even when the IOC starts with the unit on, until a client writes it.

On 2026-12-09 (UTC) four fixture cases, added in commit 82aca99, reproduced the state with the real driver, the shipped templates and a simulated TC-32. With the unit off at the start, every record below still failed at the second reading, 30 seconds after the first connection: the Scale and Filter records of channels 0 and 31, `PollSleepMS`, `ModelNumber` and `Bank0CalTable` stay INVALID, and `ModelName` and `FirmwareVersion` stay empty with no alarm; the type and open detection of channel 0 also stay INVALID unless the reconnect records are loaded and the records already hold a value. When the records were written before the connection, as an autosave restore or a client would, the reconnect records filled only the type and open detection, and Scale, Filter and `PollSleepMS` stayed INVALID. With the unit on at the start everything was filled except `Bank0CalTable`.

The cause has three parts. The output records with `PINI=YES` (Scale, Filter, `PollSleepMS`) are written once at the IOC start, the write fails while the port is disconnected, and nothing writes them again at the first connection; the reconnect records process only the type and open detection. The input records with `PINI=YES` and no scan (`ModelName`, `ModelNumber`, `FirmwareVersion`) are read once at the start, before the driver has the values, and nothing processes them again. The calibration table record is an output record with no `PINI` and no readback, so it never shows the value the device holds, with the unit on or off. The tcmd lab IOC showed the type and open detection filled with the reconnect records because autosave restored the type and a site record gave the open detection an initial value before the first connection, so a record that holds no value stays INVALID after being processed again.

The fix is in commit ee5428e on the branch `fix-cold-start-records`, which is pushed and not merged into the branch `site`. It changes templates only and no driver code, because the driver already reads the calibration table type from the unit at each connection and publishes it. The reconnect template of the channels processes `Scale` and `Filter` as well, a new template `measCompDeviceReconnect.template` processes `PollSleepMS` once for each port, `Scale` and `Filter` hold the value 0 and an undefined state of 0 (the driver defaults) so they are defined without an autosave file, the device information records scan on I/O interrupt, and both `CalTable` records have the asyn readback. The fixture case `temperature-cold-start` (no reconnect records) was removed, because the output records are written again only by the reconnect records, which a site has to load; the `-reapply` case does not judge the type and open detection, whose first value at a start without an autosave file is row M14. The fixture has no E-TC cold-start case, so the E-TC `UnitCalTable` is first checked by the real-unit run. `Bank0RejectFreq` has the same gap as `Bank0CalTable` (an output record with no readback) and is not changed.

##### Scope

Find the cause and decide whether the records are filled at the first connection without an IOC restart, or record that they need not be. The calibration table records (`CalTable` of the temperature bank and `UnitCalTable` of the E-TC) belong to this row.

Out of scope: the thermocouple type and open detection, which the reconnect records already send (row M12).

##### Completion Criteria

- The cause is recorded, and the owner decides, with a dated decision, whether the row moves to Not started, Deferred or retired.

##### Dependencies And Decisions

- Decision Date: 2026-12-08. The owner chose to register this observation as a backlog row with the priority undecided.
- Decision Date: 2026-12-08. The owner left the choice of the fix to this session and set the calibration table records into this row. The fix is chosen by record kind: the output records are processed again at the first connection (the reconnect records are extended to Scale and Filter of every channel, and to `PollSleepMS` once per device), an output record that no autosave file restores gets a default value equal to the driver default, the input records are scanned on I/O interrupt and published by the driver at the first connection, and the calibration table record gets a readback that the driver publishes. Whether the driver reads the calibration table type from the device is not yet known.
- The tcmd session keeps the real-unit runs, its report and its site copies of the templates, which follow a change of the shipped templates; the tcmd session agreed to this split on 2026-12-08.
- Decision Date: 2026-12-09. The owner directed the implementation on a branch. The answer to the open question of the 2026-12-08 decision is that the driver reads the calibration table type from the unit at each connection, so the calibration table needed no driver change. The merge of the branch into `site` is not decided; the tcmd session plans the real-unit run as a new work row of its own and the owner of that session sets its order (2026-12-09).

##### Implementation Plan

Plan Status: draft
Plan Acceptance: none
Implementation Authorization: 2026-12-09, the owner directed the implementation on a branch; no other authorization
Superseded Plan Artifacts: none

1. Reproduce the symptom on fixture cases that start the IOC with the unit off, with and without the reconnect records, and with the records written before the connection; done by commit 82aca99.
2. Change the templates by record kind as in the second decision of 2026-12-08 and make the fixture cases pass; done by commit ee5428e on the branch `fix-cold-start-records` (T3).
3. The tcmd session runs the real-unit check on the TC-32 and the E-TC after the change, with its site copies of the templates following the shipped ones; its before-run is its record of tcmd commit 435f380 on measComp f95e8a3, which differs from the branch in templates, tests and documents only.
4. The owner decides when the branch is merged into `site`.

##### Test Plan

| Label | Layer | Method | Environment | Expected Result |
| --- | --- | --- | --- | --- |
| T1 | Integration | Run the four cases `temperature-cold-start`, `temperature-cold-start-reapply`, `temperature-cold-start-values` and `temperature-cold-start-online` of `tests/test_reconnect.pl`: the unit off or on at the IOC start, the unit switched on, and the Scale, Filter, type, open detection, `PollSleepMS`, `Bank0CalTable` and device information records read after the first connection and again after 30 seconds without a restart. | Common integration environment with the TC32 fixture | Every record has severity 0 and a defined value and the text records are not empty, with the unit off and with the unit on; before any change the cases with the unit off fail and the unit-on case fails on `Bank0CalTable` only. |
| T2 | Real unit | The tcmd session starts its IOC with the unit off, switches the unit on and, without a restart, reads Scale, Filter, device information, `PollSleepMS` and the calibration table record within 3 minutes, on the TC-32 and the E-TC; one TC-32 channel with a non-default Scale restored by autosave. | The tcmd laboratory with the real TC-32 and E-TC | The records hold the values of a start with the unit on, all without alarm, and the type and open detection are unchanged. |
| T3 | Integration | On the branch `fix-cold-start-records`, run the three cases `temperature-cold-start-reapply`, `temperature-cold-start-values` and `temperature-cold-start-online`, and the cases that load the changed templates or the reconnect records: `temperature-reapply-offline`, `temperature-reapply-cycle`, `temperature-array`, `temperature-diagnostics`, `temperature-sensor`, `etc-connect`, `etc-sensor`, `etc-reapply-offline`, `etc-calibration`, `etc-calibration-cycle`, `read-error`, `reconnect` and `silent-device`. | Common integration environment with the TC32 and the E-TC fixtures | Every case passes, and the three cold-start cases leave no judged record unfilled. |

##### Verification Results

| Label | Observed At | Environment | Result | Evidence |
| --- | --- | --- | --- | --- |
| T1 | 2026-12-09T09:42:50Z to 09:45:12Z | Debian 13; real IOC, Base 7.0.10, asyn 4.46.0, ULDAQ 1.2.2 with the net-timeout patch (uldaq-env 5bf26d9, library SHA-256 starting 6063544814); simulated TC-32; the test IOC built from the files of commit 82aca99 | Fail before any change, which reproduces the symptom: `temperature-cold-start` and `temperature-cold-start-reapply` fail at the second reading with 11 of 11 records unfilled (the nine numeric records INVALID, `ModelName` and `FirmwareVersion` empty); `temperature-cold-start-values` fails with `T0TCType` and `T0OpenTCDetect` filled and the other nine unfilled; `temperature-cold-start-online` fails with `Bank0CalTable` only. The existing `temperature-reapply-offline` case passes on the same build. | `work/tmp/m15-head/`: `temperature-cold-start.json`, `temperature-cold-start-reapply.json`, `temperature-cold-start-values.json`, `temperature-cold-start-online.json`, `temperature-reapply-offline.json`; the cases are in commit 82aca99 |
| T2 | Not run | The tcmd laboratory | Pending | none |
| T3 | 2026-12-09T10:54:59Z to 11:01:19Z | Debian 13; real IOC, Base 7.0.10, asyn 4.46.0, ULDAQ 1.2.2 with the net-timeout patch (uldaq-env 5bf26d9, library SHA-256 starting 6063544814); simulated TC-32 and E-TC; the test IOC built from the files of commit ee5428e | Pass: the 16 cases pass, and `temperature-cold-start-reapply`, `temperature-cold-start-values` and `temperature-cold-start-online` each leave 0 unfilled records (the `-reapply` case does not judge the type and open detection). The cases outside this list (enum, bounds, MAC, endpoint and digital cases) were not run. | `work/tmp/m15-fix2/`: one `<case>.json` for each case; the code is in commit ee5428e |

##### Closure Evidence

- Not closed: the fix is in commit ee5428e on the branch `fix-cold-start-records`, not merged into `site`, and its real-unit check (T2) is not run. The reproduction is the fixture run of T1 above and the fix is passed by T3. The real-unit baseline before any change is in the tcmd session's record: tcmd commit 435f380, its register row M4 results T1, T2, T5, T6 and T11, run with measComp f95e8a3 and ULDAQ 5bf26d9; they show the same state as T1 above on the TC-32 and the E-TC, and the E-TC `UnitCalTable` INVALID with the unit on. The `Bank0CalTable` of the TC-32 was not observed on a real unit; its state rests on the fixture.
- The first report of the symptom is from the real TC-32 and the real E-TC of 2026-12-07 (tcmd commits c4cbd19 and a136d25, section "IOC started before the unit, with and without the reconnect records" of `docs/tcmd_real_device_verification.md`).

##### GitHub Projection

Title: none
Labels: none
GitHub Milestone: none
Observed State: none
Observed Labels: none
Observed Milestone: none
Last Compared: never

#### M16 - Repeated Writes Of The Type And Open Detection At A Start And At A Recovery

Origin: 9c39e49 / M16
Identity History: none
GitHub Issue: none
Status: Open

##### Summary

The tcmd session counted, from a packet capture on the real TC-32 on 2026-12-07 with the reconnect records, 64 type writes at an IOC start with the unit on and, at each recovery after a loss, 64 type writes and 33 detection writes. The tcmd session attributed the writes at the start to the PINI records and their fanout, and the writes at a recovery to the driver restore and the fanout; the open detection is one setting for the unit that each channel record writes. The values were the same each time and no harm was seen. No capture was made on the E-TC. This session read the restore code (`restoreTemperatureConfig()`) but did not count the writes.

##### Scope

Decide whether to reduce the repeated writes, or record that the repeated writes of the same values need not be reduced.

Out of scope: the values written, and the sites' reconnect records.

##### Completion Criteria

- The owner decides, with a dated decision, and the row is then moved to Not started, Deferred or retired.

##### Dependencies And Decisions

- Decision Date: 2026-12-08. The owner chose to register this observation as a backlog row with the priority undecided.

##### Implementation Plan

Plan Status: draft
Plan Acceptance: none
Implementation Authorization: none
Superseded Plan Artifacts: none

1. Count the writes of one start and of one recovery on a fixture; no implementation until the owner moves the row.

##### Test Plan

| Label | Layer | Method | Environment | Expected Result |
| --- | --- | --- | --- | --- |
| T1 | Integration | Run a case with the reconnect records loaded and count the type and open-detection write commands that the fixture receives at an IOC start and at a recovery. | Common integration environment with the TC32 or the E-TC fixture | The counts are recorded and the owner decides from them; the real TC-32 showed 64 type writes at a start and 64 type and 33 detection writes at a recovery. |

##### Verification Results

| Label | Observed At | Environment | Result | Evidence |
| --- | --- | --- | --- | --- |
| T1 | Not run | Common integration environment | Pending | none |

##### Closure Evidence

- Not run: the counts are reported by the tcmd session from the real TC-32 of 2026-12-07 (tcmd commit c4cbd19).

##### GitHub Projection

Title: none
Labels: none
GitHub Milestone: none
Observed State: none
Observed Labels: none
Observed Milestone: none
Last Compared: never

#### G1 - USB Board For Hardware Verification

Origin: 9c39e49 / G1
GitHub Issue: none
Status: Complete

##### Summary

M7 and M8 need a hardware check on a USB board: M7 on a board with a pulse generator (USB-1608G, USB-1608HS-2AO or USB-1808) or a waveform generator, M8 on a USB-2408-2AO. The owner has not confirmed that a USB board exists or which model it is. The responsible party is the owner; the affected work is M7 and M8. The regression checks of both do not depend on this gate.

##### Completion Criteria

- The owner confirms a USB board and its model, and the model is one of the boards that exercise M7 or M8, or the owner decides to waive the hardware check with a dated decision.

##### Verification Results

| Observed At | Result | Evidence |
| --- | --- | --- |
| 2026-11-08 | Pending | The owner does not know the model or whether the board exists. |
| 2026-11-11 | Waived | The owner has no USB board, so the hardware check is waived and M7 and M8 are retired. |

##### Closure Evidence

- Retired 2026-11-11 in the same change as its last dependents M7 and M8: the owner declined this work because the site has no USB board and runs network TC-32 and E-TC devices only, so the gate is no longer required. The Completion Criterion is met by the dated decision of the owner to waive the hardware check.

## History

| Reset Date | Prior State Commit |
| --- | --- |
| 2026-11-08 | 9c39e491e463fac77f15cfcec16aa8b4a97cbf10 |
