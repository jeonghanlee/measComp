# Work Register

Release line: site (unversioned)
Milestone index: 84122eb
Canonical path: `docs/milestone-84122eb.md`
Canonical branch or ref: site
Git upstream: origin/site
Remote tracker: none; GitHub milestone 2 of jeonghanlee/measComp, "Network thermocouple acquisition", is closed (2026-12-08), and no issue of the repository is open: issue [#16](https://github.com/jeonghanlee/measComp/issues/16) of row M4 and issue [#19](https://github.com/jeonghanlee/measComp/issues/19) of row M9 are closed (observed 2026-12-28T21:35Z)

Next session entry point: No row of `## Milestone` is open. In `## Backlog` only M13 is left, the open detection records that can differ from the unit, which the owner deferred on 2026-12-30 (2026-12-29 PST); its detail holds the finding and three ways to go on. Ask the owner for the next work. The head of `site` holds a driver change that no tag contains: commit 0bd4151 (row M2) prints a lasting analog input error once per channel; on 2026-12-29 the lab EPICS-env session was told that the TC-32 and the E-TC do not need it, and the office one that it need not wait for it with 4.4-2. When the next tag, 4.4-3, is made is not decided; the proposal made to the owner is to wait for a further change. The measComp tag 4.4-2 is on d3a3e41 since 2026-12-29 and requires the uldaq-env tag 1.2.2-4 (df3beb4), because the case `etc-calibration` fails with an earlier library (row M12); both are installed in the lab tree since that day, and both names were sent to the lab and the office EPICS-env sessions (the office session passed all 53 cases with both on EPICS Base 7.0.11, on Debian 13 and Rocky Linux 8.10, and pins both). The ULDAQ patch of row M11 has the uldaq-env tag 1.2.2-3 on d359f98 since 2026-12-29; the tag and the measComp merge commit 80621a6 were sent on that day to the office EPICS-env session, which pinned measComp 4.4-1 and uldaq-env 1.2.2-3 in its commit b9af662 of that day and pins measComp 4.4-2 with uldaq-env 1.2.2-4 since its commit 64ed45e (2026-12-30, 2026-12-29 PST), and the tag to the lab EPICS-env session. The writes that the library still does not check for a refusal are listed in jeonghanlee/uldaq-env#8, which is open. The fork has its first own tag since 2026-12-29: 4.4-1 on 22fc011, where 4.4 is the upstream version and 1 the serial of the fork; its driver, records and tests equal 80621a6 and a4de240, it requires uldaq-env 1.2.2-3, and it was sent to the lab and the office EPICS-env sessions on that day. Later changes are made on `site` without a branch (decided 2026-12-28). The cold-junction part of M3, two records of the E-TC decided on 2026-12-29, is in commit 62287f3, which 4.4-2 contains and 4.4-1 does not, and M3 is Complete since that day. The release tally of `## Milestone` is seven M rows and one G row: all Complete. The branch `site` holds the start-value fix since the merge commit c5f4c30 (2026-12-11) and the single-writer change of the thermocouple settings since the merge commit 017ec97 (2026-12-17); 017ec97 was sent to the office EPICS-env session on 2026-12-23 and to the lab EPICS-env and lab tcmd sessions on 2026-12-24, with the M9 plan; on 2026-12-29 the lab EPICS tree holds the directories measComp-1612c38, measComp-1f3d7ad, measComp-2a21850, measComp-2a4d74f, measComp-a4de240, measComp-767d096, measComp-4.4.2 (the tag 4.4-2), measComp-8963799, measComp-c38974e and measComp-f95e8a3, and its link `modules/measComp` points to measComp-c38974e (recheck: `ls` of the `modules` directory and `readlink` of that link); the newest installed measComp is 4.4.2, and the ULDAQ library of the tree is built from uldaq-env 1.2.2-4, which every measComp directory of the tree loads; the EPICS-env session installs a new commit after its owner authorizes it; the tcmd session reported that its site database has `PINI=NO` on the four setting records (tcmd commit 4ef1d0b) and `OpenTCDetect` VAL 1 with no init record, that its 24-hour run on measComp-2a4d74f ended on 2026-12-29 (row M9), and that its checks of 2026-12-29 used measComp-a4de240 with tcmd d22df3a on the TC-32 (row M11) and measComp-767d096 with later tcmd changes on the E-TC (row M3, T8, and row M12, T4); which measComp directory the tcmd repository pins outside its tests was not reported.

## Scope

This document tracks the unfinished work of the independently maintained `site` branch of measComp that the previous generation (documents of commit 84122eb, file `docs/milestone-9c39e49.md`) carried forward, one Milestone row and six Backlog rows, and the Backlog row M8 that was added on 2026-12-09. It owns their scope, plans, tests, verification results and closure evidence. GitHub retains only live issue state.

The common integration environment is Linux with the real measComp driver, EPICS Base 7.0.10, asyn 4.46.0 and ULDAQ 1.2.2 with the net-timeout patch (uldaq-env 1.2.2-4 for the work after row M12; a result observed before 2026-12-28T20:22Z (2026-12-28 12:22 PST), when d359f98 was committed, that names no uldaq-env version used 5bf26d9). Extend the shipped Perl and Bash tests and retain `tests/reconnect_ioc.cpp`; use external device protocol fixtures (`tests/TC32.pm`, `tests/ETC.pm`, `tests/E1608.pm`) without replacing internal driver, asyn or ULDAQ functions. Record the source commit, the dependency identities, the assertions and the native IOC exit status of each executed check. A check that reproduces a defect must fail for the intended assertion on the affected baseline and pass on the fixed code; setup and build failures do not establish a regression.

**Out of scope:** changes to the ULDAQ library itself, which jeonghanlee/uldaq-env tracks; release numbering, tags and deployment; a general qualification of Windows, USB boards or hardware power cycling; the site databases of the tcmd repository. Changes to `docs/reconnection.md` and `tests/README.md` belong to the affected work unit when behavior or test invocation changes.

## Milestone

### Work

| ID | Work unit | Type | Status | Ready | Deps | Done when / Evidence |
| --- | --- | --- | --- | --- | --- | --- |
| M1 | Scale, Filter and device information records empty after a start with the unit off | Carry-forward | Complete | No | | After an IOC start with the unit off, with the reconnect records loaded, the Scale, Filter, PollSleepMS, device information and calibration table records are valid and filled after the first connection without an IOC restart, on the real TC-32 and E-TC, and the fix is merged into `site`; the cause is found by the fixture cases of commit 82aca99 and the fix is commits ee5428e and bd6694c, merged into `site` as a174f28, which pass their fixture cases (T3, T4, T6); the real-unit check passed on ee5428e (T2, tcmd commit 30a9ce5) and on bd6694c for the E-TC `UnitCalTable` (T5, tcmd commit c65c45c), and is not run for the TC-32 bank records or a unit holding the field table, which the owner accepted on 2026-12-10; observed on the real TC-32 and E-TC on 2026-12-07; [detail](#m1---scale-filter-and-device-information-records-empty-after-a-start-with-the-unit-off) |
| M6 | First value of the thermocouple type and open detection at a start without an autosave file | Carry-forward | Complete | No | | At an IOC start without an autosave file the unit receives the type and open detection the database gives `TCType` and `OpenTCDetect`, with the unit on, and with the unit off when the reconnect records are loaded, and the fix is merged into `site`; the driver holds no default for the two parameters and the template gives type J and detection disabled (commit a4c356b), whose fixture cases pass and fail on the prior driver (T1, T2), merged into `site` as c5f4c30; no real-unit check is required, decided 2026-12-11; a first start on the real TC-32 changed type K to J on 2026-12-07; issue #17, closed; [detail](#m6---first-value-of-the-thermocouple-type-and-open-detection-at-a-start-without-an-autosave-file) |
| M7 | Repeated writes of the type and open detection at a start and at a recovery | Carry-forward | Complete | No | | With the reconnect records loaded and `PINI=NO`, each connection (a start with the unit on or off, a recovery) sends one type write and one open detection write per record, a put of the held value still reaches the unit, and the fix is merged into `site`; the reconnect records are the single writer, the `PINI` of the four temperature output records is the macro `$(PINI=YES)`, and the driver restore no longer writes the type and open detection, in commit f5a90aa, whose fixture cases pass and fail on the prior driver (T1-T3), merged into `site` as 017ec97 on 2026-12-17; decided with the tcmd and EPICS-env sessions on 2026-12-11; issue #18, closed; [detail](#m7---repeated-writes-of-the-type-and-open-detection-at-a-start-and-at-a-recovery) |
| M9 | Poll time record valid while the unit is disconnected | Carry-forward | Complete | No | | While the unit is disconnected `PollTimeMS` shows an alarm as the measured value records do, and after the reconnection it shows the new poll duration without an alarm, verified with a fixture case that fails on the driver before the change and on the real TC-32 by the tcmd session, and the fix is merged into `site`; observed on the real TC-32 on 2026-12-24 with 1f3d7ad; issue #19; [detail](#m9---poll-time-record-valid-while-the-unit-is-disconnected) |
| M10 | Intermittent failures of the E-1608 bounds cases | Carry-forward | Complete | No | | The cases `bounds-e1608-online` and `bounds-e1608-offline` no longer fail at `polling stopped before no-sample check` or at `startup A0 raw 32768 reached device path`, shown by a run count chosen from the failure rate measured before the change, and every other case still passes; reported by the office EPICS-env session on 2026-12-26 (17 failures in 120 runs on 1f3d7ad and 2a4d74f); [detail](#m10---intermittent-failures-of-the-e-1608-bounds-cases) |
| M11 | Type writes dropped by the TC-32 without an error | Carry-forward | Complete | No | G1 | The cause of the dropped thermocouple type writes is known from a real TC-32 run, and the driver either sends the 32 types of a connection so that none is dropped, or the owner records that it need not, verified by reading the types back from the unit; observed by the tcmd session on 2026-12-26 (14 of 32 back-to-back writes of a plain ULDAQ client dropped with no error); [detail](#m11---type-writes-dropped-by-the-tc-32-without-an-error) |
| M12 | Factory calibration table write of the E-TC | Milestone | Complete | No | | A write of the Factory state to an E-TC selects the factory table and keeps the open detection, shown by the case `etc-calibration` with a ULDAQ library that contains uldaq-env df3beb4, which fails with the earlier library, and on the real E-TC by the tcmd session, and the documents name the library it needs; done in commit 7464cc8 and closed 2026-12-29 on T1 to T4; [detail](#m12---factory-calibration-table-write-of-the-e-tc) |
| G1 | Real TC-32 run of the dropped-write test by the tcmd session | External gate | Complete | No | | The tcmd session reports the result of M11 / T1, run on the lab TC-32 with its owner's consent; requested on 2026-12-26; [detail](#g1---real-tc-32-run-of-the-dropped-write-test-by-the-tcmd-session) |

Current status: seven Complete; the external gate G1 Complete.

### Assignment History

| Work Identity | From Canonical | To Canonical | Target Commit | Authority Moved At |
| --- | --- | --- | --- | --- |
| 84122eb / M6 (M6) | site, `docs/milestone-84122eb.md`, `## Backlog` | site, `docs/milestone-84122eb.md`, `## Milestone` | this synchronization commit | this synchronization commit |
| 84122eb / M7 (M7) | site, `docs/milestone-84122eb.md`, `## Backlog` | site, `docs/milestone-84122eb.md`, `## Milestone` | this synchronization commit | this synchronization commit |

### Milestone Details

#### M1 - Scale, Filter And Device Information Records Empty After A Start With The Unit Off

Origin: 84122eb / M1
Identity History: none
GitHub Issue: none
Status: Complete

##### Summary

The tcmd session reported on 2026-12-07 that, when an IOC is started while the unit is off and the unit is switched on later, the Scale and Filter records stay INVALID and the device information records stay empty (model number 0, text records empty, poll sleep INVALID) after the first connection, until the IOC is restarted with the unit on, which clears them. It saw this on the real TC-32 and on the real E-TC, both with measComp 1612c38, and the result was the same with and without the reconnect records (tcmd 543f4cd and 781e09c), so those records neither cause nor fix it. With the unit on at the IOC start it saw no such state on either device. The tcmd session also reported that the E-TC calibration table record (`UnitCalTable`) stays in the Factory state with severity INVALID for a whole run even when the IOC starts with the unit on, until a client writes it.

On 2026-12-09 (UTC) four fixture cases, added in commit 82aca99, reproduced the state with the real driver, the shipped templates and a simulated TC-32. With the unit off at the start, every record below still failed at the second reading, 30 seconds after the first connection: the Scale and Filter records of channels 0 and 31, `PollSleepMS`, `ModelNumber` and `Bank0CalTable` stay INVALID, and `ModelName` and `FirmwareVersion` stay empty with no alarm; the type and open detection of channel 0 also stay INVALID unless the reconnect records are loaded and the records already hold a value. When the records were written before the connection, as an autosave restore or a client would, the reconnect records filled only the type and open detection, and Scale, Filter and `PollSleepMS` stayed INVALID. With the unit on at the start everything was filled except `Bank0CalTable`.

The cause has three parts. The output records with `PINI=YES` (Scale, Filter, `PollSleepMS`) are written once at the IOC start, the write fails while the port is disconnected, and nothing writes them again at the first connection; the reconnect records process only the type and open detection. The input records with `PINI=YES` and no scan (`ModelName`, `ModelNumber`, `FirmwareVersion`) are read once at the start, before the driver has the values, and nothing processes them again. The calibration table record is an output record with no `PINI` and no readback, so it never shows the value the device holds, with the unit on or off. The tcmd lab IOC showed the type and open detection filled with the reconnect records because autosave restored the type and a site record gave the open detection an initial value before the first connection, so a record that holds no value stays INVALID after being processed again.

The fix is two commits made on the branch `fix-cold-start-records` and merged into the branch `site` as a174f28 on 2026-12-10. Commit ee5428e changes templates only and no driver code, because the driver already reads the calibration table type from the unit at each connection and publishes it. The reconnect template of the channels processes `Scale` and `Filter` as well, a new template `measCompDeviceReconnect.template` processes `PollSleepMS` once for each port, `Scale` and `Filter` hold the value 0 and an undefined state of 0 (the driver defaults) so they are defined without an autosave file, the device information records scan on I/O interrupt, and both `CalTable` records have the asyn readback. The fixture case `temperature-cold-start` (no reconnect records) was removed, because the output records are written again only by the reconnect records, which a site has to load; the `-reapply` case does not judge the type and open detection, whose first value at a start without an autosave file is row M6. The real-unit run of the tcmd session on ee5428e (T2) filled Scale, Filter, TCType, OpenTCDetect, PollSleepMS and the device information records at the first connection on the TC-32 and the E-TC with the unit off at the IOC start, and showed that `UnitCalTable` reads Factory without alarm from the IOC start, also with the unit off, because the driver holds the factory table before any connection. Commit bd6694c, also on the branch, marks the calibration table and the TC32 mains rejection frequency as not connected from the start and whenever the port is disconnected, and valid only after a connection has read them from the unit, so `Bank0CalTable`, `Bank0RejectFreq` and `UnitCalTable` show an alarm before the first connection and while the unit is off and show the reported values after it answers (T4); `Bank0RejectFreq` now carries the asyn readback like the calibration table records. The real-unit run of the tcmd session on bd6694c (T5) showed the E-TC `UnitCalTable`, which held Factory, as Factory with COMM INVALID before any connection, as Factory without alarm at the connection and as COMM INVALID again through a 2-minute power loss. The update of a record by a unit that holds the field table or 50 Hz is checked on the fixture only, and the TC-32 `Bank0CalTable` and `Bank0RejectFreq` were not run on a real unit, because the tcmd site database loads neither record.

##### Scope

Find the cause and fill the records at the first connection without an IOC restart. The calibration table records (`CalTable` of the temperature bank and `UnitCalTable` of the E-TC) and the mains rejection frequency record `Bank0RejectFreq` belong to this row.

Out of scope: the thermocouple type and open detection, which the reconnect records already send (row M4).

##### Completion Criteria

- The real-unit checks T2 and T5 pass on the TC-32 and the E-TC with the branch; the owner accepted on 2026-12-10 the part that ran (T2 on both units, T5 on the E-TC `UnitCalTable` only), so this criterion is met.
- The owner decides when the branch `fix-cold-start-records` is merged into `site`; merged on 2026-12-10, so this criterion is met.

##### Dependencies And Decisions

- Decision Date: 2026-12-08. The owner left the choice of the fix to this session and set the calibration table records into this row. The fix is chosen by record kind: the output records are processed again at the first connection (the reconnect records are extended to Scale and Filter of every channel, and to `PollSleepMS` once per device), an output record that no autosave file restores gets a default value equal to the driver default, the input records are scanned on I/O interrupt and published by the driver at the first connection, and the calibration table record gets a readback that the driver publishes.
- The tcmd session keeps the real-unit runs, its report and its site copies of the templates, which follow a change of the shipped templates; the tcmd session agreed to this split on 2026-12-08.
- Decision Date: 2026-12-09. After the real-unit result of the tcmd session the owner chose to fix in the driver the display of the calibration table before the unit has answered, to apply the same to the mains rejection frequency, to keep the ULDAQ link of the support library out of this row (row M8), and to describe in `docs/reconnection.md` what a site record that follows `Scale` sees at the first connection.
- Decision Date: 2026-12-09. The owner directed the implementation on a branch. The driver reads the calibration table type from the unit at each connection, so the calibration table needed no driver change. The merge of the branch into `site` is not decided; the tcmd session plans the real-unit run as a new work row of its own and the owner of that session sets its order (2026-12-09). The owner has not ranked this row against the Backlog rows.
- Decision Date: 2026-12-10. After the real-unit results of T2 and T5 the owner accepted the real-unit coverage as it stands: the TC-32 bank records (`Bank0CalTable`, `Bank0RejectFreq`) and a unit that holds the field table or 50 Hz are checked on the fixture only, and no further real-unit run is required for this row. The row closes as Complete when the branch `fix-cold-start-records` is merged into `site`.
- Decision Date: 2026-12-25. The owner chose to record the conclusions the tcmd session reported on 2026-12-25 (T7). `Scale` and `Filter` carry no asyn readback, as agreed with the tcmd session: its stated reason, that a driver value could replace the record value before the reconnect write, was not checked by execution.

##### Implementation Plan

Plan Status: draft
Plan Acceptance: none
Implementation Authorization: 2026-12-09, the owner directed the implementation on a branch and the driver change of commit bd6694c; no other authorization
Superseded Plan Artifacts: none

1. Reproduce the symptom on fixture cases that start the IOC with the unit off, with and without the reconnect records, and with the records written before the connection; done by commit 82aca99.
2. Change the templates by record kind as in the decision of 2026-12-08 and make the fixture cases pass; done by commit ee5428e on the branch `fix-cold-start-records` (T3); the display of the calibration table and the rejection frequency before the unit has answered is done by commit bd6694c on the same branch (T4).
3. The tcmd session runs the real-unit check on the TC-32 and the E-TC after the change, with its site copies of the templates following the shipped ones; its before-run is its record of tcmd commit 435f380 on measComp f95e8a3, which differs from the branch in templates, tests and documents only. Done for commit ee5428e (T2) and, for the E-TC `UnitCalTable`, for commit bd6694c (T5); the TC-32 bank records and a unit holding the field table were not run.
4. The owner decides when the branch is merged into `site`; done by merge commit a174f28 on 2026-12-10.

##### Test Plan

| Label | Layer | Method | Environment | Expected Result |
| --- | --- | --- | --- | --- |
| T1 | Integration | Run the cases `temperature-cold-start-reapply`, `temperature-cold-start-values` and `temperature-cold-start-online` of `tests/test_reconnect.pl` (before the change also `temperature-cold-start`, with no reconnect records): the unit off or on at the IOC start, the unit switched on, and the Scale, Filter, type, open detection, `PollSleepMS`, `Bank0CalTable` and device information records read after the first connection and again after 30 seconds without a restart. | Common integration environment with the TC32 fixture | Every record has severity 0 and a defined value and the text records are not empty, with the unit off and with the unit on; before any change the cases with the unit off fail and the unit-on case fails on `Bank0CalTable` only. |
| T2 | Real unit | The tcmd session starts its IOC with the unit off, switches the unit on and, without a restart, reads Scale, Filter, device information, `PollSleepMS` and the calibration table record within 3 minutes, on the TC-32 and the E-TC; one TC-32 channel with a non-default Scale restored by autosave. | The tcmd laboratory with the real TC-32 and E-TC | The records hold the values of a start with the unit on, all without alarm, and the type and open detection are unchanged. |
| T3 | Integration | On the branch `fix-cold-start-records`, run the three cases `temperature-cold-start-reapply`, `temperature-cold-start-values` and `temperature-cold-start-online`, and the cases that load the changed templates or the reconnect records: `temperature-reapply-offline`, `temperature-reapply-cycle`, `temperature-array`, `temperature-diagnostics`, `temperature-sensor`, `etc-connect`, `etc-sensor`, `etc-reapply-offline`, `etc-calibration`, `etc-calibration-cycle`, `read-error`, `reconnect` and `silent-device`. | Common integration environment with the TC32 and the E-TC fixtures | Every case passes, and the three cold-start cases leave no judged record unfilled. |
| T4 | Integration | Run the cases `temperature-calibration-reported` and `etc-calibration-reported` of `tests/test_reconnect.pl`: the IOC starts with the unit off while the fixture holds the field calibration table (and, for the TC32, 50 Hz); read `Bank0CalTable` and `Bank0RejectFreq` (`UnitCalTable` for the E-TC) before the first connection, after the unit is switched on, while the unit is off after a loss, and after it returns. | Common integration environment with the TC32 and the E-TC fixtures | An alarm before the first connection, the field table and 50 Hz with severity 0 after the unit answers, an alarm again while the unit is off, and the reported values again when it returns; before the change the records show the factory table without alarm before the first connection. |
| T5 | Real unit | The tcmd session runs the branch at commit bd6694c: with the unit off at the IOC start the calibration table records of the E-TC and the TC-32 and the rejection frequency record of the TC-32 show an alarm; with the unit on they show the values the unit reports; after a power loss they show the alarm again; a unit that holds the field table or 50 Hz tests the update itself. | The tcmd laboratory with the real TC-32 and E-TC | The records follow the unit as in T4, and a unit holding a value other than the driver default shows that value. |
| T6 | Integration | On the merged head of `site` run the cases of T3 and T4. | Common integration environment with the TC32 and the E-TC fixtures | Every case passes. |
| T7 | Real unit | The tcmd session runs measComp 2a21850 with `PINI=NO` on the four setting records and the reconnect records: an IOC start with the unit off and a power-off of about 2 minutes with the IOC running, reading `Scale` and `Filter`. | The tcmd laboratory with the real TC-32 and E-TC | `Scale` and `Filter` without alarm before the first connection, during the loss and after it. |

##### Verification Results

| Label | Observed At | Environment | Result | Evidence |
| --- | --- | --- | --- | --- |
| T1 | 2026-12-09T09:42:50Z to 09:45:12Z | Debian 13; real IOC, Base 7.0.10, asyn 4.46.0, ULDAQ 1.2.2 with the net-timeout patch (uldaq-env 5bf26d9, library SHA-256 starting 6063544814); simulated TC-32; the test IOC built from the files of commit 82aca99 | Fail before any change, which reproduces the symptom: `temperature-cold-start` and `temperature-cold-start-reapply` fail at the second reading with 11 of 11 records unfilled (the nine numeric records INVALID, `ModelName` and `FirmwareVersion` empty); `temperature-cold-start-values` fails with `T0TCType` and `T0OpenTCDetect` filled and the other nine unfilled; `temperature-cold-start-online` fails with `Bank0CalTable` only. The existing `temperature-reapply-offline` case passes on the same build. | `work/tmp/m15-head/` (git-ignored scratch of the prior generation): the `<case>.json` files; the cases are in commit 82aca99 |
| T2 | 2026-12-09 (tcmd commits 30a9ce5 and ffe6928) | The tcmd laboratory with the real TC-32 and E-TC; measComp ee5428e built in a scratch clone outside the lab tree, and the installed f95e8a3 for the second run; ULDAQ 5bf26d9 | Pass on ee5428e: with the IOC started with the unit off and the unit switched on, with no restart and no write, Scale, Filter, TCType, OpenTCDetect, PollSleepMS and the device information records were filled and without alarm at the first connection on the TC-32 and the E-TC; a start with the unit on gave the same; Kelvin restored by autosave on one TC-32 channel read 305.50 K at the first value after the connection; a 2-minute power cycle returned all records to NO_ALARM in 23.9 s (TC-32) and 22.5 s (E-TC) without a restart. Also reported: `UnitCalTable` read Factory without alarm from the IOC start, also with the unit off and during a loss, and no unit held the field table, so the update of that record by the unit was not exercised; the TC-32 `Bank0CalTable` was not run; every temperature showed value 0 with DISABLE for 3.4 to 4.0 s (TC-32) and 4.0 s (E-TC) at the first connection with the unit off, caused by the scale-following limit chain of the tcmd site database. The second run (tcmd commit ffe6928, closed in 2cb8108), the committed site copies with the installed f95e8a3, filled Scale, Filter, PollSleepMS, TCType and OpenTCDetect at the first connection, so the site copies alone suffice for those, and left the device information records empty, which need the shipped `measCompDevice.template` of the branch | tcmd repository: commit 30a9ce5 (`docs/milestone-543f4cd.md`, its row M5 results T1 to T9, and the section "Results of 2026-12-09 on measComp ee5428e" of `docs/tcmd_real_device_verification.md`) and commit ffe6928 (its row M6 results T1 to T8) |
| T3 | 2026-12-09T10:54:59Z to 11:01:19Z | Debian 13; real IOC, Base 7.0.10, asyn 4.46.0, ULDAQ 1.2.2 with the net-timeout patch (uldaq-env 5bf26d9, library SHA-256 starting 6063544814); simulated TC-32 and E-TC; the test IOC built from the files of commit ee5428e | Pass: the 16 cases pass, and `temperature-cold-start-reapply`, `temperature-cold-start-values` and `temperature-cold-start-online` each leave 0 unfilled records (the `-reapply` case does not judge the type and open detection). The cases outside this list (enum, bounds, MAC, endpoint and digital cases) were not run. | `work/tmp/m15-fix2/` (git-ignored scratch of the prior generation): one `<case>.json` for each case; the code is in commit ee5428e. Rerun on 2026-12-10T02:46Z to 02:57Z with the test IOC built from the driver and test files of commit bd6694c: the same 16 cases and the two cases of T4 pass (18 cases); `silent-device` passes with the 200-second limit of the runner script and was stopped by a 100-second limit; scratch records in `work/tmp/m15-drv/` |
| T4 | 2026-12-10T02:46Z to 02:49Z (the probe of the driver before the change ran on 2026-12-09T23:18Z) | Debian 13; real IOC, Base 7.0.10, asyn 4.46.0, ULDAQ 1.2.2 with the net-timeout patch (uldaq-env 5bf26d9, library SHA-256 starting 6063544814); simulated TC-32 and E-TC; the test IOC built from the files of commit bd6694c | Pass: `temperature-calibration-reported` and `etc-calibration-reported` pass (8 and 7 checks): an alarm before the first connection, the field table (and 50 Hz for the TC-32) with severity 0 after the unit answers and as parameters 2, an alarm again while the unit is off after an injected loss, and the reported values again when it returns. Controls: without the asyn readback lines of the templates both cases fail `bank setting records show the values that the unit reports at the first connection` (the records stay undefined and INVALID); without the two calls that mark the settings as not connected both fail `bank setting records show an alarm before the first connection`; the driver before the change showed the factory table with severity 0 before the first connection | `work/tmp/m15-drv/` (the cases and the control without the readback lines), `work/tmp/proto3-build/` (the control without the not-connected marking) and `work/tmp/m15-cal/base-*.json` (the driver before the change), all git-ignored scratch; the cases and controls are in commit bd6694c |
| T5 | 2026-12-10 (tcmd commit c65c45c) | The tcmd laboratory with the real E-TC; measComp bd6694c built in a scratch clone outside the lab tree against the lab tree (library SHA-256 starting c1057af9), ULDAQ 5bf26d9; the tcmd tree at its commit eb631e5 | Pass for the E-TC `UnitCalTable`, which held Factory: with the IOC started with the unit off the record read Factory with COMM INVALID before any connection (before bd6694c it read Factory without alarm); with the unit on it read Factory NO_ALARM at the connection with the connection time stamp, the calibration dates were filled at the same time and the 8 temperatures were NO_ALARM 30.7 s after the on command; a 2-minute power cycle with the IOC running showed COMM INVALID from 5.8 s after the off command through the loss and Factory NO_ALARM again at the recovery (1 err=7 and 6 err=98), recovery in 23.8 s with no restart. Not covered: a unit that holds the field table (the update to a different value), and the TC-32 `Bank0CalTable` and `Bank0RejectFreq`, which the tcmd site database does not load. The tcmd session also changed its own scale-following limit chain (tcmd commit eb631e5), after which the first connection with the unit off showed no DISABLE on either unit | tcmd repository: commit c65c45c (`docs/milestone-543f4cd.md`, its row M8 results T1 to T4, and the section "Results of 2026-12-10 on measComp bd6694c" of `docs/tcmd_real_device_verification.md`) |
| T6 | 2026-12-10T19:33:43Z to 19:40:25Z | Debian 13; real IOC, Base 7.0.10, asyn 4.46.0, ULDAQ 1.2.2 with the net-timeout patch (uldaq-env 5bf26d9); simulated TC-32 and E-TC; the test IOC built from the merged head 8963799 | Pass: the 18 cases pass, 172 checks and no failed check. The enum, bounds, MAC, endpoint and digital cases were not run | `work/tmp/merged-fixture/`: one `<case>.json` for each case (git-ignored scratch) |
| T7 | 2026-12-25 | The tcmd laboratory with the real TC-32 and E-TC; measComp 2a21850 installed in the lab tree as `measComp-2a21850`, EPICS Base 7.0.10 | Pass on both units: `Scale` and `Filter` without alarm before the first connection, during a loss of about 2 minutes and after it. The tcmd session names the records that show the loss: the temperatures, the cold-junction records, `PollSleepMS`, `PollTimeMS`, the device information records and `CNCT` of the asyn record. A probe here (2026-12-25, the test IOC built for row M9 from the branch `fix-poll-time-status`, whose driver equals f79795c, no device answering) read `T0Scale` and `T0Filter` without alarm and never processed before the first connection with `PINI=NO`, and INVALID with `PINI=YES` | Results reported by the tcmd session on 2026-12-25, written here |

##### Closure Evidence

- Closed on 2026-12-10: the owner merged commits ee5428e and bd6694c into `site` as a174f28, and the merged head 8963799 passes the cases of T6. Its real-unit check passed on ee5428e (T2) and, for the E-TC `UnitCalTable`, on bd6694c (T5); it is not run for the TC-32 bank records or for a unit that holds the field table, which the owner accepted on 2026-12-10. The reproduction is the fixture run of T1 above and the fix is passed by T3, T4 and T6. The real-unit baseline before any change is in the tcmd session's record: tcmd commit 435f380, its register row M4 results T1, T2, T5, T6 and T11, run with measComp f95e8a3 and ULDAQ 5bf26d9; they show the same state as T1 above on the TC-32 and the E-TC, and the E-TC `UnitCalTable` INVALID with the unit on. The `Bank0CalTable` of the TC-32 was not observed on a real unit; its state rests on the fixture.
- The first report of the symptom is from the real TC-32 and the real E-TC of 2026-12-07 (tcmd commits c4cbd19 and a136d25, section "IOC started before the unit, with and without the reconnect records" of `docs/tcmd_real_device_verification.md` of the tcmd repository).

##### GitHub Projection

Title: none
Labels: none
GitHub Milestone: none
Observed State: none
Observed Labels: none
Observed Milestone: none
Last Compared: never

#### M6 - First Value Of The Thermocouple Type And Open Detection At A Start Without An Autosave File

Origin: 84122eb / M6
Identity History: none
GitHub Issue: [#17](https://github.com/jeonghanlee/measComp/issues/17)
Status: Complete

##### Summary

At iocInit asyn device support reads the value of an output record from the driver (`initMbbo` of `devAsynInt32.c`, asyn 4.46.0) and, when the read succeeds, replaces the value the database gives the record. The driver constructor stored type J and open detection disabled for every channel, so with the unit on at the IOC start the records `TCType` and `OpenTCDetect` took J and disabled and wrote them to the unit, whatever the database gave; with the unit off the read failed and the records kept the database value. The tcmd session observed on 2026-12-07 that the first start on the real TC-32 changed a unit that held type K to type J, one channel at a time; the fixture shows the same on the TC32 with and without the reconnect records.

##### Scope

The driver holds no value for the thermocouple type and the open detection before the first write, so the start read fails and the records keep their database value; the analog input type write that selects a thermocouple sends the stored type and detection only when they are defined. `measCompTemperatureIn.template` gives `TCType` and `OpenTCDetect` the value 0 and an undefined state of 0 (type J, detection disabled), so a database that sets nothing has a defined value. `tests/README.md`, `docs/reconnection.md` and the user documentation describe the start value.

Out of scope: reading the type from the unit as the start value; a start with the unit off without the reconnect records, which the reconnect records of row M4 cover; the repeated writes (row M7); the autosave handling of the IOC.

##### Completion Criteria

- With no autosave file and a database that gives type K and detection enabled, the unit holds type K and detection enabled after an IOC start with the unit on (with and without the reconnect records) and with the unit off (with the reconnect records), and the cases with the unit on fail on the prior driver.
- With the shipped template the unit gets type J and detection disabled, and the records are defined without alarm.
- The existing fixture cases pass.
- The fix is merged into `site`.

##### Dependencies And Decisions

- Decision Date: 2026-12-08. The owner chose to register this observation as a backlog row with the priority undecided.
- Decision Date: 2026-12-10. The owner set the principle: the value the IOC gives is the value of the device, and autosave only carries values changed while the IOC ran; the fix must not depend on autosave. A driver default of type K was set aside because it fits only the units of one site. The owner directed the fix that leaves the two parameters undefined in the driver, the issue #17 and the start of the work, and the row moved to `## Milestone`.
- Decision Date: 2026-12-11. After the merge the owner closed the row as Complete without a real-unit check; a real-unit check of the fix is run when it is needed, as separate work.

##### Implementation Plan

Plan Status: draft
Plan Acceptance: none
Implementation Authorization: 2026-12-10, the owner directed the fix on a branch
Superseded Plan Artifacts: none

1. Leave the type and open detection undefined in the driver constructor, guard the two reads of the analog input type write, and give the two records a default in `measCompTemperatureIn.template`; done by commit a4c356b on the branch `fix-tc-type-default`.
2. Add the fixture cases `temperature-first-start-on`, `-on-reapply`, `-off-reapply` and `-default` to `tests/test_reconnect.pl` and describe the start value in `tests/README.md`, `docs/reconnection.md` and `docs/source/measCompMultiFunctionDoc.rst`; done by the same commit.
3. The owner decides when the branch is merged into `site`; done by merge commit c5f4c30 on 2026-12-11.

##### Test Plan

| Label | Layer | Method | Environment | Expected Result |
| --- | --- | --- | --- | --- |
| T1 | Integration | Run the four `temperature-first-start` cases on the fix and on the prior driver: the TC32 fixture holds type T and detection disabled, the IOC starts without an autosave file, and the database gives type K and Enable, or the shipped template for `-default`. | Common integration environment with the TC32 fixture | On the fix every case passes; on the prior driver `-on` and `-on-reapply` fail at the type check. |
| T2 | Regression | Run the 18 existing cases of `tests/test_reconnect.pl` on the fix. | Common integration environment with the TC32 and E-TC fixtures | Every case passes. |
| T3 | Real unit | The tcmd session starts its IOC without an autosave file, with the unit on and with type K in its site database, and reads the type of the unit. | The tcmd laboratory with the real TC-32 and E-TC, measComp 2a21850 | The unit holds type K. |

##### Verification Results

| Label | Observed At | Environment | Result | Evidence |
| --- | --- | --- | --- | --- |
| T1 | 2026-12-11T01:45Z-01:52Z | Commit a4c356b of the branch `fix-tc-type-default`; prior driver 5959b73; EPICS Base 7.0.10, asyn 4.46.0, ULDAQ 5bf26d9 | Pass: on a4c356b the four cases pass, 17 checks; on the prior driver `-on` and `-on-reapply` fail at the type check (type J on the channels with records, detection disabled), and `-off-reapply` and `-default` pass | Runner output of each case |
| T2 | 2026-12-11T01:45Z-01:52Z | Commit a4c356b, same environment | Pass: 18 cases, 172 checks, 0 failed | Runner output of each case |
| T3 | 2026-12-25 | The tcmd laboratory with the real TC-32 and E-TC; measComp 2a21850 installed in the lab tree, EPICS Base 7.0.10; tcmd site database with `PINI=NO` on the four setting records | Pass: a first start without an autosave file wrote type K on both units | Results reported by the tcmd session on 2026-12-25, written here |

##### Closure Evidence

- The fix is commit a4c356b, merged into `site` as c5f4c30 on 2026-12-11; the fixture cases pass on a4c356b and the cases with the unit on fail on the prior driver 5959b73 (T1, T2). Issue #17 closed on 2026-12-11 by the `Closes #17` footer of a4c356b. No real-unit check was run before the close, decided 2026-12-11; a later real-unit run on 2a21850 is T3.

##### GitHub Projection

Title: Write the database thermocouple settings at an IOC start, not the driver defaults
Labels: bug
GitHub Milestone: none
Observed State: CLOSED
Observed Labels: bug
Observed Milestone: none
Last Compared: 2026-12-11T02:29:31Z

#### M7 - Repeated Writes Of The Type And Open Detection At A Start And At A Recovery

Origin: 84122eb / M7
Identity History: none
GitHub Issue: [#18](https://github.com/jeonghanlee/measComp/issues/18)
Status: Complete

##### Summary

Three writers sent the thermocouple type and open detection of the same records: the `PINI` of `TCType` and `OpenTCDetect`, the records of `measCompTemperatureInReconnect.template`, which run once at iocInit when the port is connected and again at every connection, and the driver restore `restoreTemperatureConfig()`, which wrote the last successful type of each channel and the open detection of each bank at every connection. On the TC32 fixture with the reconnect records for 32 channels (measComp a4c356b, 2026-12-11) a start with the unit on gave 64 type and 64 open detection writes (PINI 32/32, reconnect records 32/32), a start with the unit off 32/32 (reconnect records only), and a recovery 64/33 (restore 32/1, reconnect records 32/32); the tcmd session counted the same on the real TC-32 on 2026-12-07. At a start with the unit on, the reconnect records find `TCType` and `OpenTCDetect` busy with the `PINI` write, Base sets `RPRO`, and the records are written again when the `PINI` write completes (record processing trace). The restore also kept its own copy of the values, which after a put while the port was disconnected would write the old value before the reconnect records write the new one.

##### Scope

The record value is the only source of the type and open detection. With `measCompTemperatureInReconnect.template` loaded, its records are the only writer of `TCType`, `OpenTCDetect`, `Scale` and `Filter` at every connection, the first one included: the `PINI` of the four records in `measCompTemperatureIn.template` becomes the macro `$(PINI=YES)`, set to `NO` for every channel that loads the reconnect template. The driver restore no longer writes the type and the open detection; it still writes the rejection frequency and the calibration table. The driver still sends the saved type of a channel again when the channel is set back to a thermocouple input. Every put reaches the unit; nothing compares values.

Out of scope: a per-bank open detection record (each channel record still writes the bank setting, 32 writes per connection on a TC32); the site template copies of the tcmd repository; the installation into the lab EPICS tree.

##### Completion Criteria

- With the reconnect records and `PINI=NO`, a start with the unit on, a start with the unit off and a recovery in which the unit lost its configuration each send one type write and one open detection write per record, and leave the unit at the record values; a put of the value a record holds reaches the unit once.
- Without the reconnect records the driver writes neither the type nor the open detection at a connection.
- The existing fixture cases pass, with `tc_write_failures` and the default case changed to the new rule.
- The fix is merged into `site`.

##### Dependencies And Decisions

- Decision Date: 2026-12-08. The owner chose to register this observation as a backlog row with the priority undecided.
- Decision Date: 2026-12-11. The owner set the principles: the database sets the device and the record value is the only source; a value a user puts must reach the device, so no comparison in the driver; the device can lose the values, so they are sent at every connection; no dependence on autosave. A prototype that skipped a write of the value the device already held was set aside under the second principle.
- 2026-12-11: a meeting of this session with the tcmd and EPICS-env sessions settled the design. A driver that keeps values put while disconnected is not possible, because asynManager `queueRequest` rejects a request on a disconnected port before it reaches `writeInt32` (asyn R4-46 and the local asyn source). The tcmd session observed that the TC-32 and the E-TC keep the type and open detection through power loss, and that the only observed loss is a software re-enable of `TEMPERATURE_SENSOR`, which the driver covers. The EPICS-env session found that the reconnect records match the common practice of other control systems (one owner of the values, sent at every connection, no second copy).
- Decision Date: 2026-12-11. The owner directed the implementation of the meeting result: the reconnect records are the single writer, `$(PINI=YES)` on the four records, the type and open detection part of the driver restore removed, the `TEMPERATURE_SENSOR` re-send kept, and the per-channel open detection records unchanged.

##### Implementation Plan

Plan Status: draft
Plan Acceptance: none
Implementation Authorization: 2026-12-11, the owner directed the implementation on a branch
Superseded Plan Artifacts: none

1. Change the template, the reconnect template header, the driver restore and the test IOC (`PINI=NO` with `RECONNECT_REAPPLY`); done in commit f5a90aa on the branch `fix-reconnect-single-writer`.
2. Add the cases `temperature-write-count-on` and `temperature-write-count-off`, change `tc_write_failures` and the default case, and update `tests/README.md`, `docs/reconnection.md` and the user documentation; done in the same commit.
3. The owner decides when the branch is merged into `site`; done by merge commit 017ec97 on 2026-12-17. The EPICS-env session then installs the resulting commit into the lab tree after its owner authorizes it.

##### Test Plan

| Label | Layer | Method | Environment | Expected Result |
| --- | --- | --- | --- | --- |
| T1 | Integration | Count the type and open detection writes on the TC32 fixture with the reconnect records for 32 channels, at a start with the unit on and off and at a recovery that lost the configuration, before and after the change. | Common integration environment with the TC32 fixture | Before: 64/64, 32/32 and 64/33. After: 32/32 at each, and a put of the held value reaches the unit once. |
| T2 | Regression | Run the existing fixture cases, the default case included, on the change. | Common integration environment with the TC32 and E-TC fixtures | Every case passes. |
| T3 | Control | Build a copy without the call of `restoreTemperatureConfig()`, and run the changed default case and the write-count cases on the driver before the change. | Common integration environment | The named checks of the negative controls `no-restore` and `type-restore` in `tests/README.md` fail. |
| T4 | Real unit | The tcmd session counts the setting writes per connection with `PINI=NO` on the four setting records, `OpenTCDetect` VAL 1 and no init record in its site database: an IOC start with the unit off, the recovery from a loss of about 2 minutes and a first start without an autosave file. | The tcmd laboratory with the real TC-32 and E-TC, measComp 2a21850 | One write of each setting per channel per connection. |

##### Verification Results

| Label | Observed At | Environment | Result | Evidence |
| --- | --- | --- | --- | --- |
| T1 | 2026-12-16T04:48Z-05:10Z | Commit f5a90aa exported and built in a scratch directory; driver before the change: the build of a4c356b (the driver code of 05a8ef8) run with the test script and template of the commit; EPICS Base 7.0.10, asyn 4.46.0, ULDAQ 5bf26d9 | Pass: on the commit both write-count cases pass, 9 checks, 32/32 at each start and recovery and 1/1 for the held-value put; on the driver before the change `-on` fails at the start (64/64) and `-off` at the recovery (64/33) | Runner output of each case |
| T2 | 2026-12-16T04:48Z-05:10Z | Same build of the commit | Pass: 49 cases, 1235 checks, 0 failed: every case of `tests/test_reconnect.pl`, the default case and the two write-count cases included, the enum and bounds cases run with `measCompAnalogIn.template` | Runner output of each case |
| T3 | 2026-12-16T04:48Z-05:10Z | Two scratch copies of the commit built separately: one without the call of `restoreTemperatureConfig()` and one with the type write added back to it; the build of a4c356b | Pass: without the restore call `temperature-diagnostics` fails at `temperature diagnostics settings are written again after a reconnect that lost them` and `etc-calibration-cycle` at `E-TC calibration table is written back after the reconnection`, and the default case and both write-count cases pass; with the type write added back the default case fails at `eof leaves the type and open detection to the records` and both write-count cases at `write count recovery writes each type and open detection record once`; the driver before the change fails `write count start writes each type and open detection record once` in `-on`, the recovery check in `-off` and the `eof` check in the default case | Runner output of each case |
| T4 | 2026-12-25 | The tcmd laboratory with the real TC-32 and E-TC; measComp 2a21850 installed in the lab tree as `measComp-2a21850`, EPICS Base 7.0.10; tcmd site database with `PINI=NO` on `TCType`, `OpenTCDetect`, `Scale` and `Filter`, `OpenTCDetect` VAL 1 and no init record | Pass on both units: at an IOC start with the unit off, at the recovery from a loss of about 2 minutes and at a first start without an autosave file, the TC-32 packet capture shows 32 type writes and 32 open detection writes per connection, and the E-TC 8 frames each of the commands 0x13 and 0x17 and one 0x19 per connection; the device trace shows 32 (TC-32) and 8 (E-TC) writes of each of the four records per connection; both units hold type K and open detection enabled afterwards | Results reported by the tcmd session on 2026-12-25, written here |

##### Closure Evidence

- The fix is commit f5a90aa, merged into `site` as 017ec97 on 2026-12-17; the write-count cases pass on f5a90aa and fail on the prior driver, the full fixture run and the two negative controls pass and fail as planned (T1 to T3). Issue #18 closed on 2026-12-17 by the owner's issue delegation, with a comment that names 017ec97. The real units were not recorded at the close; a later real-unit run on 2a21850 is T4.

##### GitHub Projection

Title: Write each thermocouple setting once per connection
Labels: enhancement
GitHub Milestone: none
Observed State: CLOSED
Observed Labels: enhancement
Observed Milestone: none
Last Compared: 2026-12-17T19:06:50Z

#### M9 - Poll Time Record Valid While The Unit Is Disconnected

Origin: 84122eb / M9
Identity History: none
GitHub Issue: [#19](https://github.com/jeonghanlee/measComp/issues/19)
Status: Complete

##### Summary

While a network unit is disconnected, the record `$(P)PollTimeMS` of `measCompApp/Db/measCompDevice.template` keeps the last poll duration measured before the loss, with no alarm and the time stamp of the loss. The tcmd session observed this on the real TC-32 on 2026-12-24 with measComp 1f3d7ad and EPICS Base 7.0.10, through an outage of 3 hours. `MultiFunction::setInputStatus()` in `measCompApp/src/drvMultiFunction.cpp` sets the status of `temperatureInValue_`, `voltageInValue_`, `analogInValue_`, `digitalInput_`, `counterCounts_` and `coldJunctionValue_`, to disconnected at a failed `connect()` and in `disconnect()` and to error at a read error while the unit stays connected, but not of `pollTimeMS_`; the poll loop sets `pollTimeMS_` only while the unit is connected, and the record has `SCAN` set to `I/O Intr`. `setDoubleParam()` does not change the status of a parameter (`paramVal::setDouble()` in asyn), so the status must also be set back to success when the poll loop writes a new duration.

##### Scope

`pollTimeMS_` carries the disconnected status while the unit is disconnected and the success status after the first poll of a connection, so `PollTimeMS` shows the same alarm as the measured value records while the unit is off and no alarm after the reconnection.

Out of scope: the status of the other device information parameters.

##### Completion Criteria

- While the unit is disconnected, `PollTimeMS` has the severity `INVALID`, as the temperature records do; after the reconnection it has a new value with the severity `NO_ALARM`.
- A fixture case checks both and fails on the driver before the change.
- The existing fixture cases pass.
- The same behavior is observed on the real TC-32 by the tcmd session.
- The fix is merged into `site`.

##### Dependencies And Decisions

- Decision Date: 2026-12-24. The owner chose to fix the observation, filed as issue #19, to verify it on the real TC-32 with the tcmd session, and to tell the EPICS-env and tcmd sessions of the plan.
- Decision Date: 2026-12-25. The owner accepted the test size: the four checks of the new case, three mutations for the checks that pass on the driver before the change, and one run of every case for T3.
- Decision Date: 2026-12-25. The owner directed that the description of `$(P)PollTimeMS` in `docs/source/measCompMultiFunctionDoc.rst` and the case list of `--case` in the help text of `tests/test_reconnect.pl` match the code (item 3).
- Decision Date: 2026-12-25. The owner chose to run T4 before the merge: the tcmd session runs only a measComp installed in the lab tree, so the lab EPICS-env session installs the pushed branch commit as its own `measComp-<hash>` directory, which its owner agreed to on 2026-12-25.
- Decision Date: 2026-12-26. The owner chose to merge the branch into `site` on the results of T1 to T4 and of the real-unit re-run that the tcmd session made on 2a21850 on 2026-12-25, and to run the 24-hour test of the tcmd session after the merge, on the merged build installed in the lab tree.

##### Implementation Plan

Plan Status: accepted
Plan Acceptance: 2026-12-24; accepted by the owner after two second-person review passes on the working tree, with items 1 to 4 as written (now 1, 2, 4 and 5); item 3 added on 2026-12-25 by the owner's direction
Implementation Authorization: 2026-12-24; the owner authorized the implementation of those items on a branch; 2026-12-25 for item 3
Superseded Plan Artifacts: none

1. In `measCompApp/src/drvMultiFunction.cpp`, set the status of `pollTimeMS_` to disconnected at a failed `connect()` and in `disconnect()`, not in `setInputStatus()`, which also runs at a read error while the unit stays connected, and set it to success where the poll loop sets the new duration; on the branch `fix-poll-time-status`.
2. Add a fixture case to `tests/test_reconnect.pl` that loads `measCompDevice.template` through the environment variable `RECONNECT_DEVICE` of `tests/reconnect_ioc.cpp`, takes the unit offline and back, and reads the value, severity and time stamp of `PollTimeMS` in both states with the `RECORD` command of the test IOC; describe it in `tests/README.md`.
3. State in the description of `$(P)PollTimeMS` in `docs/source/measCompMultiFunctionDoc.rst` that the record is INVALID while the device is disconnected and that a read error without a disconnection does not change its alarm, and list every case of the script in the `--case` help text of `tests/test_reconnect.pl`.
4. Run T1 to T3, push the commit, send its full hash to the lab EPICS-env session, which installs it in the lab tree as its own `measComp-<hash>` directory before the merge, then ask the tcmd session to run T4 on the real TC-32 with that directory.
5. The owner decides when the branch is merged into `site`.

##### Test Plan

| Label | Layer | Method | Environment | Expected Result |
| --- | --- | --- | --- | --- |
| T1 | Integration | Run the new case on the change: start with the unit on, take it offline, then bring it back, and read the severity and value of `PollTimeMS` in each state. | Common integration environment with the TC32 fixture | `INVALID` while offline; `NO_ALARM` and a new value after the reconnection. |
| T2 | Control | Run the new case on the driver before the change (1f3d7ad). | Common integration environment | The offline check fails: `PollTimeMS` stays at `NO_ALARM`. |
| T3 | Regression | Run every existing fixture case on the change. | Common integration environment with the TC32 and E-TC fixtures | Every case passes. |
| T4 | System | With the IOC running, power the unit off for longer than one reconnect attempt and back on, and read the severity, value and time stamp of `PollTimeMS` in each state. | Real TC-32 with the tcmd session, the commit of the change installed in the lab tree as its own `measComp-<hash>` directory | `INVALID` while the unit is off; `NO_ALARM` and a new value with a new time stamp after the recovery. |

##### Verification Results

| Label | Observed At | Environment | Result | Evidence |
| --- | --- | --- | --- | --- |
| T1 | 2026-12-25T09:47Z, 10:01Z in T3, 10:01Z with the final test script | Working tree of the branch `fix-poll-time-status` (driver change of item 1) exported and built in a scratch directory; EPICS Base 7.0.10, asyn 4.46.0, ULDAQ of the lab tree; the last run with the final test script, whose code part equals that of the first two | Pass: the four checks of `poll-time-status` pass in the three runs (the output of the first was replaced by the run in T3); `PollTimeMS` INVALID while disconnected, valid with a time 2.02 s and 1.92 s after the moment the unit was switched back on, and valid during the armed bad-size fault on the digital input command, with the port connected and the digital input and temperature records INVALID | Runner output of each run |
| T2 | 2026-12-25T09:46Z | The same tree with the driver of 1f3d7ad, built separately, with the test script of the change | Pass: the case fails at `poll time invalid while disconnected`, `PollTimeMS` at severity 0 with the port disconnected; `poll time valid while connected` passes. The mutations `no-poll-time`, `poll-time-stays-invalid` and `poll-time-read-error` of `tests/README.md`, each built from a copy of the change whose built source hash matches the mutated file, fail at `poll time valid while connected`, `poll time valid with a time after the recovery` and `poll time valid during a read error without a disconnection` (09:48Z) | Runner output of each run |
| T3 | 2026-12-25T09:49Z-10:01Z | Same build as T1 | Pass: 50 cases, 1239 checks, 0 failed: every case of `tests/test_reconnect.pl`, the new case included, the enum and bounds cases run with `measCompAnalogIn.template` | Runner output of each case |
| T4 | 2026-12-25T11:00Z-11:07Z and 20:08Z-20:11Z | Real TC-32 and real E-TC with the tcmd session, IOC running, measComp 2a21850 (code of f79795c) installed in the lab tree as `measComp-2a21850`, EPICS Base 7.0.10; a power-off of about 2 minutes per unit | Pass on both units: TC-32 `PollTimeMS` 53.95 `NO_ALARM` before; 54.69 `INVALID` (`COMM`) with `CNCT` 0, read 7 s after the power-off, its time stamp 5 s after the power-off, and the same after the failed reconnections with all 32 channels `INVALID`; 54.24 `NO_ALARM` with a new time stamp, read 30 s after `CNCT` returned to 1. E-TC 52.79 `NO_ALARM` before; 53.01 `INVALID` (`COMM`) with `CNCT` 0, read 10 s after the power-off, its time stamp 6 s after the power-off, and the same at the end of the outage; 52.76 `NO_ALARM` with a new time stamp, read 30 s after `CNCT` returned to 1; this run read 7 of the 8 E-TC channels (Ti1 to Ti7, not Ti8), all 7 `INVALID` at the end of the outage and `NO_ALARM` 31 s after `CNCT` returned to 1. A second E-TC run on the same build at 20:08Z-20:11Z read all 8 channels: 8 of 8 `INVALID` and `PollTimeMS` `INVALID` 27 s after the power-off, 8 of 8 `NO_ALARM` at the return of `CNCT` to 1, and `PollTimeMS` `NO_ALARM` again after it | Readings reported by the tcmd session on 2026-12-25, written here |

##### Closure Evidence

- The fix is commit f79795c, merged into `site` as 2a4d74f by the owner on 2026-12-26; `origin/site` held 2a4d74f when fetched on 2026-12-28T09:48Z. The fixture case passes on the change and fails on 1f3d7ad, the mutations and the full run pass (T1 to T3), and the real TC-32 and E-TC showed the behavior on 2a21850, which has the same driver code (T4). Issue #19 was closed on 2026-12-26T10:08:58Z (completed) by the owner's issue delegation, with its body brought to the shipped change and a comment that names f79795c and 2a4d74f; observed CLOSED on 2026-12-28T09:48Z. The 24-hour run of the tcmd session on the merged build, started 2026-12-28T05:44Z, is a separate observation and not a condition of this row.
- The 24-hour run ended without a fault (reported by the tcmd session on 2026-12-28; tcmd a658998 on measComp-2a4d74f, real TC-32, no power-off, 2026-12-28T05:44Z to 2026-12-29T05:48Z): `CNCT` connected and 32 channels without alarm in 1441 of 1441 minute checks, no driver or asyn log line. `PollTimeMS` over 1,610,860 updates: mean 54.0 ms, with 7 single samples of 258.6 to 265.3 ms without an alarm; their cause is not known, and no test series of this repository ran at those times. Resident memory grew from 26064 to 26224 kB in the first 2 hours, by 4 kB once at 15.8 hours, and was 26228 kB for the last 8.2 hours.

##### GitHub Projection

Title: Mark the poll time record invalid while the unit is disconnected
Labels: bug
GitHub Milestone: none
Observed State: CLOSED
Observed Labels: bug
Observed Milestone: none
Last Compared: 2026-12-28T09:48Z

#### M10 - Intermittent Failures Of The E-1608 Bounds Cases

Origin: 84122eb / M10
Identity History: none
GitHub Issue: none
Status: Complete

##### Summary

The office EPICS-env session reported on 2026-12-26 that `bounds-e1608-online` and `bounds-e1608-offline` of `tests/test_reconnect.pl` sometimes fail at their first attempt, with one of two messages: `polling stopped before no-sample check` or `startup A0 raw 32768 reached device path`. Its control ran both cases 15 times each on each of two machines with the driver of 1f3d7ad and of 2a4d74f in turn: 7 failures in 60 runs on 1f3d7ad and 10 in 60 on 2a4d74f, with the same two messages, so the driver change of row M9 is not the cause. Two causes were read from the test and are shown by T1, T4 and T5. `verify_raw_values()` checks the raw value 32768 first, which is also the default answer of `tests/E1608.pm`, so a sample from a request sent before the check started can satisfy `wait_analog()` while no request after the start exists yet. `exercise_bounds()` records the request count right after `ENABLE 0` and compares it 0.25 s later, while the poll in progress when the port is disabled can still send requests; before the change the default `reconnect` case waited until the count stopped changing before it measured.

##### Scope

Make the two E-1608 bounds cases judge only the behavior they name, without depending on when a poll in progress ends or on the default answer of the fixture. The driver is not changed.

The answer of the test IOC to a port disable changes for every case that disables a port, and the default `reconnect` case loses its wait for a quiet request count; no other check of another case changes.

##### Completion Criteria

- The failure rate of the two cases is measured on the test before the change, and the cause of each failure is shown from its evidence (the times and the order of its requests).
- After the change, both cases pass N runs each, with N chosen from the measured rate p so that (1 - p)^N is below 0.01.
- The changed checks still fail on the faults they name: a fixture that ignores the raw value it is given, and a driver that polls with the port disabled.
- Every case of `tests/test_reconnect.pl` passes.
- The change is committed on `site`.

##### Dependencies And Decisions

- Decision Date: 2026-12-26. The owner chose to fix the reported failures.
- Decision Date: 2026-12-26. The owner accepted the test contract: one build of the test IOC of `site` 2a4d74f and one of a driver that polls with the port disabled; 60 baseline runs (30 of each case), one trial being one run of a case, with p the failed runs over 60 and the threshold 0.01; N proposed after the baseline and accepted before the runs of T2; four mutation runs (two mutations, each case once); one run of every case. Reruns allowed: an Incomplete run caused by the environment, once and alone; a mutation run again after a corrected prediction; a run again after the test bytes change. Runs are sequential, one at a time, for the baseline and for T2.
- Decision Date: 2026-12-26. After the first baseline, whose one failure carried no time of the `ENABLE 0` command, the owner chose to add that time and the requests around it to the evidence of `polling stopped before no-sample check` and to run the baseline again. After the second baseline the owner accepted N = 274 (137 runs of each case) and chose to run T2 interleaved with 274 runs of the test before the change, which keeps the two under the same load and gives the polling failure further chances to show its cause; with the four runs of T4, one run of every case (T3), and one run of the original-behavior control of `tests/README.md` for the offline E-1608 case, whose expected failure moves to the first raw response. The owner also chose to make the change on `site` without a branch, because it changes only test files.
- Decision Date: 2026-12-27. The interleaved series showed no polling failure, so its cause was still not shown. The owner chose to find it and to remove it at its source instead of waiting for a quiet request count: the test IOC answers a disable after the poll in progress has finished. The owner accepted the contract of that change: three builds (the change, the change without the wait, the change with a driver that polls with the port disabled); a fixture copy that sends each analog input answer 30 ms late without blocking, with the disable command sent 40 ms later than in the shipped test so that it meets a poll in progress, 10 runs with the wait and 10 without, alternating, stopped after four runs when the wait side shows no request between the command and its answer; three runs of the driver mutation (both bounds cases and the default case) and two of the fixture mutation; T2 again with N = 274; one run of every case.
- Decision Date: 2026-12-27. The original-behavior control of the offline E-1608 case, run once on the changed test with the template copy that uses `asynInt32Average`, reached the first raw response and failed at `startup raw 0 A0 conversion coefficients` (slope 1), while `startup A0 raw 0 engineering value` passed because the value at count 0 equals the offset; the owner chose to make the sentence of `tests/README.md` name that assertion.
- Decision Date: 2026-12-27. The owner did not accept the cause of the polling failure as an inference and asked for numerical evidence; the owner accepted the shift series (T5: 11 steps of 40 runs) and, on its result, accepted the cause: the disable command meets a poll in progress.

##### Implementation Plan

Plan Status: accepted
Plan Acceptance: 2026-12-26; accepted by the owner with the test contract above
Implementation Authorization: 2026-12-26; the owner authorized items 1 to 3 on a branch, and on the same day on `site` with the commit after T2 to T4 pass
Superseded Plan Artifacts: none

1. Measure the failure rate on the test of `site` 2a4d74f and show the cause of each failure from its evidence (T1).
2. In `tests/test_reconnect.pl`, start `verify_raw_values()` with a raw value other than the default answer of the fixture, or require a request sent after the start; in `tests/reconnect_ioc.cpp`, answer a port disable only after a read through the driver interface, which waits for the driver mutex that the poller holds for a whole poll, and remove the wait for a quiet request count from the default case, which the answer makes unnecessary; describe the change in `tests/README.md`. On `site`, committed after T2 to T4 pass.
3. Propose N to the owner, run T2, the two mutations (T4) and T3; run the shift series (T5); the change is committed on `site` after the review.

##### Test Plan

| Label | Layer | Method | Environment | Expected Result |
| --- | --- | --- | --- | --- |
| T1 | Integration | Run `bounds-e1608-online` and `bounds-e1608-offline` repeatedly on the test before the change and count the failures of each message. | Common integration environment with the E-1608 fixture | A failure rate for each message, with the run count, recorded before the change. |
| T2 | Integration | Run both cases on the change the number of times chosen from T1. | Common integration environment with the E-1608 fixture | No failure. |
| T3 | Regression | Run every case of `tests/test_reconnect.pl` on the change. | Common integration environment with the TC32, E-1608 and E-TC fixtures | Every case passes. |
| T4 | Control | Run each case once on the change with a fixture that answers its default raw value whatever it is given, and once with a driver that polls with the port disabled (`ignore-enable` of `tests/README.md`), which also runs the default case; run `bounds-e1608-online` 10 times with and 10 times without the wait of the test IOC, with a late fixture answer and a later disable command that meets a poll in progress. | Common integration environment with the E-1608 fixture | The first stops at the deadline of `wait_analog()` for the raw value 0, before any check of that value; the second fails at `polling stopped before no-sample check` and, in the default case, at `disabled port stops polling`; without the wait every run fails at `polling stopped before no-sample check`, and with it every run passes with a request between the command and its answer. |
| T5 | Integration | On the test IOC without the wait and the final test script, send the disable command 0 to 50 ms later in steps of 5 ms, 40 runs of `bounds-e1608-online` at each step, the steps in order within each round, with no fixture delay; predict the failure rate of each step beforehand from the retained command times, and classify every run from the times of its evidence. | Common integration environment with the E-1608 fixture | Failures only where the command is sent during a poll; no poll starts after a command. |
| T6 | Integration | The office EPICS-env session runs its control again: both cases 15 times on each of two machines, the test files and test IOC of 2a4d74f and of cc07591 in turn, then every case and its exit loop on cc07591. | Two test machines of the office EPICS-env session, EPICS Base 7.0.11, Debian 13 and Rocky Linux 8.10 | Failures at 2a4d74f, none at cc07591; every case passes. |

##### Verification Results

| Label | Observed At | Environment | Result | Evidence |
| --- | --- | --- | --- | --- |
| T1 | 2026-12-26T18:14Z-18:23Z, 18:31Z-18:40Z and 18:46Z-20:08Z | Test IOC and test files of `site` 2a4d74f, the second and third series with the times of the disable command added to the evidence; EPICS Base 7.0.10, asyn 4.46.0, ULDAQ of the lab tree, one run at a time | Rate: 1 failure in 60 runs in each of the first two series (p = 1/60, one trial being one run of a case): `polling stopped before no-sample check` once in `bounds-e1608-online`, `startup A0 raw 32768 reached device path` once in `bounds-e1608-offline`. In the third series, 274 runs interleaved with T2 of the first remedy, 6 failures, all the raw 32768 message in the offline case. Cause of the raw 32768 failures, the same in all 7: no analog input request of channel 0 was answered after the check began, the five requests of the run all answered 32768, and the record held a sample newer than the start, so an answer sent before the check satisfied it. Cause of the polling failure: not shown by the one failed run, which carries no command time; in 327 retained runs the disable command was sent 20 to 32 ms after the last request of a poll of 53 ms period and answered about 21 ms later, so it is processed while the poller sleeps with about 10 ms to spare, and a later command meets the next poll; T4 reproduces that state and T5 shows it for 46 failures | Runner output and evidence file of each run |
| T2 | 2026-12-28T00:40Z-01:21Z | Test files and test IOC of the change (raw order 0, 65535, 32768; disable answered after the poll in progress); EPICS Base 7.0.10, asyn 4.46.0, ULDAQ of the lab tree, one run at a time | Pass: 274 runs, 137 of each case, no failure; (1 - 1/60)^274 is below 0.01. An earlier form of the change, with a wait for a quiet request count in the test script, also passed 274 runs (2026-12-26T18:46Z-20:08Z) and was replaced | Runner output of each run |
| T3 | 2026-12-28T01:21Z-01:34Z | Same build and files as T2 | Pass: 50 cases, 1239 checks, 0 failed | Runner output of each case |
| T4 | 2026-12-28T00:34Z-00:40Z | Builds of the change, of the change without the wait in the test IOC, and of the change with the driver mutation `ignore-enable`, each built source matching its mutated file; for the first two a fixture copy that answers command 0x10 30 ms late and a test copy that sends the disable 40 ms later | Pass. Without the wait: 10 of 10 runs of `bounds-e1608-online` fail at `polling stopped before no-sample check`, the answer 20 ms after the command and two 0x10 requests after it. With the wait: 10 of 10 pass, two requests processed between the command and its answer, none after, the answer 101 to 104 ms after the command. `ignore-enable`: both bounds cases fail at `polling stopped before no-sample check` and the default case at `disabled port stops polling`. Fixture that always answers 32768: both bounds cases stop at the deadline of `wait_analog()` for raw 0. The one polling failure of T1 carries no command time; T5 gives the cause for the check | Runner output and evidence file of each run |
| T5 | 2026-12-28T02:00Z-02:48Z | Test IOC of the change without the wait, the final test script with the shift read from the environment, no fixture delay; EPICS Base 7.0.10, asyn 4.46.0, ULDAQ of the lab tree, one run at a time | Pass: 440 runs. Failures: 6 of 40 at 0 ms, 40 of 40 at 30 ms, none at 5 to 25 and 35 to 50 ms, all at `polling stopped before no-sample check`. In all 46 failures the command was sent 0.0 to 0.4 ms after the first request of a poll, and the 2 to 4 requests that followed it were the rest of that poll; in all 394 passes it was sent at least 4.9 ms after the first request of a poll that lasts 2.1 ms, and no request followed it. No run shows a poll that starts after the command (0 of 440). The prediction made before the series was 0 at every step but 30 ms and about 54 percent there (90 of 167 retained runs): the 6 failures at 0 ms, in which the command left one poll period later than usual, and the 100 percent at 30 ms were not predicted. The final test script without the wait fails 6 of 40 at 0 ms, and with the wait the same case passed 137 of 137 in T2 | Runner output and evidence file of each run |
| T6 | 2026-12-28T07:19Z-07:45Z | Two test machines of the office EPICS-env session with simulated units; EPICS Base 7.0.11, asyn 4.46.0, ULDAQ with the carried timeout patch; Debian 13 and Rocky Linux 8.10; each version with its own test files and test IOC | Pass: at 2a4d74f 14 failures in 60 runs (Debian 13: online 4, offline 5; Rocky Linux 8.10: online 2, offline 3), `polling stopped before no-sample check` 10 times and `startup A0 raw 32768 reached device path` 4 times; at cc07591 0 failures in 60 runs. On cc07591 both machines passed 50 of 50 cases at the first attempt and the exit loop 150 of 150 | Results reported by the office EPICS-env session on 2026-12-28, written here |

##### Closure Evidence

- The change is commit cc07591 on `site`, pushed on 2026-12-28; `origin/site` held it when fetched on 2026-12-28T09:48Z. Both causes are shown (T1, T4, T5), the changed test passed the run count chosen from the measured rate and every case (T2, T3), the changed checks still fail on the faults they name (T4), and the environment that reported the failures confirmed the fix on EPICS Base 7.0.11 (T6). The row has no issue.

#### M11 - Type Writes Dropped By The TC-32 Without An Error

Origin: 84122eb / M11
Identity History: none
GitHub Issue: none
Status: Complete

##### Summary

The tcmd session wrote thermocouple type J to the 32 channels of the real TC-32 on 2026-12-26 with a plain ULDAQ client, one `ulAISetConfig()` per channel sent back-to-back, and no call returned an error; a read-back with `ulAIGetConfig(AI_CFG_CHAN_TC_TYPE)` 2 s and 27 s later found 18 channels at J and 14 still at K (channels 4, 5, 7, 8, 11, 12, 14, 15, 19, 20, 24, 25, 27 and 28). A second write on a new connection with 0.2 s between channels set all 32; that write differed in both spacing and pass. T1 separated the two: the spacing decides. The driver path spaces its type writes by about 21 ms: in a packet capture of the tcmd session of 2026-12-25 (measComp 2a21850, three connections) the 32 requests of command 0x15 of a connection span 0.66 to 0.69 s, with gaps of 20.3 to 25.5 ms, each answered in 5.3 to 6.1 ms and each preceded by a read of the whole type table (command 0x14); every 0x15 carries the whole table. `AiETc32::setCfg_ChanTcType()` of ULDAQ reads the table, changes one channel and writes the table back, so a read that returns the table before the unit has applied the previous write would put the old type back. T2 showed that this reading is wrong: no read was stale, and the unit refused the dropped writes, answering `CMD_TIN_CONFIG_W` with frame status 3 in about 1 ms. ULDAQ returned no error because that write passes no status pointer, and `NetDaqDevice::receiveFrame()` copies the frame status only through such a pointer and otherwise only logs it. The uldaq-env session confirmed this in the source on 2026-12-27, for the pinned ULDAQ 1.2.2 with and without the carried patch, and found that no caller of the plain `queryCmd()` of the network devices passes a status pointer, so the frame status of every command of the TC-32, E-TC, E-1608 and E-DIO24 is ignored, and that the same type write is also sent by `setCfg_ChanType()` and by `enableAllChannels()`, which runs at a connection. ULDAQ does not define status 3; a third-party driver (wjasper/Linux_Drivers, `Ethernet/c/mccEthernet.h`) names it busy, and its TC-32 source says the unit stores the type table in EEPROM. In the same session two IOC runs with measComp 2a21850, a start with the unit off and a sensor write, left K on all 32 channels. The records of `measCompTemperatureInReconnect.template` send the 32 types at every connection, one write per record, and a dropped write would leave the unit at a type other than the record with no alarm.

##### Scope

Find whether the drop depends on the spacing of the writes, on the pass of a connection, or on both, and whether the driver path at a connection is exposed; then decide the remedy.

Out of scope: the open detection, which is one setting per bank and whose per-channel item cannot be read on the real TC-32; the E-TC.

##### Completion Criteria

- The cause is known from the real TC-32 runs of T1 and T2.
- The owner decides the remedy, or records that none is needed, with a dated decision; a driver remedy is verified by reading the 32 types back from the unit after a connection.

##### Dependencies And Decisions

- Decision Date: 2026-12-26. The owner chose to investigate the observation and asked the tcmd session to run T1 at once. The row waits for the real-unit run (G1); resume as Not started.
- Decision Date: 2026-12-26. After the result of T1 and the spacing read from the capture, the owner chose to confirm the read-modify-write reading by one captured run (T2) before the remedy is decided, and noted that a remedy in ULDAQ, carried as a patch of the uldaq-env repository, would cover every client of the library and not only the driver. G1 is complete with the report of T1, and the row is Not started again.
- Decision Date: 2026-12-27. After T2 the owner started the uldaq-env session, and this session asked it for a carried patch that reports a refused configuration write as an error. That session agreed with the finding; the scope of the patch and the error code a caller will see wait for the owner's decision there, and this session builds nothing on the patch before its commit is reported. What the driver does on a refusal (a retry, an alarm) is not decided.
- Decision Date: 2026-12-27. The uldaq-env session reported its owner's choices, tracked in jeonghanlee/uldaq-env#7 and not landed: the patch covers the TC-32 type write of `setCfg_ChanTcType()` and `setCfg_ChanType()` and returns `ERR_DEV_NOT_READY` (86) for any non-zero frame status; `enableAllChannels()`, the other writes and the other devices are outside it. It asked for a fault of the original fixture that answers with a non-zero frame status, so that both repositories test a refusal with one fixture. The owner authorized that change here (item 3) with its size: the four kinds of check of the new case, three mutations of the fixture, and one run of every case.
- Decision Date: 2026-12-28. The owner chose what the driver does on a refused type write: it writes again after a wait, and when the write is still refused after a set number of attempts it returns the error and leaves the record in alarm, so that a record that differs from the unit is visible. The wait and the number of attempts are set after the uldaq-env session reports its commit and error code, from the real-unit numbers of the tcmd session (no refusal at 0.2 s between writes; the driver path writes about 21 ms apart).
- Decision Date: 2026-12-28. The uldaq-env session reported the patch as commit d359f98 on its master: `ulAISetConfig()` with `AI_CFG_CHAN_TC_TYPE` or `AI_CFG_CHAN_TYPE` returns `ERR_DEV_NOT_READY` (86) when a TC-32 refuses the write. The lab EPICS-env session installs it from a tag after the 24-hour run of the tcmd session ends. The owner chose to start the driver change before that, against a library built in a scratch clone of uldaq-env at d359f98 with the targets of that repository, and accepted the change and its size: on 86 the driver waits 50 ms and writes again, at most 4 more times, then returns the error; a new fixture case with four kinds of check (a refused write taken at the next attempt, a write refused at every attempt, a write taken after the refusals end, the wait between attempts), the existing refusal case judged on the result of the IOC, one run on the driver before the change, three mutations of the driver, and one run of every case.
- Decision Date: 2026-12-28. The uldaq-env session holds its tag until the real-unit test (T5) has ended, the lab EPICS-env session installed the library only from a tag, and T5 needs that install. The owner broke the loop: the library is installed from the commit d359f98 for T5, and the tag follows the test.
- Decision Date: 2026-12-28. The owner chose to merge the branch into `site` before T5, and to make later changes on `site` without a branch. With a library that does not report the refusal the driver behaves as before, because the error code never occurs.
- Decision Date: 2026-12-29. The driver check (T5) saw no refusal, so the owner chose one more run with a plain ULDAQ client (T7), which provokes refusals, to see the error code and the write after 50 ms on the real unit. The run was agreed with the uldaq-env session as one request; it judges the library patch and the values of the driver apart, and it does not run the code of the driver.
- Decision Date: 2026-12-29. On the results of T5 and T7 the owner chose to close the row, with the retry of the driver exercised on the fixture only (T4), because the driver path meets no refusal on the real unit. For the writes at a connection the owner accepted the answers of the unit in place of a read-back: the same records send them through the same driver function as the writes from J to K that were read back.

##### Implementation Plan

Plan Status: accepted
Plan Acceptance: item 3 accepted by the owner on 2026-12-27 and item 5 on 2026-12-28; items 1, 2 and 4 are runs and landings of other sessions
Implementation Authorization: 2026-12-27 for item 3 on `site`; 2026-12-28 for item 5 on the branch `fix-refused-type-write`
Superseded Plan Artifacts: none

1. The tcmd session runs T1 on the real TC-32.
2. The tcmd session runs T2, requested on 2026-12-26.
3. Add the fault `status` to `tests/TC32.pm` (a complete reply with a given frame status and no payload, the request not applied, the connection kept; a fault armed without a non-zero status is a fixture error) and the case `temperature-type-refused` to `tests/test_reconnect.pl`, described in `tests/README.md` (T3); report the commit, the SHA-256 of `tests/TC32.pm` and the shape of the fault to the uldaq-env session.
4. The uldaq-env session lands the carried patch and reports its commit and the error code; the lab EPICS-env session then installs the library in the lab tree.
5. In `measCompApp/src/drvMultiFunction.cpp`, send a channel type write that returns `ERR_DEV_NOT_READY` again after 50 ms, at most 4 more times, for `AI_CFG_CHAN_TC_TYPE` and `AI_CFG_CHAN_TYPE`; the cases refuse the type write only; add the case `temperature-type-retry`, judge the result of the IOC in `temperature-type-refused`, and describe the behavior in `docs/reconnection.md`, the user documentation and `tests/README.md` (T4); on the branch `fix-refused-type-write`.
6. Merge the branch into `site` (done by the owner, 80621a6). After the lab tree holds the patched library and this driver, the tcmd session runs T5; its result goes to the uldaq-env session, whose tag waits for it, and the merge commit and the tag go to the office EPICS-env session.

##### Test Plan

| Label | Layer | Method | Environment | Expected Result |
| --- | --- | --- | --- | --- |
| T1 | Real unit | With a plain ULDAQ client and no IOC, write the type of the 32 channels, each write changing the value the channel holds, three trials each: back-to-back and with 0.2 s between channels on a new connection, and three back-to-back passes on one connection; then three starts of the site IOC with the unit at J and the records at K. Read the 32 types back from the unit after each pass. | Real TC-32 with the tcmd session, measComp 2a4d74f for the IOC starts | The channels that keep the old type in each condition, with the return code of each write and the time of each pass. |
| T2 | Real unit | With a plain ULDAQ client, no IOC and a packet capture: set the 32 channels to K with 0.2 s between channels, write J to channels 0 to 31 back-to-back and read back; set K again, write J with 0.2 s between channels and read back. For each channel compare the byte of the previous channel in the answer to the 0x14 read with the byte written by the 0x15 that follows. | Real TC-32 with the tcmd session | Back-to-back: every channel left at K has a later 0x14 answer that still shows K for it and a 0x15 that writes K back; spaced: none. |
| T3 | Integration | Run the case `temperature-type-refused`: the fixture refuses the type write of channel 0 with frame status 3 and then 2. Run it on three copies of the fixture: one that applies the refused write, one that answers status 0, one that closes the connection after the refusal. Run every case of `tests/test_reconnect.pl` with the changed fixture. | Common integration environment with the TC32, E-1608 and E-TC fixtures | The reply is the frame of a refusal, the unit keeps its type, the port stays connected and the next write is applied; each copy fails the check that names its fault; every case passes. |
| T4 | Integration | With a ULDAQ library that reports the refusal, run the case `temperature-type-retry` and the case `temperature-type-refused` on the change, the first also on the driver before the change, and on three copies of the driver: one that allows one more attempt, one that does not wait, one that returns success when the last attempt is refused. Run every case on the change. | Common integration environment with the TC32 fixture and ULDAQ built from uldaq-env d359f98 | On the change a write refused once is taken at the next attempt at least 50 ms later, a write refused at every attempt is sent five times and returns an error with the unit and the parameter unchanged, the type record goes to alarm with the port connected, and a write after the refusals is taken; the driver before the change fails the first check; each copy fails the check that names its fault; every case passes. |
| T5 | Real unit | The tcmd session runs the change on the real TC-32 after the lab tree holds the patched ULDAQ library and this driver: type writes that the unit refuses are sent again and taken, read back from the unit. | Real TC-32 with the tcmd session | The unit holds the type of every record after writes that were refused at first; no record stays in alarm. |
| T6 | Integration | The office EPICS-env session runs every case and its exit loop on a4de240 with ULDAQ from uldaq-env d359f98, and the two refusal cases of the same commit with its installed ULDAQ. | Two test machines of the office EPICS-env session, EPICS Base 7.0.11, Debian 13 and Rocky Linux 8.10 | Every case passes with the patched library; `temperature-type-refused` and `temperature-type-retry` fail with the library that does not report the refusal. |
| T7 | Real unit | With a plain ULDAQ client on the library of uldaq-env d359f98, no IOC and a packet capture, each pass starting from 32 channels read back at K: (A) write J to channels 0 to 31 back-to-back without a retry, three trials; (B) the same, but wait 50 ms after `ERR_DEV_NOT_READY` and write again, at most 4 more times, three trials; read back after each pass. | Real TC-32 with the tcmd session | A: the writes that return 86 are exactly those answered with a non-zero frame status, the refused channels read back K and the others J, and the connection stays usable. B: every channel ends with code 0 within 5 attempts and reads back J. |

##### Verification Results

| Label | Observed At | Environment | Result | Evidence |
| --- | --- | --- | --- | --- |
| T1 | 2026-12-26T18:11Z-18:14Z | Real TC-32 with the tcmd session (tcmd 3b97555); a plain ULDAQ client of the lab tree for the writes, measComp 2a4d74f installed in the lab tree for the IOC starts | Every write returned no error. Back-to-back on a new connection (32 writes in 0.14 to 0.19 s): 16, 10 and 14 channels kept the old type. With 0.2 s between channels (6.4 s): none, three times. Three back-to-back passes on one connection, three trials: 13, 5, 7; 12, 9, 9; 8, 7, 7 channels not taken, a lower bound for the second and third pass, because a channel whose earlier write was dropped already held the target. The channels not taken come mostly in adjacent pairs and change from pass to pass. Driver path, three starts of the site IOC with the unit at J and the records at K: 32 channels at K each time | Results reported by the tcmd session on 2026-12-26, written here |
| T2 | 2026-12-28T05:09Z-05:10Z | Real TC-32 with the tcmd session (tcmd 3b97555), a plain ULDAQ client of the lab tree, no IOC, a packet capture of the connection | The expected observation occurred, but it does not show a stale read: a read answers K both after a refused write and after a stale read would, and the frame status of the write answers tells the two apart. Back-to-back: 12 of 32 channels kept K (3, 4, 7, 8, 10, 11, 14, 15, 19, 20, 25, 26), and exactly those 12 writes were answered with frame status 3 in about 1.0 ms; the other 20 had status 0 in 3.5 to 9.6 ms. For every channel the byte of the previous channel in the answer to the `CMD_TIN_CONFIG_R` read equals the byte of the following write: J after an accepted write, K after a refused one, so no read was stale and the later write of K changed nothing. A refused write came 5 to 8 ms after the last accepted one and an accepted one 4 to 11 ms after it, with packet times to 1 ms, so the run gives no threshold. With 0.2 s between channels all 32 writes had status 0 in 5.6 to 6.3 ms and all 32 channels read J. In two earlier captures of the driver path (2026-12-24 and 2026-12-25) all 484 write answers and all 660 read answers had status 0 | Results reported by the tcmd session on 2026-12-27, written here |
| T3 | 2026-12-28T09:20Z-09:33Z | Working tree of `site` after c866139 with the changed fixture and test script; the test IOC built on 2026-12-27 from a working tree whose `tests/reconnect_ioc.cpp` and `measCompApp/src/drvMultiFunction.cpp` equal c866139, the other build inputs not compared; EPICS Base 7.0.10, asyn 4.46.0, ULDAQ of the lab tree; the 24-hour IOC of the tcmd session ran on the same host | Pass: `temperature-type-refused` passes its 8 checks; with status 3 the reply is `db 95 <frame> 03 00 00 <checksum>`, the form the real unit sent. The IOC returned success for both refused writes, as on the real unit; that value is recorded and not judged. The copies fail as planned: the applied refusal at `refused type write with status 3 leaves the unit type`, the status 0 at `type write is refused with frame status 3`, the closed connection at `refused type write with status 3 keeps the connection and valid temperatures`, each run reading the mutated file. A copy of the test that arms the fault without a value fails, with the fixture error `status fault needs a non-zero frame status` recorded. Not proven by a mutation: the first check (type K accepted) and the last (the next write applied). Every case: 51 cases, 1247 checks, 0 failed | Runner output and evidence file of each run |
| T4 | 2026-12-28T20:36Z-20:49Z | Working tree of the branch `fix-refused-type-write` exported and built in a scratch directory; EPICS Base 7.0.10, asyn 4.46.0; ULDAQ built in a scratch clone of uldaq-env at d359f98 with its `init`, `conf`, `build` and `install` targets (library SHA-256 starting a70d0959, header equal to the one the uldaq-env session reported); the 24-hour IOC of the tcmd session ran on the same host | Pass. On the change `temperature-type-retry` passes its 6 checks: the write refused once is taken at the second request 50.6 ms after the first, and the write refused at every attempt is sent 5 times and returns an error; `temperature-type-refused` passes its 8 checks with the IOC returning an error. The driver before the change, with the same library, fails `type write refused once is taken at the next attempt` (one request, an error). The copies fail as planned: one more attempt at `type write refused at every attempt returns an error after the set attempts` (6 requests), no wait at `type write waits before the next attempt` (0.8 ms), the swallowed error at the same check as the first copy and at `type write is refused with frame status 3` of `temperature-type-refused`; each built source matches its mutated file. Every case: 52 cases, 1253 checks, 0 failed. Not exercised: the retry of the channel type write (`AI_CFG_CHAN_TYPE`), which no check refuses | Runner output and evidence file of each run |
| T5 | 2026-12-29T08:25Z-08:28Z | Real TC-32 with the tcmd session (tcmd d22df3a), measComp a4de240 and ULDAQ d359f98 installed in the lab tree, a packet capture; three trials, each an IOC start, type J and then type K put to the 32 records in one console batch | No refusal occurred, so the retry was not exercised on the real unit. All 288 type writes (32 at each connection start and 64 in the batches of each trial) were answered with status 0; after each batch the 32 type records and the 32 temperatures had no alarm; the last accepted write before the K batch carried J on all 32 channels, and the unit read back 32 x K after each IOC stop. Gaps between type writes: at least 16.1 ms in the batches and 20.3 ms at the connection start, wider than the 5 to 8 ms at which refusals were seen | Results reported by the tcmd session on 2026-12-29, written here; recorded in tcmd f15f50e as M13 / T1 of `docs/milestone-543f4cd.md`, with the write gaps in `docs/evidence/m16-batches.txt` |
| T6 | 2026-12-28T21:29Z-21:47Z | Two test machines of the office EPICS-env session with simulated units; EPICS Base 7.0.11, asyn 4.46.0; Debian 13 (GCC 14.2.0) and Rocky Linux 8.10 (GCC 8.5.0); ULDAQ d359f98 built into a private prefix | Pass: 52 of 52 cases at the first attempt and 150 of 150 exit-loop runs on each machine. With the installed ULDAQ 1.2.2-2 both cases fail on both machines, at `type write is refused with frame status 3` and at `type write refused once is taken at the next attempt` | Results reported by the office EPICS-env session on 2026-12-28, written here |
| T7 | 2026-12-29T08:33Z-08:35Z | Real TC-32 with the tcmd session, a plain ULDAQ client on the lab tree library (SHA-256 starting a70d0959), no IOC, a packet capture | Pass, A and B. A: 15, 12 and 14 of 32 writes refused; B: 6 in each trial. All 59 refusals had frame status 3 and returned 86, the other 151 of the 210 writes returned 0, and no other code occurred; no read was answered with a non-zero status. A: the refused channels read back K and the others J, and every write after a refusal was answered. B: each refused channel was taken at the second attempt, 51.6 to 52.0 ms after the first, and the unit read back 32 x J. Not shown: the code of the driver sending a write again on the real unit, which only the fixture exercises (T4) | Results reported by the tcmd session on 2026-12-29, written here; recorded in tcmd f15f50e as M13 / T2 (A) and T3 (B) of `docs/milestone-543f4cd.md`, with the refused writes in `docs/evidence/m17-compare.txt` |

##### Closure Evidence

- The cause is known: the unit can refuse a type write that follows another one too closely, with frame status 3, and ULDAQ returned no error (T1, T2). Refusals were seen 5 to 8 ms after an accepted write, but writes 4 to 11 ms after one were also accepted, so no safe gap below the 16 ms of the driver path is known. The remedy is the ULDAQ patch of uldaq-env d359f98 (jeonghanlee/uldaq-env#7), which returns `ERR_DEV_NOT_READY`, and the driver change cc72c9b, which sends the write again after 50 ms, at most 4 more times, and then fails it; it was merged into `site` as 80621a6 by the owner, and `origin/site` held 80621a6 when fetched on 2026-12-29. The fixture cases pass and fail as planned (T3, T4), also on EPICS Base 7.0.11 on Debian 13 and Rocky Linux 8.10 (T6). On the real TC-32 the installed driver met no refusal (T5): in each of three trials it changed the 32 channels from J to K, read back from the unit as 32 x K, and the unit accepted all 96 type writes sent at the three connections. Those 96 rest on the answers of the unit and not on a read-back, because the unit already held K; in T7 every write answered with status 0 was found on the unit. A plain client saw 86 for exactly the refused writes and each one taken at the second attempt (T7). Limits: the driver itself has not sent a write again on a real unit; the retry of the channel type write is not exercised; a refused write of the type table that the library sends at a connection, of the open detection and of the E-TC is still not reported by the library.
- The row has no issue.

#### M12 - Factory Calibration Table Write Of The E-TC

Origin: 84122eb / M12
Identity History: none
GitHub Issue: none
Status: Complete

##### Summary

`AiETc::setCfg_CalTableType` of ULDAQ 1.2.2 clears the open detection bit (bit 0 of the measurement byte) instead of the calibration bit (bit 1) when the factory table is selected, so an E-TC could not be set back to the factory table (row M3, decision of 2026-12-06). uldaq-env commit df3beb4 (2026-12-29, jeonghanlee/uldaq-env#6) corrects it in the carried patch. The case `etc-calibration` required the wrong result, and the documents advised against the Factory state.

##### Scope

Make `etc-calibration` require the corrected result, state the needed library in the documents and the template comment, and check the write on the real E-TC.

Out of scope: the driver, which passes the value to ULDAQ unchanged; the TC-32, whose write is correct; the ULDAQ patch, its tag and its installation.

##### Completion Criteria

- `etc-calibration` passes with a library of df3beb4 and fails at the changed check with the library of d359f98, and every other case passes with the library of df3beb4.
- `docs/reconnection.md`, `tests/README.md`, the help of `tests/test_reconnect.pl` and `measCompTemperatureCalibration.template` describe the Factory state and the library it needs.
- On the real E-TC the factory table is selected again after the field table with the open detection unchanged, and the unit ends in the state it had before.

##### Dependencies And Decisions

- Decision Date: 2026-12-29. After the uldaq-env session reported df3beb4, the owner accepted the plan below with its test size and authorized the change and the fixture tests. T4 on the real unit writes its settings and is authorized separately.
- Decision Date: 2026-12-29. The owner chose to close the row on the results of T1 to T4.
- Decision Date: 2026-12-29. The owner chose to run T4 with the tcmd session before a tag and an installation. The IOC of that run loads the library of df3beb4 from a scratch build through `LD_LIBRARY_PATH`, so the lab tree is not changed; the owner gave the go in the tcmd session.
- The record is no evidence for the unit: the driver sets it to the written value when the write returns no error, so the tests judge the measurement byte of the unit.
- Limit, stated before the runs: that the driver writes the factory table back after a reconnection is not tested; `etc-calibration-cycle` tests the same function with the field table.
- The office EPICS-env repository pins measComp 4.4-1 with uldaq-env 1.2.2-3 since its commit b9af662 (2026-12-29); a measComp with this change needs a uldaq-env tag that contains df3beb4 in the same step, or `etc-calibration` fails there.

##### Implementation Plan

Plan Status: accepted
Plan Acceptance: 2026-12-29, with the test size of T1 to T4
Implementation Authorization: 2026-12-29 for items 1, 2 and 4, and for item 3 with the go of the owner in the tcmd session
Superseded Plan Artifacts: none

1. Change the last calibration check of `exercise_etc_calibration()` in `tests/test_reconnect.pl` to byte `01`, and its description in the script help and `tests/README.md`. Verified by T1 and T2.
2. State the needed library in `docs/reconnection.md`, `tests/README.md` and `measCompApp/Db/measCompTemperatureCalibration.template`.
3. The tcmd session runs T4 with the scratch build of df3beb4.
4. Report the commit and the result of T4 to the uldaq-env session, whose tag waits for this change, and to the EPICS-env sessions.

##### Test Plan

| Label | Layer | Method | Environment | Expected Result |
| --- | --- | --- | --- | --- |
| T1 | Integration | Run `etc-calibration` once with a ULDAQ library built from df3beb4 and once with the library of d359f98. The case disables the open detection (byte `01`), writes Field (`03`) and then Factory. | Common integration environment with the E-TC fixture | df3beb4: byte `01` after Factory and every check passes. d359f98: byte `02`, and the case fails at the check of the factory table write. |
| T2 | Integration | Run every case once with the library of df3beb4, each with the template and the hosts file that `tests/README.md` names. | Common integration environment | All 53 cases pass. |
| T3 | Static | The Perl checks of `tests/README.md` on the host and on Rocky 8; the compile checks are left out because no C++ file changes. | Host and the Rocky 8 image | No error. |
| T4 | Real unit | On the real E-TC, under a packet capture and in one connection of an IOC that loads a library with df3beb4: disable the open detection, write Field, write Factory, enable the open detection; read the unit directly before the IOC start and after its stop. If the factory table is not selected at the end, write it with a plain ULDAQ client on that library and read it back. | The tcmd laboratory with the real E-TC | The measurement byte goes `01`, `03`, `01`, `00`, each value confirmed by the read of the unit that precedes the next write or by the direct read at the end; no temperature alarm; the state at the end equals the state before. |

##### Verification Results

| Label | Observed At | Environment | Result | Evidence |
| --- | --- | --- | --- | --- |
| T1 | 2026-12-29T11:16Z | Working tree of `site` on 3df6825 with the change, whose test script and template are those of commit 7464cc8; EPICS Base 7.0.10, asyn 4.46.0; ULDAQ built from a clone of uldaq-env at df3beb4 with its `init`, `conf`, `build` and `install` targets (library SHA-256 starting 069c0455), and the library of the lab tree (d359f98, a70d0959) with a test IOC built from the same sources | Pass. df3beb4: byte `01` after Factory, all 8 checks passed. d359f98: byte `02`, and the case fails at `E-TC factory table written from its record clears the calibration bit and keeps the open detection bit` after 6 passed checks | Runner output and evidence file of each run |
| T2 | 2026-12-29T11:16Z-11:28Z | The environment of T1 with the library of df3beb4 | Pass: 53 of 53 cases at the first attempt, 1260 checks, 0 failed | Runner output and evidence file of each run |
| T3 | 2026-12-29T11:28Z | Debian 13 host and `jeonghanlee/rocky8-epics:1.1.0` | Pass: no error | Output of the commands |
| T4 | 2026-12-29T20:53Z-20:55Z | The tcmd laboratory; the real E-TC; tcmd built on measComp 767d096; the IOC loaded the library of df3beb4 from the scratch build of T1 (SHA-256 starting 069c0455, read from its `/proc` maps); a packet capture, no power-off | Pass. The unit held byte `00` (detection enabled, factory table) at the connection. The four writes carried `01` (Disable), `03` (Field), `01` (Factory) and `00` (Enable), 11 s apart, and each read of the unit before the next write and the direct read after the IOC stop returned the byte written before it. All 12 writes of the measurement byte in the capture, the 8 of the connection included, had status 0. The 8 temperatures had no alarm after each write, and types, open detection and table read the same before and after. Recorded, not judged: the temperatures moved by 0.007 to 0.020 C from Factory to Field and by up to 0.031 C back | Results reported by the tcmd session on 2026-12-29, written here; recorded in tcmd f4d4385 as M15 |

##### Closure Evidence

- Closed on 2026-12-29 by the owner's decision. The test, the documents and the template comment are in commit 7464cc8, which `origin/site` held when fetched on 2026-12-29. T1 to T3 pass with a library of uldaq-env df3beb4, the changed check fails with the library of d359f98 as planned, and on the real E-TC the factory table was selected again with the open detection unchanged (T4).
- Reported on 2026-12-29 to the uldaq-env session and to the lab and the office EPICS-env sessions (item 4 of the plan).
- Limits: the driver writing the factory table back after a reconnection is not tested. The uldaq-env tag for df3beb4, 1.2.2-4 of 2026-12-29, and its installation are outside this row; the lab tree still held d359f98 when the row was closed.

##### GitHub Projection

Title: none
Labels: none
GitHub Milestone: none
Observed State: none
Observed Labels: none
Observed Milestone: none
Last Compared: never

#### G1 - Real TC-32 Run Of The Dropped-Write Test By The tcmd Session

Origin: 84122eb / G1
GitHub Issue: none
Status: Complete

##### Summary

The tcmd session holds the lab TC-32 and runs M11 / T1 on it; M11 waits for that result. Requested on 2026-12-26.

##### Completion Criteria

- The tcmd session reports the read-back of every pass of M11 / T1.

##### Verification Results

| Observed At | Result | Evidence |
| --- | --- | --- |
| 2026-12-26T18:11Z-18:14Z | Complete | The tcmd session reported the read-back of every pass of M11 / T1 on 2026-12-26; the result is in the Verification Results of M11 |

##### Closure Evidence

- Complete on 2026-12-26 with the report of the tcmd session.

## Backlog

Backlog rows are unassigned, use the same schema, and are excluded from the release tally. M13 is Deferred; M2, M3, M4, M5 and M8 are Complete.

### Work

| ID | Work unit | Type | Status | Ready | Deps | Done when / Evidence |
| --- | --- | --- | --- | --- | --- | --- |
| M2 | Persistent errors of the other poll-loop reads | Carry-forward | Complete | No | | The two analog input reads print one line that names the channel when a persistent error starts and one when it ends, as the temperature read does, shown by the case `analog-read-error`, which fails on the driver before the change, and on a real E-1608 by the tcmd session; the digital input, counter and scan status reads already report once per outage; done in commit 0bd4151 and closed 2026-12-29 on T1 to T4; [detail](#m2---persistent-errors-of-the-other-poll-loop-reads) |
| M3 | E-TC array read | Carry-forward | Complete | No | | The E-TC reads its channels with one request per poll and exposes its cold-junction temperatures, calibration table and calibration dates, verified with an E-TC protocol fixture and on a real E-TC; the array read and the calibration records are implemented (commit 250828a) and pass the fixture cases, the two cold-junction records (decided 2026-12-29) are implemented (commit 62287f3) and pass the fixture case (T3, 2026-12-29), the real-E-TC check of the array read, the calibration table and the dates passed on 2a21850 (T6, 2026-12-25), the real-E-TC check of the cold-junction records passed on 767d096 (T8, 2026-12-29); closed 2026-12-29; [detail](#m3---e-tc-array-read) |
| M4 | Thermocouple settings not sent after a sensor change or an offline start | Carry-forward | Complete | No | | After a channel is set to disabled and back to a thermocouple input, and after an IOC start with the unit off, the driver sends the thermocouple type and open-detect setting to the unit, or the owner records that it need not, verified by reading the type back from the unit; closed 2026-12-28 on the type read back from the real TC-32 (T4, 2026-12-26); the first remedy (the type sent again after the sensor write) is in commit 8729a11, and the second remedy (a template with the asyn record of the port) is in commit 322bc8e and passes its fixture cases; issue #16, closed; [detail](#m4---thermocouple-settings-not-sent-after-a-sensor-change-or-an-offline-start) |
| M5 | Long power-off of the TC-32 on hardware | Carry-forward | Complete | No | | A power-off of the TC-32 of several hours with the IOC running is observed, with the retry intervals, the process size and the recovery recorded, or the owner records that it need not; closed 2026-12-29 on three 3-hour outages of the TC-32 and one of the E-TC, observed on 2026-12-24 and 2026-12-25 (T1); the 60-second cap stays unverified, because it needs an attempt longer than 6 seconds; [detail](#m5---long-power-off-of-the-tc-32-on-hardware) |
| M8 | Support library records its ULDAQ dependency | Carry-forward | Complete | No | | The library built from the upstream Makefile lists libuldaq as needed, with `ULDAQ_DIR` defined and undefined; the owner chose to carry it in the upstream Makefile (option A, 2026-12-09) and the change, commit 484d00d, is merged into `site` as 8963799; observed in a scratch build of tcmd on 2026-12-09; [detail](#m8---support-library-records-its-uldaq-dependency) |
| M13 | One open detection setting shown by many records | Carry-forward | Deferred | No | | Every open detection record of a bank shows the value that the TC-32 or the E-TC holds after a write and after a connection, while the database value still reaches a unit switched on later; deferred by the owner on 2026-12-30 (2026-12-29 PST), after a trial showed that records that follow the driver through asyn can differ from the unit when their values differ; [detail](#m13---one-open-detection-setting-shown-by-many-records) |

### Backlog Details

#### M2 - Persistent Errors Of The Other Poll-Loop Reads

Origin: 84122eb / M2
Identity History: none
GitHub Issue: none
Status: Complete

##### Summary

The poll loop of `MultiFunction::pollerThread()` reports a failing read through `reportError()`. The `DIn`, `CIn` and the two scan status reads report only when the previous poll had no error (`if (!prevStatus)`), so they print one line for each outage. Before commit 0bd4151 the two `AIn` reads called `reportError()` on every poll while a non-connection error persisted (`drvMultiFunction.cpp`, read 2026-11-11); since then they report once per change and channel, as the temperature read does. An input range that the unit does not support makes ULDAQ refuse every read of that channel with `ERR_BAD_RANGE` (13) without a request to the unit, so the error lasts on one channel while the connection and the other channels stay healthy; the same condition works on the fixture and on a real E-1608. The guards of the other reads come from the upstream commit e32f3c6 of 2020-11-09.

##### Scope

Let the two `AIn` reads report a persistent error once per change and channel, as the temperature read does, through one function that both use.

Out of scope: the temperature read and connection errors.

##### Completion Criteria

- A persistent error of an analog input read prints one line that names the channel when it starts and one when it ends, shown by a fixture case that fails on the driver before the change and on a real E-1608, and every other case passes.
- The documents describe the reporting.
- The owner closes the row with a dated decision.

##### Dependencies And Decisions

- Decision Date: 2026-11-11. The owner chose to narrow this row to the two `AIn` reads at a low priority, because the other reads already report once per outage.
- Decision Date: 2026-12-29. The owner chose to close the row on the results of T1 to T4.
- Decision Date: 2026-12-29. The owner chose to make the change, accepted the plan below with its test size, and named the lab E-1608 for T4, with nothing wired to it. The owner gave the go for T4 in the tcmd session.
- Added while the change was written: a channel that is not read (its type is not a voltage, the E-1608 is in differential mode, or the waveform digitizer runs) starts over, so that an error present afterwards is reported. No case tests this.
- Limits: the `AIn` read of a USB-TEMP-AI uses the same function and is not tested, because no fixture or unit is available. That a different error on a failing channel is reported again is tested on the temperature read only (`read-error`), through the same function.
- The criterion of T4 for the inputs 4 to 7 was corrected after the run of the installed driver and before the run of the change: without an input mode record the driver holds differential mode and reads the inputs 0 to 3 only.

##### Implementation Plan

Plan Status: accepted
Plan Acceptance: 2026-12-29, with the test size of T1 to T4
Implementation Authorization: 2026-12-29
Superseded Plan Artifacts: none

1. Replace `reportTemperatureStatus()` in `measCompApp/src/drvMultiFunction.cpp` by `reportReadStatus()`, which takes the status of the channel, the vendor call and the label of the line, and use it for the temperature and both `AIn` reads; clear the status at a connection. Verified by T1 and T2.
2. Add the command `RANGE` to `tests/reconnect_ioc.cpp` and the case `analog-read-error` to `tests/test_reconnect.pl`, with its description and mutation table in `tests/README.md`.
3. Describe the reporting in `docs/reconnection.md`.
4. The tcmd session runs T4 with a scratch build.

##### Test Plan

| Label | Layer | Method | Environment | Expected Result |
| --- | --- | --- | --- | --- |
| T1 | Integration | Run the case `analog-read-error` on the E-1608 fixture: write an unsupported range to the inputs 0 and 1 for more than 100 polls, set one back, then the other, and reconnect while both fail. Once on the change, once on the driver before it, and once on each of three mutated drivers. | Common integration environment with the E-1608 fixture | One line for each channel at the start, one at each end, and one for each channel after the reconnect, with input 2 valid. The driver before the change and one status shared by all channels fail the first check, no line at the end fails the second, a status kept over a connection fails the last. |
| T2 | Integration | Run every case once, because the temperature read uses the changed function. | Common integration environment | All 54 cases pass. |
| T3 | Static | The static checks of `tests/README.md` on the host and on Rocky 8. | Host and the Rocky 8 image | No error and only the expected compile warnings. |
| T4 | Real unit | On the lab E-1608, with the analog input, device and two test records only: 60 s without a change, an unsupported range on the inputs 0 and 1 for 60 s, input 0 set back, input 1 set back. Once with the installed measComp 4.4.2 and once with the change. | The tcmd laboratory with the real E-1608 | 4.4.2: about two lines per poll. The change: one line for each channel at the start and one at the end, none in the first 60 s. In both: inputs 0 and 1 INVALID while refused, 2 and 3 without alarm, no disconnection. |

##### Verification Results

| Label | Observed At | Environment | Result | Evidence |
| --- | --- | --- | --- | --- |
| T1 | 2026-12-29T22:27Z-22:28Z | Working tree of `site` on d7dba37 with the change (`drvMultiFunction.cpp` SHA-256 starting 84cbc1d2), whose driver and tests are those of commit 0bd4151; EPICS Base 7.0.10, asyn 4.46.0, ULDAQ of the lab tree (uldaq-env 1.2.2-4) | Pass. The change printed 2 lines while the driver before it printed 203 in the same number of polls; it passes every check. The driver before the change and the three copies fail at the planned check; each built source matches its mutated file | Runner output and evidence file of each run |
| T2 | 2026-12-29T22:28Z-22:41Z | As T1 | Pass: 54 of 54 cases at the first attempt, 1278 checks, 0 failed | Runner output and evidence file of each run |
| T3 | 2026-12-29T22:41Z | Debian 13 host and `jeonghanlee/rocky8-epics:1.1.0` | Pass: no error, only the expected warnings | Output of the commands |
| T4 | 2026-12-29T22:33Z-22:37Z (4.4.2) and 22:43Z-22:46Z (the change) | The tcmd laboratory; the real E-1608 with nothing wired to it; measComp 4.4.2 installed in the lab tree, and a scratch build of the tree of T1 (`libmeasComp.so` SHA-256 starting 7690b063, read from the `/proc` maps of the IOC); ULDAQ 1.2.2-4 of the lab tree; no output record loaded | Pass. 4.4.2: no line in the first 60 s, 2374 lines in 1186 polls with two inputs refused, 407 lines in the 20 s with one, and none from the first poll after both were set back. The change: four lines in the whole run, one for each of the inputs 0 and 1 at the start (1179 polls with both refused) and one at the end of each. In both runs the inputs 0 and 1 were INVALID while refused and without alarm afterwards, 2 and 3 had no alarm, 4 to 7 were INVALID because they are not read, no disconnection and no other error line; `LAST_ERROR_MESSAGE` was empty at the end | Results reported by the tcmd session on 2026-12-29, written here; recorded in tcmd 1cbf612 as M16 |

##### Closure Evidence

- Closed on 2026-12-29 by the owner's decision. The driver, the test and the documents are in commit 0bd4151, which `origin/site` held when fetched on 2026-12-29. T1 to T3 pass, the driver before the change and three mutated drivers fail as planned, and on the real E-1608 the change printed 2 lines where the installed 4.4.2 printed 2374 (T4).
- The commit was sent to the lab and the office EPICS-env sessions on 2026-12-29. No tag contains it; the lab tree holds 4.4.2.
- Limits: see Dependencies And Decisions; the start over of a channel that is not read, and the read of a USB-TEMP-AI, are not tested.

##### GitHub Projection

Title: none
Labels: none
GitHub Milestone: none
Observed State: none
Observed Labels: none
Observed Milestone: none
Last Compared: never

#### M3 - E-TC Array Read

Origin: 84122eb / M3
Identity History: none
GitHub Issue: none
Status: Complete

##### Summary

Before commit 250828a the driver read the E-TC network thermocouple device one channel per `ulTIn()`, so each channel cost its own request, while `AiETc::tInArray()` of ULDAQ 1.2.2 reads a range with one `CMD_TIN` request and maps the device values -8888 and -9999 to -9999 and -11111 (`src/net/ai/AiETc.cpp`, read 2026-11-09). The E-TC protocol fixture `tests/ETC.pm` exists since commit 4f9b411 (2026-12-06). Commit 250828a routes the E-TC through `readTemperatureRuns()` and adds the calibration table and calibration date records. The driver reads the two cold-junction temperatures since commit 62287f3.

##### Scope

Give the E-TC the functions the TC32 has, except the rejection frequency, which `AiETc` does not have: the array read of the channels, the cold-junction temperatures, the calibration table and the calibration dates, with their records, the reread of the calibration table and the dates after a reconnection, and their tests and documents.

Out of scope: the TC32, which reads its channels in one request, and USB boards.

##### Completion Criteria

- An E-TC poll reads each run of consecutive enabled channels of one scale with one temperature request, which is one request when all channels are enabled at one scale, and the open-thermocouple and disabled-channel values reach the records as they do for a single-channel read.
- The two cold-junction temperatures, the calibration table and the factory and field calibration dates of the E-TC reach records, and the field table written through its record reaches the unit without changing the open detection; the factory-table write is left out because of the ULDAQ defect named in the decision of 2026-12-06.
- At each connection of the port the calibration table written before it is written back to the unit, and the table and the dates are read again; the cold-junction values follow the polls.
- The tests of these items pass on the E-TC fixture with their negative controls, the documents describe the E-TC records, and the code is checked on a real E-TC.
- The owner closes the row with a dated decision on the results of T3, T7 and T8, or defers or retires it.

##### Dependencies And Decisions

- Decision Date: 2026-12-06. The owner stated that the site uses the E-TC, set the priority of this row to low, and chose the scope that keeps the functions of the TC32 on the E-TC: the array read, the cold-junction temperatures, the calibration table and the calibration dates, with their records, the reread of the table and the dates at a connection, and their tests and documents; the rejection frequency is left out because `AiETc` has none.
- Decision Date: 2026-12-29. The owner chose two records for the cold-junction values, `UnitColdJunction0` and `UnitColdJunction1`, which show the two values as the unit returns them. `AiETc` returns two cold-junction values for the whole unit (`CMD_CJC`), where the TC32 has one for each channel, and the source does not say which channels each value belongs to, so eight records, one for each channel, would rest on a guess; they can be added once the pairing is known.
- Decision Date: 2026-12-06. The owner decided that a choice of this row that has a TC32 counterpart is taken as the TC32 does it, and that the session proceeds on that rule without asking. By that rule the closure of this row needs a check on a real E-TC, recorded in the Closure Evidence of this row, because the fixture answers from the ULDAQ source; and the E-TC gets the check of an open and a disabled channel that the TC32 has. The rule does not settle the shape of the cold-junction records, which the decision of 2026-12-29 does.
- Decision Date: 2026-12-06. `AiETc::setCfg_CalTableType` of ULDAQ 1.2.2 clears `config.otd` (bit 0 of the measurement byte, which disables open detection when set) where its other branch sets `config.cal` (bit 1, which selects the field table), so a write of the factory table leaves the field-table bit set and enables the open detection (`src/net/ai/AiETc.cpp`, read 2026-12-06); T4 observed the byte `03` becoming `02` on the fixture, and the owner chose to report the defect to the ULDAQ owner and to leave the factory-table write of the E-TC out of this row, so the driver does not work around it and the test records the result of the ULDAQ source.
- Decision Date: 2026-12-08. The owner chose to record the real-E-TC session of 2026-12-07 on the installed 1612c38 as an observation in the Closure Evidence and not as closure, and to make the real-unit check of the code of this branch (array read, calibration table and dates) when that code is installed.
- Decision Date: 2026-12-26. The owner chose to record the real-E-TC run of the tcmd session on 2a21850 (T6); the shape of the cold-junction records was decided on 2026-12-29.
- Decision Date: 2026-12-29. The owner chose to close the row on the results of T3, T7 and T8.
- Limits of T3, stated before the runs: a failure of the second read alone is not tested, because the fixture cannot select one of the two equal requests of a poll for every poll; the number of report lines is checked without a mutation of its own, because `temperature-diagnostics` checks the same function.

##### Implementation Plan

Plan Status: accepted
Plan Acceptance: 2026-12-29 for the cold-junction part (items 3, 5 and 7, T3, T7 and T8) with its test size; the other items were accepted on 2026-12-06 and are done.
Implementation Authorization: 2026-12-29 for the cold-junction part; the other items were authorized on 2026-12-06.
Superseded Plan Artifacts: none

1. Add an E-TC fixture: `tests/ETC.pm`, the cases `etc-connect`, `etc-sensor` and `etc-reapply-offline`, and the hash of `ETC.pm` in the run inputs of `tests/build_reconnect.pl`. Done in commit 4f9b411.
2. Array read: route the E-TC through `readTemperatureRuns()` in the poll loop of `measCompApp/src/drvMultiFunction.cpp`, which reads each run of consecutive thermocouple channels of one scale with one `ulTInArray()` call. Done in commit 250828a; verified by T1.
3. Cold junction: in each poll of an E-TC, after the temperature read, read the two values with one `ulTIn()` call each on the channels `0x80` and `0x81` in Celsius, because `ulTInArray()` rejects channel numbers of 8 and above, and publish them as `COLD_JUNCTION_VALUE` at the asyn addresses 0 and 1. Each call sends one `CMD_CJC` (0x11), whose answer holds both values, so the two calls count as one read: the first call that fails ends the read, and a failure that is not a lost connection marks both values, leaves the temperatures alone and is reported once when it starts and once when it ends through `reportColdJunctionStatus()`. A lost connection is not reported as a cold-junction failure and leaves the poll through the disconnect path, as for the TC32. The change is in `readColdJunctions()` and its caller in `measCompApp/src/drvMultiFunction.cpp`. Done in commit 62287f3; verified by T3 and T8.
4. Calibration table and dates: let `readTemperatureBankInfo()` and `setBankConfig()` serve the E-TC with one table for the unit and without a rejection frequency, and read the factory and field calibration dates; the write of the factory table is left out. Done in commit 250828a; verified by T4.
5. Records: the calibration records load from `measCompApp/Db/ETC.substitutions` with an E-TC variant of the calibration template that has no rejection frequency record (`measCompTemperatureCalibration.template`, record name `Unit`); done in commit 250828a. The cold-junction records `UnitColdJunction0` and `UnitColdJunction1` load from the same file with `measCompTemperatureCJC.template`, which gets a macro for a suffix of the record name that is empty by default, so the TC32 record names stay; done in commit 62287f3. Verified by T3, T7 and, for the TC32 names, `temperature-diagnostics`.
6. Reconnection: at each connection write the calibration table saved before the connection back to the unit through `restoreTemperatureConfig()`, then read the table and the dates again. Done in commit 250828a; verified by T5.
7. Tests and documents: the E-TC cases with their negative controls, `tests/README.md` and `docs/reconnection.md`; done for items 2, 4 and 6. For the cold junction: the case `etc-cold-junction` in `tests/test_reconnect.pl`, the loading of the two records in `loadEtc()` of `tests/reconnect_ioc.cpp`, the mutation table in `tests/README.md`, and the records in `docs/reconnection.md` and `docs/source/measCompMultiFunctionDoc.rst`; done in commit 62287f3.

##### Test Plan

| Label | Layer | Method | Environment | Expected Result |
| --- | --- | --- | --- | --- |
| T1 | Integration | Run a case on an E-TC fixture and count the temperature requests of one poll, then make one channel open and another one disabled and read their records. | Common integration environment with an E-TC fixture | With all 8 channels enabled at one scale, one temperature request per poll; the driver before the change issues one per channel. The open channel reads -9999 and stays valid, the disabled channel reads -11111 and the other channels keep their value. |
| T2 | Integration | Run the cases `etc-connect`, `etc-sensor` and `etc-reapply-offline` of `tests/test_reconnect.pl`: the 8 channels are read, the type written before the sensor of a channel was disabled and enabled again is held, and the types and the open detection of the records reach the unit at the first connection of an IOC started with the unit off. | Common integration environment with the E-TC fixture | The three cases exit 0 with every check passed; the driver without the type resend and the IOC without the reapply template fail the named checks. |
| T3 | Integration | Run the case `etc-cold-junction` on the E-TC fixture, once on the change, once on the driver before the change with the new records and test IOC, and once on each of seven mutated drivers. Checks, in this order: (1) after both records showed the default of the fixture, two different values are set and each record shows its own; (2) in the fixture traffic, the number of 0x11 requests between consecutive 0x10 requests; (3) a persistent wrong-size answer to 0x11, judged after the fixture recorded the fault and a later 0x10 request; (4) the fault ends with two new values; (5) the fixture closes the connection at a 0x11 request, judged after the port reports the loss, and then answers again. Then every case once, and the static checks of `tests/README.md` on the host and on Rocky 8. A run is repeated only when the environment left it incomplete, when a predicted failing check was wrong, or when the test bytes changed. | Common integration environment with the E-TC fixture | On the change: (1) the two values with severity 0; (2) exactly two; (3) one 0x11 request per poll, both records INVALID, the temperatures valid and the port connected, one error line; (4) the new values with severity 0 and one line for the return; (5) both records INVALID and no line `Calling TIn cold junction` for this loss, then both values with severity 0 after the reconnection. The driver before the change and the one with the values swapped fail (1); one more read in each poll fails (2); a second read after a failed first one, a failure that marks only the value whose read failed, and a failure that also marks the temperatures fail (3); an error status that a later good read does not clear fails (4); a lost connection handled as another failure fails (5). All 53 cases pass. |
| T4 | Integration | Run a case on the E-TC fixture that reads the calibration table and the two calibration dates at the first connection, sets bit 0 (open detection disabled) of the measurement byte, writes the Field state and then the Factory state through the record, and reads the byte after each write. | Common integration environment with the E-TC fixture | The records show the table and the dates that the fixture holds, bit 1 is set after the Field state with bit 0 unchanged, and after the Factory state the byte shows the result of the ULDAQ defect of the decision of 2026-12-06 (bit 1 still set, bit 0 cleared); the check on that result fails once ULDAQ is corrected. |
| T5 | Integration | Run a case on the E-TC fixture with the unit off at the IOC start, switch it on, write table 2 through the record, switch the unit off, reset the measurement byte and the types of the fixture, and switch the unit on again; read the table and date records after each connection and the byte after the second one. | Common integration environment with the E-TC fixture | The records hold the values of the fixture after both connections (the case changes both dates before the second), and bit 1 is set after the second connection; the driver without the restore or the reread fails the check. |
| T6 | Real unit | The tcmd session runs the installed code on the real E-TC: it counts the temperature requests of a poll with all channels at one scale and with one channel at another scale, and reads the calibration table and date records. | The tcmd laboratory with the real E-TC | One temperature request per poll at one scale, three with one channel at another scale; the table and the dates read without alarm. |
| T7 | Integration | After a build, expand the installed `db/ETC.substitutions` once with `msi -S` of EPICS Base, with the top directory of that build in the environment variable `MEASCOMP` (`msi` does not take it from `-M` for the template paths) and `P` and `PORT` given with `-M`, and list the cold-junction records. | Common integration environment | Exactly `UnitColdJunction0` with asyn address 0 and `UnitColdJunction1` with asyn address 1. |
| T8 | Real unit | After the lab tree holds the change, the tcmd session runs it once on the real E-TC under a packet capture, reads the two records once with `caget -g 9` and the time of the read, and compares each with the value at its position in the 0x11 answers from 1 s before to 1 s after that time: the first value for `UnitColdJunction0`, the second for `UnitColdJunction1`. | The tcmd laboratory with the real E-TC | Each record equals, as a 32-bit float, one of the values at its position in that interval and has no alarm, and the 8 temperatures have no alarm. When the ranges of the two positions overlap in that interval, the order of the two records is recorded as not shown on the real unit. The poll time is recorded and not judged. |

##### Verification Results

| Label | Observed At | Environment | Result | Evidence |
| --- | --- | --- | --- | --- |
| T1 | 2026-12-06T22:46:03Z to 23:19:55Z; rerun 2026-12-07T07:19:05Z | Common integration environment (E-TC fixture, asyn 4.46.0, ULDAQ of the site environment tree); rerun on the tree of commit f85f228 (code in commit 250828a, `drvMultiFunction.cpp` SHA-256 starting 7aab79ea) | Passed with the change; failed without it | `etc-connect` passed 8 checks with exit 0 (one temperature request with the mask `ff`; channel 0 open reads -9999 with severity 0, channel 1 disabled reads -11111, channel 2 reads 22.5); the control built from commit 875fc5b (the driver before the change) failed `E-TC channels are read with one request` with the masks `01,02,04,08,10,20,40,80`; a control that fails every channel of a request with an open thermocouple failed `E-TC open channel reads -9999 and stays valid`. The seven TC32 cases of `tests/README.md` passed on the same build (`reconnect` 38 checks, `read-error` 13, `temperature-array` 19, `temperature-diagnostics` 23, `temperature-sensor` 5, `temperature-reapply-offline` 5, `temperature-reapply-cycle` 3) |
| T2 | 2026-12-06T18:40:19Z to 18:40:31Z | Common integration environment (E-TC fixture, asyn 4.46.0, ULDAQ of the site environment tree); rerun at commit 4f9b411 built from a clean working tree | Passed with the change; failed without each of the two parts | `etc-connect` passed 5 checks, `etc-sensor` 6 and `etc-reapply-offline` 5, each with exit 0; without the block of `writeInt32()` that sends the saved type, `etc-sensor` failed `E-TC enabled channel holds the type written before`, and without the asyn record and the reapply template `etc-reapply-offline` failed `E-TC reapply types of all 8 channels reach the unit at the first connection`. The fixture answers from the ULDAQ source, so these runs show what the driver and the template send to an E-TC, not how a real E-TC answers |
| T3 | 2026-12-29T09:42Z-09:58Z | Working tree of `site` on 22fc011 with the change (`drvMultiFunction.cpp` SHA-256 starting adf850bc), whose driver, records and tests are those of commit 62287f3, copied and built in a scratch directory; EPICS Base 7.0.10, asyn 4.46.0, ULDAQ of the lab tree (uldaq-env d359f98) | Pass. `etc-cold-junction` passes its 7 checks, the five of the plan and the two that every case has: 24.25 and 33.75 in their own records; two 0x11 requests in each of 20 polls; with every 0x11 answer of a wrong size one request in each of 20 polls, both records INVALID, channel 0 at 22.5 without alarm, the port connected and one error line; 26.5 and 35.5 with one line for the return; after a connection closed at a 0x11 request both records INVALID, no cold-junction error line, and both values back after the reconnection. The driver before the change fails the first check with both records undefined. The seven copies fail at the planned check for the planned reason: the values swapped (33.75 and 24.25), three requests per poll, two requests per poll during the failure, the second record without alarm, channel 0 INVALID, both records still INVALID after the fault, and the line `Calling TIn cold junction` at the lost connection; each built source matches its mutated file. Every case: 53 cases, 1260 checks, 0 failed; 11 of them, the 9 enum and bounds cases and the 2 host name cases, first ran without the analog template or the hosts file that `tests/README.md` names, failed, and passed when run once more with them. Static checks: no error on the host and on Rocky 8 and only the expected compile warnings | Runner output and evidence file of each run |
| T4 | 2026-12-06T22:54:59Z to 22:55:22Z; rerun 2026-12-07T07:19:12Z | Common integration environment (E-TC fixture), rerun on the tree of commit f85f228 | Passed with the change; failed without the write path | `etc-calibration` passed 8 checks with exit 0: the factory date `Mon Jan  2 03:04:05 2023` and the field date `Mon Mar  4 05:06:07 2024` of the fixture, the Field state set bit 1 with the byte `03` (bit 0 set before), and the Factory state left the byte `02`, the result of the ULDAQ defect; the control with `setBankConfig()` refusing every board but the TC32 failed the Field-state check |
| T5 | 2026-12-06T22:54:59Z to 22:55:22Z; rerun 2026-12-07T07:19:22Z | Common integration environment (E-TC fixture), rerun on the tree of commit f85f228 | Passed with the change; failed without the restore | `etc-calibration-cycle` passed 7 checks with exit 0: after the fixture lost its configuration the byte was `02` again, the readback was 2 and the new dates were read; the control that never writes the saved table in `restoreTemperatureConfig()` failed `E-TC calibration table is written back after the reconnection` with the byte `00` |
| T6 | 2026-12-25 | The tcmd laboratory; measComp 2a21850 installed in the lab tree as `measComp-2a21850`, EPICS Base 7.0.10; tcmd site database with `PINI=NO` on the four setting records; the real E-TC (product 312) | Pass: command 0x10 once per poll with all channels in Celsius and three times per poll with Ti4 in Fahrenheit, about 19 polls per second; `UnitCalTable` Factory without alarm; the calibration dates read as 2022-04-05; 8 of 8 channels without alarm at a start with the unit on. The cold-junction records were not part of the run | Results reported by the tcmd session on 2026-12-25 (tcmd commit 7f72827), written here |
| T7 | 2026-12-29T09:59Z | The same working tree, built with `make` in a scratch directory with `CHECK_RELEASE=NO`; `msi` of EPICS Base 7.0.10 | Pass: `UnitColdJunction0` with asyn address 0 and `UnitColdJunction1` with asyn address 1 and no other cold-junction record | Output of `msi` |
| T8 | 2026-12-29T10:15Z | The tcmd laboratory; measComp 767d096 installed in the lab tree, ULDAQ d359f98; tcmd f15f50e with uncommitted changes that load the two records; the real E-TC; a packet capture | Pass: `UnitColdJunction0` read 27.0171871, the first value of 66 of the 76 answers from 1 s before to 1 s after the read, and `UnitColdJunction1` 27.4234371, the second value of 38 of them. The first values lay between 27.0093746 and 27.0171871 and the second between 27.4171867 and 27.4312496, so the order is shown. No alarm on both records and the 8 temperatures. Recorded, not judged: 2396 requests of 0x11 for 1198 of 0x10, no reply with a non-zero status, and `PollTimeMS` 53.427 ms on average over 562 samples (52.950 to 55.043), beside one reading of 52.54 ms with 2a21850. Type, open detection and calibration table of the unit read the same before and after | Results reported by the tcmd session on 2026-12-29, written here; recorded in tcmd d1099ec as M14, with the database change in 0c3bdd0 |

All E-TC cases `etc-connect`, `etc-sensor`, `etc-reapply-offline`, `etc-calibration` and `etc-calibration-cycle` also passed on the branch `fix-cold-start-records` at commit ee5428e on 2026-12-09 (row M1, T3).

##### Closure Evidence

- Closed on 2026-12-29 by the owner's decision. The array read, the calibration table and the calibration dates are in commit 250828a and pass T1, T4 and T5 on the fixture and T6 on the real E-TC; the two cold-junction records are in commit 62287f3 and pass T3 and T7 and, on the real E-TC, T8. `origin/site` held 62287f3 when fetched on 2026-12-29. A disabled and an open channel were also seen on the real E-TC with the array read of f95e8a3: channel 7 disabled read -11111 and with its sensor removed -9999 without INVALID, and the other 7 channels stayed without alarm (tcmd commit 06c51b0, `docs/tcmd_real_device_verification.md`).
- Limits: the factory calibration table cannot be written through ULDAQ 1.2.2 (jeonghanlee/uldaq-env#6), and a write of the Field state was not made on the real unit in this row; row M12 covers both. A failed cold-junction read and a connection lost at one were seen on the fixture only (T3). Which channels each cold-junction value belongs to is not known.
- Before the row was closed: observed 2026-12-07 by the tcmd session on the lab E-TC (product 312, 8 thermocouple channels) with measComp 1612c38 and ULDAQ 5bf26d9, which read the E-TC with one `ulTIn()` per channel (recorded in the tcmd repository, commit a136d25, `docs/tcmd_real_device_verification.md`): the reconnect records sent the type and the open detection at the first connection and the unit read them back; the unit kept the type and the open detection through a power loss of 2 minutes; a healthy `ulTIn()` call took 0.7 ms on average, the first failing call came 3.16 s after the unit stopped answering, and one reconnection attempt took 3.07 s; after an outage of 2 minutes all 8 temperatures returned to NO_ALARM 21.6 to 22.3 s after the power-on command without an IOC restart. That driver had no array read, calibration records or cold-junction records, and no sensor was removed in that session.

##### GitHub Projection

Title: none
Labels: none
GitHub Milestone: none
Observed State: none
Observed Labels: none
Observed Milestone: none
Last Compared: never

#### M4 - Thermocouple Settings Not Sent After A Sensor Change Or An Offline Start

Origin: 84122eb / M4
Identity History: none
GitHub Issue: [#16](https://github.com/jeonghanlee/measComp/issues/16)
Status: Complete

##### Summary

The write of the temperature sensor of a channel (`temperatureSensor_`) calls only `ulAISetConfig()` with `AI_CFG_CHAN_TYPE` in `MultiFunction::writeInt32()`, and the saved thermocouple type and open-detect setting are sent to the device only at a connection (`restoreTemperatureConfig()`) and by their own writes (`drvMultiFunction.cpp`, read 2026-12-04). On the real TC-32 the session that has the device wrote `AI_DISABLED` and then `AI_TC` to the sensor of channel 0 on 2026-12-04: the reading was valid again within 3 seconds, the unit then held type J on that channel until the type was written again, and an IOC restart with the unit online wrote it again. The driver therefore keeps K in its parameter and in the saved copy while the channel holds J.

The same gap exists when the IOC starts while the unit is powered off. The initialization writes of the records are rejected by asyn with "queueRequest error port not connected", so `writeInt32()` never runs for them and `savedTCType_` and `savedOpenDetect_` stay at -1; `restoreTemperatureConfig()` skips a setting that is -1, so the first connection after the unit is powered on sends no thermocouple type and no open-detect setting. A power cycle with the IOC running after the settings were written was not affected before row M7: the saved values were sent again at the reconnect. Since the merge commit 017ec97 (row M7) the driver no longer sends the type and the open-detect setting at a reconnect; the records of `measCompTemperatureInReconnect.template` send them.

##### Scope

Decide whether the driver sends the saved type and open-detect setting of a channel again after the sensor write that selects a thermocouple, and whether the type and open-detect setting of the records reach the unit at its first connection after an IOC start with the unit off, or whether the behavior is documented instead.

Out of scope: the restore of values written successfully before a connection loss, which sent them again until row M7 and, since the merge commit 017ec97, sends only the rejection frequency and the calibration table again, the numbering of the site database, which belongs to the `tcmd` repository, and the Scale, Filter and device information records (row M1).

##### Completion Criteria

- The owner decides the priority and accepts the plan, including the second remedy (the template), whose site use needs the `tcmd` session to load the asyn record in its IOC shell file and to port the record shape into its own template; the row is then moved to Not started, Deferred or retired with a dated decision, and the type read back from the unit on a real TC-32 is recorded.

##### Dependencies And Decisions

- Decision Date: 2026-12-04. The owner chose to register the observation as a backlog row and to include the case that the driver does not send the type again after the unit is powered on when the IOC had started with it off.
- Decision Date: 2026-12-05. The owner stated that the value of the record is the source of truth: when a connection is established the IOC writes the settings of the records to the unit, including when the IOC started first and the unit was powered on later, and chose to start with the sensor write (the first remedy).
- Decision Date: 2026-12-26. The owner chose to record the real-unit run of the tcmd session on 2a21850 (T3); the priority of the row is still undecided.
- Decision Date: 2026-12-28. The owner chose to close this row and issue #16 on the type read back from the real TC-32 (T4): both remedies are on `site` (8729a11 and 322bc8e, with the single-writer change 017ec97), the tcmd site database loads the reconnect records with `PINI=NO`, and the unit held the type of the records after an IOC start with the unit off and after a sensor write.

##### Implementation Plan

Plan Status: accepted
Plan Acceptance: 2026-12-05; accepted by the owner after two third-person and two second-person review passes on the working tree, with the two remedies of items 1 and 2 as written; the acceptance was recorded after both remedies were implemented.
Implementation Authorization: 2026-12-05; implement and verify the accepted plan items 1 to 3, recorded after the implementation of items 1 and 2.
Superseded Plan Artifacts: none

1. After the sensor write that selects a thermocouple (`AI_TC`) succeeds, send the saved type of that channel to the unit again and set the type parameter to it; a channel whose saved type is -1 is left alone. The open-detect setting is not sent again, because its per-channel item cannot be read on the real TC-32 and the setting belongs to a channel bank. Done in commit 8729a11; passes T1 on the fixture.
2. Make the records the source of truth at every connection without a change of the driver: the template `measCompApp/Db/measCompTemperatureInReconnect.template`, loaded once for each channel with the asyn record of the port, processes the records again when the connect state field `CNCT` of that asyn record changes to connected. The shipped template `measCompTemperatureIn.template` is not changed by it. The `tcmd` session keeps its own site template and ports the record shape. Done in commit 322bc8e; passes T2 on the fixture. Row M1 extends the same template to Scale and Filter (commit ee5428e).
3. Read the type of every channel back from the device or the fixture in the cases T1 and T2.

##### Test Plan

| Label | Layer | Method | Environment | Expected Result |
| --- | --- | --- | --- | --- |
| T1 | Integration | Write the sensor of one channel to disabled and back to a thermocouple after a type has been written, then read the type of every channel from the device or the fixture. | Common integration environment, or the real TC-32 with the session that has it | The channel holds the written type; the driver before the change returns J on that channel. |
| T2 | Integration | Start the IOC with the unit off and the type records at a type other than J, power the unit on, then read the type of every channel from the device or the fixture. | Common integration environment, or the real TC-32 with the session that has it | The unit holds the type of the records; the driver before the change leaves the type the unit already holds. |
| T3 | Real unit | The tcmd session switches the input of one channel and of all channels off and on through `TEMPERATURE_SENSOR` and reads the records and the type; it sets the open detection of the unit to Disable, powers the unit off for 2 minutes with no IOC, and starts the IOC with the unit off. | The tcmd laboratory with the real TC-32 and E-TC | The channels read -11111 while off and are valid after the enable with type K kept; the unit holds the open detection the records give after the first connection. |
| T4 | Real unit | The tcmd session sets the 32 channels of the unit to type J with no IOC, then (A) starts the site IOC with the unit off and the type records at K, powers the unit on and waits for valid temperatures, and (B) starts the IOC with the unit on, writes `TEMPERATURE_SENSOR` of channel 0 to disabled and back to thermocouple; after each it stops the IOC and reads the type of the 32 channels from the unit with `ulAIGetConfig(AI_CFG_CHAN_TC_TYPE)`. | Real TC-32 with the tcmd session, measComp 2a21850 | The unit holds type K on all 32 channels after A and after B. |

##### Verification Results

| Label | Observed At | Environment | Result | Evidence |
| --- | --- | --- | --- | --- |
| T1 | 2026-12-05 | Common integration environment (TC32 fixture, ULDAQ 5bf26d9), commit 8729a11 with a clean working tree | Passed with the change; failed without it | `--case temperature-sensor`: with the change all five checks passed and channel 0 held type K (2) after the enable; the IOC built from HEAD 207c45b failed the check "enabled channel holds the type written before" with type J (1) on channel 0 |
| T2 | 2026-12-05 | Common integration environment (TC32 fixture, ULDAQ 5bf26d9, asyn 4.46.0); rerun on commit 322bc8e with a clean working tree | Passed with the template; failed without it | `--case temperature-reapply-offline` and `--case temperature-reapply-cycle`: started with the unit off and the 32 type records at the states 0 to 7 and the open detection records at Enable, each channel held the type of its record and bank 0 the open detection after the unit was switched on, with bank 32 and the channels 32 to 63 unchanged; after a power cycle with the IOC running the same values were restored and none of 33 type writes disagreed with the records; without the template records the offline case left type J on all 64 channels; the cases temperature-sensor, reconnect, temperature-diagnostics and temperature-array also passed at commit 322bc8e |
| T3 | 2026-12-25 | The tcmd laboratory; measComp 2a21850 installed in the lab tree as `measComp-2a21850`, EPICS Base 7.0.10; tcmd site database with `PINI=NO` on the four setting records | Pass on both units: -11111 with LOLO MAJOR while the input was off, valid 1 to 2 s after the enable, type K kept, no driver line; the E-TC kept open detection Disable through the power-off with no IOC, and the IOC started with the unit off wrote Enable back at the first connection. The report does not state how the type was read back | Results reported by the tcmd session on 2026-12-25 (tcmd commit 7f72827), written here |
| T4 | 2026-12-26T10:15Z-10:19Z | Real TC-32 with the tcmd session (tcmd 3b97555, clean tree), measComp 2a21850 installed in the lab tree, site database with `PINI=NO` on the four setting records and the reconnect records, a new empty autosave directory; read-back with the IOC stopped and no other client | Pass. Before: the unit read 32 x J after it was set with 0.2 s between channels. A: IOC started with the unit off (`CNCT` 0, 32 channels INVALID), unit powered on, `CNCT` 1 and 32 channels without alarm 24 s later; read-back 32 x K. B: with the unit on, channel 0 read -11111 with MAJOR while disabled and was valid 10 s after the write back to thermocouple; read-back 32 x K, channel 0 included | Results reported by the tcmd session on 2026-12-26, written here |

Both cases also passed on the branch `fix-cold-start-records` at commit ee5428e on 2026-12-09 (row M1, T3).

##### Closure Evidence

- Observed 2026-12-04 by the session that has the device (tcmd repository, commit 543f4cd, `docs/tcmd_real_device_verification.md`), with measComp 1612c38 and ULDAQ 5bf26d9: after the sensor of channel 0 was written to `AI_DISABLED` the channel read -11111 with a LOLO MAJOR alarm within 2 seconds and the other 31 channels were unchanged; after the write of `AI_TC` a valid reading returned within 3 seconds, and the unit held type J on that channel until the thermocouple type was written again. In the section "IOC started before the unit" the initialization writes of OpenTCDetect, Scale, TCType and Filter on 32 channels were all rejected with "port not connected" and the 128 records kept their loaded values with INVALID severity; an IOC restart wrote them. That `savedTCType_` and `savedOpenDetect_` stay at -1 follows from the source and was not measured.
- Reported 2026-12-05 by the same session, with 1612c38 and ULDAQ 5bf26d9, by a direct read with `ulAIGetConfig(AI_CFG_CHAN_TC_TYPE)` after the IOC was stopped: all 32 channels written disabled then thermocouple read 32 x J while the 32 records still showed "Type K"; a write of "Type K" to the 32 records gave 32 x K; a power cycle with the IOC running sent 32 type write frames at the reconnect and the unit had kept its type across the power-off. Not observed: whether a type reached the unit at the first connection after an offline start on a real TC-32, a disable and enable followed by a power cycle, and the open-detect setting per channel (the per-channel item returns err=24 on that unit).
- Reported 2026-12-07 by the tcmd session on the real E-TC: the reconnect records sent the type and the open detection at the first connection and the unit read them back (see row M3).
- Answered 2026-12-05 by the `tcmd` session: its site database loads its own copy `tcmdApp/Db/measCompTemperatureIn-alsu.template`, so a change of the shipped template reaches the site only when `tcmd` ports it; the type record is restored by autosave before PINI, so a re-process sends the restored value; `OpenTCDetect` has no autosave and a helper record writes Enable once at start; the re-process must send the current value of the record and must not re-read the driver. Answered 2026-12-05 by the EPICS-env session: the commit must be pushed before the pin can take it, and the module check of that repository runs a fixed table of cases that holds a new case only after a line is added there.
- Issue: the owner delegated the issue operations on 2026-12-04 and issue #16 was created from a body that states the two cases, the cause and three acceptance criteria. The read-back shows state OPEN, label bug, assignee jeonghanlee and no milestone.
- Closed on 2026-12-28 by the owner's decision: both remedies are on `site` (8729a11, 322bc8e, with ee5428e and 017ec97), the fixture cases pass (T1, T2), and the type read back from the real TC-32 equals the records after a sensor write and after an IOC start with the unit off (T4), with the recovery from a power-off in row M7 / T4. Issue #16 was closed on 2026-12-28T21:35:10Z (completed) by the owner's issue delegation, with its body brought to the shipped change and a comment that gives the three real-unit results; observed CLOSED on 2026-12-28T21:35Z.

##### GitHub Projection

Title: Send thermocouple settings to the unit
Labels: bug
GitHub Milestone: none
Observed State: CLOSED
Observed Labels: bug
Observed Milestone: none
Last Compared: 2026-12-28T21:35Z

#### M5 - Long Power-Off Of The TC-32 On Hardware

Origin: 84122eb / M5
Identity History: none
GitHub Issue: none
Status: Complete

##### Summary

The real-unit run of 2026-12-04 held the cable out for 2 hours 27 minutes with the unit powered, and three power cycles, but did not leave the unit powered off for hours (recorded under row M1 of `docs/milestone-9c39e49.md` at commit 84122eb). A powered-off unit may answer the connection differently from a unit that is powered with the cable out, so the attempt duration, the retry interval and the 60-second cap are known only for the cases that ran.

##### Scope

Decide whether to observe a power-off of the TC-32 of several hours with the IOC running, and record the attempt durations, the retry intervals, the process size and the recovery.

Out of scope: the second port, which needs a second device, and the fixture.

##### Completion Criteria

- A power-off of the TC-32 of several hours with the IOC running is observed, with the retry intervals, the process size and the recovery recorded, or the owner records with a dated decision that it need not.

##### Dependencies And Decisions

- Decision Date: 2026-12-04. The owner chose to register this observation as a backlog row with the priority undecided.
- Decision Date: 2026-12-26. The owner chose to record the 3-hour outages that the tcmd session ran with the IOC running (T1); the row stays Open until the owner decides it.
- Decision Date: 2026-12-29. The owner chose to close the row on T1 and to state the observed behavior in `docs/reconnection.md`. The memory growth of T1, which the expected result excludes, and the 60-second cap, which was not reached, are kept as limits and need no further run.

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
| T1 | 2026-12-24 and 2026-12-25 | The tcmd laboratory with the real TC-32 and E-TC, IOC running; measComp 1f3d7ad (2026-12-24) and 2a21850 installed in the lab tree (2026-12-25), EPICS Base 7.0.10 | On 1f3d7ad: two 3-hour outages of the TC-32, all 32 channels back without a restart, resident size flat within about 0.3 MB, retry gaps 30.2 to 32.5 s after the third failure. On 2a21850: one 3-hour outage of each unit at the same time, 1 err=7 and 347 err=98 lines each, retry gaps 30.2 to 32.5 s after the third failure, recovery without a restart, memory 26624 to 26716 kB (TC-32) and 20960 to 21172 kB (E-TC), the kind of memory not stated in the report. The 60-second cap was not reached. The expectation "no growth of the process" is not met as written: the reported memory grew by 92 kB and 212 kB over the outage | Results reported by the tcmd session on 2026-12-24 (through the office EPICS-env session) and on 2026-12-25 (tcmd commit 7f72827), written here |

##### Closure Evidence

- Closed on 2026-12-29 by the owner's decision. In three 3-hour power-offs of the TC-32 and one of the E-TC with the IOC running, every channel returned without a restart, and the attempts from the third failure on were 30.2 to 32.5 s apart (T1). This is ten times an attempt of about 3 seconds, as `docs/reconnection.md` describes for a silent device, so a unit that is powered off behaves as one that stops answering.
- Limits: the 60-second cap was not reached, because no attempt lasted longer than 6 seconds. The reported memory grew by 92 kB (TC-32) and 212 kB (E-TC) over 3 hours on 2026-12-25; whether the outage caused it is not known. For comparison, an IOC without an outage grew by 160 kB in its first 2 hours and by 4 kB in the next 22 (row M9, Closure Evidence).
- Before T1 the longest outage, 2 hours 27 minutes on 2026-12-04, had kept the unit powered.

##### GitHub Projection

Title: none
Labels: none
GitHub Milestone: none
Observed State: none
Observed Labels: none
Observed Milestone: none
Last Compared: never

#### M8 - Support Library Records Its ULDAQ Dependency

Origin: 84122eb / M8
Identity History: none
GitHub Issue: none
Status: Complete

##### Summary

The support library `libmeasComp.so` calls ULDAQ (47 symbols), but the upstream `measCompApp/src/Makefile` links uldaq only into the application (`measCompApp_LIBS_Linux` with `ULDAQ_DIR`, `measCompApp_SYS_LIBS_Linux` without it), so a library built from the plain upstream Makefile has no `libuldaq.so.1` entry in its needed libraries. The tcmd session observed this on 2026-12-09 in a scratch build of the branch `fix-cold-start-records`; the library installed in the lab tree has the entry. The EPICS-env build adds it through its generated, git-ignored `configure/CONFIG_SITE.local` (`measComp_LIBS_Linux += uldaq`, `configure/RULES_MODS_CONFIG` line 303 of the EPICS-env repository), so the dependency lives in a file of that repository and not in the library's own build. A consumer that links only measComp, and does not link uldaq itself, depends on that entry to load the library.

##### Scope

Make the support library name uldaq in its own link, in the `ULDAQ_DIR` split that the application uses.

Out of scope: the application link, the Windows build, and the EPICS-env configuration, whose line that session removes when its pin moves.

##### Completion Criteria

- The library built from the upstream Makefile lists `libuldaq.so.1` as needed when `ULDAQ_DIR` is defined and when it is not, and the application still links.
- The owner decides when the branch `fix-uldaq-needed` is merged into `site`; merged on 2026-12-10, so this criterion is met.

##### Dependencies And Decisions

- Decision Date: 2026-12-09. The owner chose option A, that the upstream Makefile carries the entry in the library, after the EPICS-env session gave its view (it prefers A, its owner decided nothing), and directed that it be prepared on a branch. The EPICS-env session removes its own line when its pin moves to a merged head.
- Decision Date: 2026-12-10. The owner merged the branch `fix-uldaq-needed` into `site`.

##### Implementation Plan

Plan Status: draft
Plan Acceptance: none
Implementation Authorization: 2026-12-09, the owner directed the preparation on a branch; no other authorization
Superseded Plan Artifacts: none

1. Add the two-form link to `measCompApp/src/Makefile` after the library libraries; made on the branch `fix-uldaq-needed` as commit 484d00d (from origin/site at bda4ac8).
2. The owner decides when the branch is merged into `site`, done by merge commit 8963799 on 2026-12-10; the merged head was sent on 2026-12-10 to the EPICS-env session of the office host, with no confirmation of receipt, and is still to be sent to the lab EPICS-env session, which removes its line when it moves its pin.

##### Test Plan

| Label | Layer | Method | Environment | Expected Result |
| --- | --- | --- | --- | --- |
| T1 | Build | Build the repository with `make` four times: with the change and `ULDAQ_DIR` defined, with the change and `ULDAQ_DIR` undefined (system library form with the library directory given to the linker), with the change and the EPICS-env line added, and without the change; read the needed libraries of `libmeasComp.so` with `readelf -d`. | The lab EPICS tree (Base 7.0.10, asyn 4.46.0, ULDAQ 1.2.2) with a scratch copy of the repository for each build | One `libuldaq.so.1` entry with the change in all three forms, none without it, and the application links in each build. |
| T2 | Build | Build the merged head of `site` with `make` with `ULDAQ_DIR` defined and read the needed libraries of `libmeasComp.so`. | The lab EPICS tree with a scratch copy of the merged head | One `libuldaq.so.1` entry, and the application links. |

##### Verification Results

| Label | Observed At | Environment | Result | Evidence |
| --- | --- | --- | --- | --- |
| T1 | 2026-12-10T02:59Z to 03:00Z | Debian 13; lab EPICS tree (Base 7.0.10, asyn 4.46.0, ULDAQ 1.2.2); scratch copies of origin/site at bda4ac8 with the change | Pass: the library has 1 `libuldaq.so.1` entry with `ULDAQ_DIR` defined, 1 with it undefined, and 1 with the EPICS-env line added (the link line then carries `-luldaq` twice, accepted by the linker with no warning), and 0 without the change; each build and the application link succeeded | `work/tmp/wt-uldaq`, `base-src`, `sys-src`, `dup-src` and the patch `work/tmp/uldaq-needed.patch` (git-ignored scratch) |
| T2 | 2026-12-10T19:40Z | Debian 13; lab EPICS tree (Base 7.0.10, asyn 4.46.0, ULDAQ 1.2.2); scratch copy of 8963799 | Pass: the build succeeds and the library has 1 `libuldaq.so.1` entry. Only the `ULDAQ_DIR`-defined form was built at the merged head | `work/tmp/merged-make` and `work/tmp/merged-make.out` (git-ignored scratch) |

##### Closure Evidence

- Closed on 2026-12-10: the owner merged commit 484d00d into `site` as 8963799 and T2 passes. The `ULDAQ_DIR`-undefined form was checked on the branch only (T1). The duplicate entry of the EPICS-env line was checked in one build on one host, not in the EPICS-env tree.

##### GitHub Projection

Title: none
Labels: none
GitHub Milestone: none
Observed State: none
Observed Labels: none
Observed Milestone: none
Last Compared: never

#### M13 - One Open Detection Setting Shown By Many Records

Origin: 84122eb / M13
Identity History: none
GitHub Issue: none
Status: Deferred

##### Summary

A network TC-32 holds one open thermocouple detection setting for each bank of 32 channels and an E-TC one for its 8 channels (seen on both real units by the tcmd session), but every channel has an `OpenTCDetect` record that shows the value written to itself last. After "Disable" is written to one channel the unit disables the detection for the whole bank while the other records still show "Enable". At each connection the reconnect records send all 32 values one after another, so different values in the database leave the one written last.

##### Scope

Let the records of the open detection show what the unit holds, on a network TC-32 and an E-TC.

Out of scope: USB boards, which can have a setting for each channel; the site templates of the tcmd repository.

##### Completion Criteria

- After a write to any open detection record, and after each connection, every open detection record of the bank shows the value that the unit holds, shown by fixture cases and on the real units, and the value of the database still reaches a unit that is switched on after the IOC start.

##### Dependencies And Decisions

- Decision Date: 2026-12-30 (2026-12-29 PST). The owner chose to keep the channel records and to let them follow the setting of the bank, with a record for the bank (`Bank0OpenTCDetect`) and the unit (`UnitOpenTCDetect`), and accepted a plan. The change was written and passed its two fixture cases (T1); the run of every case and the runs on the real units were not made.
- Decision Date: 2026-12-30 (2026-12-29 PST). The owner deferred the row with its limits recorded, after the tests showed that the way chosen can leave a record that differs from the unit. No condition or date for resuming was set.
- Finding of the trial: the channel records followed the driver through `info(asyn:READBACK, "1")`. When asyn 4.46.0 has a new value for such an output record and the record starts its own write before that value is processed, `outputCallbackCallback()` of `devAsynInt32.c` drops the new value but has already copied it over the value to be written, so the unit receives the new value and the record keeps showing its own. In the run of the mutation `open-detect-unit-to-channels` (T1), a driver that also published the setting read from the unit to the channels, asyn printed its warning for all 32 records, the unit received Disable 32 times and the records showed Enable. With equal values in all records of a bank the replaced value is the same and nothing goes wrong: the two cases of the change ran without that warning. It can happen when the channels hold different values at a connection, or when two clients write opposite values at almost the same time.
- Also found: ULDAQ does not report a refused write of the open detection (jeonghanlee/uldaq-env#8), so a driver that shares a written value with other records has to read the setting back first.
- Rules for any way that lets records follow the driver: the parameter takes a written value only after the write succeeded, because a value set before a failed write comes back to the record through asyn and clears its alarm (read in the asyn and driver source, not run); and the value read from the unit at a connection goes to the bank record only, because in the channel records it replaces the value of the database before that is sent (seen in the same run).
- The trial is kept in `docs/deferred/open-detect-bank.patch`: the driver, the templates and the cases `temperature-open-detect-bank` and `etc-open-detect-bank`. It applies to commit 774f1a4 with `git apply`. `docs/deferred/open-detect-bank-mutations.json` holds the seven mutations with their expected failures, in the form that `build-mutants.py` of the test-framework skill reads. Remove both files when the row is finished or retired.
- Ways to go on, none chosen: (A, recommended) let one record for each bank write the setting at a start and a connection, with the channel records only following it, which removes the different values at a connection and lowers the writes from 32 to 1, but moves the value of the database from the channel records to the bank record; (B) have the defect corrected in asyn, after a check whether a later version has it; (C) let the driver send the value of the unit to the written record again after each write. After A alone two opposite writes at almost the same time can still leave one channel record wrong.
- Limits that stay while the row is deferred: a channel record can show a value that the unit does not hold. The owner of a database gives all channels of a bank the same value (`docs/reconnection.md`).

##### Implementation Plan

Plan Status: draft
Plan Acceptance: none for a way to go on; the plan accepted on 2026-12-30 (2026-12-29 PST) is superseded by the finding above
Implementation Authorization: none
Superseded Plan Artifacts: none

1. Choose among A, B and C, or another way, before a new plan is written; for A, the driver part of `docs/deferred/open-detect-bank.patch` can be used, and the writes at a start and a connection change.

##### Test Plan

| Label | Layer | Method | Environment | Expected Result |
| --- | --- | --- | --- | --- |
| T1 | Integration | Run the two cases of the trial once on it, once on the driver before it, and the case that each of the seven mutations names once on its driver. | Common integration environment with the TC32 and E-TC fixtures | The trial passes; every other driver fails at the planned check. |
| T2 | Integration | For the way that is chosen: give the channel records of a bank different values, connect, and compare every open detection record with the unit. | Common integration environment with the TC32 fixture | All records show the value of the unit. |

##### Verification Results

| Label | Observed At | Environment | Result | Evidence |
| --- | --- | --- | --- | --- |
| T1 | 2026-12-30T02:02Z-02:03Z (2026-12-29 18:02-18:03 PST) | Commit 774f1a4 with the trial; EPICS Base 7.0.10, asyn 4.46.0, uldaq-env 1.2.2-4 | Pass for the trial: the database value reached a TC-32 switched on later, a write to one channel and a write to the bank each changed all 33 records, a write refused with frame status 3 left an alarm on the written record only, and the bank record showed an alarm during a loss; on an E-TC the writes at the IOC start reached the unit record, and that record alone showed a setting changed during a loss. The driver before it and the seven mutated drivers failed at the planned checks. The first mutation also showed the asyn finding above, which the checks of the trial do not cover | `docs/deferred/open-detect-bank.patch` and `docs/deferred/open-detect-bank-mutations.json` |
| T2 | Not run | Common integration environment | Pending | none |

##### Closure Evidence

- Not closed.

##### GitHub Projection

Title: none
Labels: none
GitHub Milestone: none
Observed State: none
Observed Labels: none
Observed Milestone: none
Last Compared: never

## History

| Reset Date | Prior State Commit |
| --- | --- |
| 2026-12-09 | 84122eb8b0e9406a5c8f1fed908345c98b0455ed |
