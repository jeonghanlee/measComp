# Work Register

Release line: site (unversioned)
Milestone index: b9dd599
Canonical path: `docs/milestone-b9dd599.md`
Canonical branch or ref: site
Git upstream: origin/site
Remote tracker: none; no issue of jeonghanlee/measComp is open (observed 2026-12-30; recheck with `gh issue list -R jeonghanlee/measComp`)

Next session entry point: `docs/milestone-b9dd599.md`, Backlog row M1, which is Deferred and the only work left: ask the owner for the next work, and when M1 is resumed, first let the owner choose one of the ways in its Dependencies And Decisions.

## Scope

This document tracks the unfinished work of the independently maintained `site` branch of measComp. It owns scope, plans, tests, verification results and closure evidence; GitHub retains only live issue state.

The common integration environment is Linux with the real measComp driver, EPICS Base 7.0.10, asyn 4.46.0 and ULDAQ 1.2.2 of the uldaq-env tag 1.2.2-4. Extend the shipped tests, which `tests/README.md` describes, and use the external device fixtures `tests/TC32.pm`, `tests/ETC.pm` and `tests/E1608.pm` without replacing internal driver, asyn or ULDAQ functions. Record the source commit, the dependency identities, the assertions and the native IOC exit status of each executed check. A check that reproduces a defect must fail for the intended assertion on the affected baseline and pass on the fixed code; setup and build failures do not establish a regression.

**Out of scope:** changes to the ULDAQ library, which jeonghanlee/uldaq-env tracks; deployment; a general qualification of Windows, USB boards or hardware power cycling; the site databases of the tcmd repository. Changes to `docs/reconnection.md` and `tests/README.md` belong to the affected work unit when behavior or test invocation changes.

## Milestone

### Work

| ID | Work unit | Type | Status | Ready | Deps | Done when / Evidence |
| --- | --- | --- | --- | --- | --- | --- |

Current status: no row.

### Decisions

| ID | Decision | Decision Date |
| --- | --- | --- |
| D1 | Changes are made on `site` without a separate branch | 2026-12-28 |
| D2 | The fork has its own tags, named by the upstream version and a serial number, such as 4.4-2; the tag message names the uldaq-env tag that the commit requires, and both names are sent to the lab and the office EPICS-env sessions, which install them together. When the next tag, 4.4-3, is made is not decided; the driver change 0bd4151, which 4.4-2 does not contain, waits for it | 2026-12-29 |

### Milestone Details

No row.

## Backlog

Backlog rows are unassigned, use the same schema, and are excluded from the release tally. M1 is Deferred.

### Work

| ID | Work unit | Type | Status | Ready | Deps | Done when / Evidence |
| --- | --- | --- | --- | --- | --- | --- |
| M1 | One open detection setting shown by many records | Carry-forward | Deferred | No | | Every open detection record of a bank shows the value that the TC-32 or the E-TC holds after a write and after a connection, while the database value still reaches a unit switched on later; deferred by the owner on 2026-12-30 (2026-12-29 PST), after a trial showed that records that follow the driver through asyn can differ from the unit when their values differ; [detail](#m1---one-open-detection-setting-shown-by-many-records) |

### Backlog Details

#### M1 - One Open Detection Setting Shown By Many Records

Origin: b9dd599 / M1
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
- Also found: ULDAQ, also as patched in uldaq-env 1.2.2-4, does not report a refused write of the open detection. jeonghanlee/uldaq-env#8, which lists such writes, was closed as not planned on 2026-12-30 (2026-12-29 PST) because no unit has been seen to refuse one, and not because the library changed. So a driver that shares a written value with other records has to read the setting back first.
- Rules for any way that lets records follow the driver: the parameter takes a written value only after the write succeeded, because a value set before a failed write comes back to the record through asyn and clears its alarm (read in the asyn and driver source, not run); and the value read from the unit at a connection goes to the bank record only, because in the channel records it replaces the value of the database before that is sent (seen in the same run).
- The trial is kept in `docs/deferred/open-detect-bank.patch`: the driver, the templates and the cases `temperature-open-detect-bank` and `etc-open-detect-bank`. It applies to commit 774f1a4 with `git apply`. `docs/deferred/open-detect-bank-mutations.json` holds the seven mutations, each with its case and its expected failure, in the form that `build-mutants.py` of the test-framework skill reads. Remove both files when the row is finished or retired.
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
| 2026-12-30 (2026-12-29 PST) | b9dd5990d8b45193c0a44c9aca039598151de55c |
