# MultiFunction reconnection

`MultiFunctionConfig` creates its parameters and poller even when the device is
offline. The port remains disconnected until the vendor library establishes a
physical connection. The poller retries at most once every five seconds while
the port is enabled and auto-connect is enabled. A vendor call can extend this
interval by its own timeout. After three consecutive failed attempts the
interval grows to ten times the duration of the last failed attempt, at most
60 seconds, and a successful connection restores the five-second interval;
see "Silent devices" below.

The driver uses the vendor library directly. `drvAsynIPPortConfigure` and its
`asynOption` settings do not control this connection. Use the port-level asyn
controls after `MultiFunctionConfig`, replacing `DAQ` with the configured port:

```text
asynAutoConnect("DAQ", -1, 1)
asynEnable("DAQ", -1, 1)
asynSetTraceMask("DAQ", -1, 1)
```

Setting auto-connect to zero prevents automatic reconnection. Disabling the port
also stops polling after any current poll completes. Enabling auto-connect and
the port resumes retries and the retry interval returns to five seconds. Use
the address -1 of the port: the same commands with a device address such as 0
act on that address and do not restart the interval. The trace mask above keeps
error messages enabled.

On a transport failure, the driver closes the vendor connection, notifies asyn
of disconnection, and sends error callbacks. Input records using I/O Intr retain
their last valid values with INVALID severity; `PollTimeMS` of `measCompDevice.template`
does the same, and shows a new poll duration without alarm after the first poll of a
connection. Successful reads after reconnect
clear their input errors. `LAST_ERROR_MESSAGE` records the most recent error and
is cleared on connection or polling recovery. It is diagnostic text, not a
replacement for each input record's alarm status.

Digital output and direction writes apply the same transport-error handling
before returning, without waiting for another poll. A multi-bit operation stops
on its first vendor error; later bit writes cannot overwrite that result.
Earlier successful bit writes are not rolled back. Non-transport errors return
an error without disconnecting an otherwise healthy device.

The driver does not write the thermocouple type or the open detection at a
connection; the records of `measCompTemperatureInReconnect.template`, described
below, write the values they hold. Thermocouple-type readback changes only after
a successful write, and a failed write retains the previous cache value. A network TC-32
refuses a type write that follows another one too closely (a reply with frame status 3,
observed with 32 writes in under 0.2 s); the patched ULDAQ library reports the refusal as
`ERR_DEV_NOT_READY`, and the driver then waits 50 ms and sends the write again, at most four
more times. A write that is still refused fails: the record goes to alarm, the unit and the
readback keep the previous type, and the port stays connected. The writes of the
channel type (`TEMPERATURE_SENSOR` and the analog input type) are sent again in the same way;
when such a write is still refused the record goes to alarm and the port stays connected, but
its readback already holds the written value, because only the thermocouple type, the
rejection frequency and the calibration table keep their previous readback on a failed write. The
driver keeps the process-wide vendor lock while it waits, so a write refused at every attempt
holds the poll of this port and the vendor calls of every other port of the IOC for about
0.2 s, and such writes in a row add up; `PollTimeMS` shows the longer poll. TC32
open detection is stored per 32-channel bank, and an E-TC has one setting for its
8 channels, so the last write to any channel in a bank determines that bank's
value. The `OpenTCDetect` records of the other channels do not follow it: each
shows the value written to itself last, so after a write to one channel the
others can show a value that the device does not hold. Give all channels of a
bank the same value, and change all of them together. When a channel is set back
to a thermocouple input, the driver sends the last type written to it with success again, because
ULDAQ then sets the type of the channel to J. The rejection frequency and the
calibration table written with success are written again by the driver at each
connection. Temperature scale and filter remain in the driver's parameter cache.
Writes attempted while disconnected are rejected, not queued for later replay.
The driver holds no thermocouple type and no open detection before the first write, so the start
read of asyn device support fails for those parameters and the records `TCType` and `OpenTCDetect`
keep the value the database gives them, whether the device is connected at the IOC start or not; the
PINI write, or with the reconnect records their write at the start, sends it to a connected device, and
only the reconnect records send it to a device that connects later.
If the IOC starts offline, reapply its output configuration after connection;
failed startup PINI writes are not automatically replayed by the driver. For the thermocouple type,
open detection, scale and filter of a network TC32, `measCompTemperatureInReconnect.template`, loaded once
for each channel with the asyn record of the port, processes the records `TCType`, `OpenTCDetect`,
`Scale` and `Filter` again at every connection, so the values of those records reach the driver and the
device after an IOC start with the device off; the records write the value they hold. They also run
once at the IOC start when the port is connected, so they are the only writer of the four records:
load `measCompTemperatureIn.template` with the macro `PINI=NO` for every channel that loads the
reconnect template. With the default `PINI=YES` each of the four records is written twice at a start
with the device on. The record
`PollSleepMS` of a port is processed again at every connection by `measCompDeviceReconnect.template`,
loaded once for each port with the same asyn record. The open
detection belongs to a bank, so the channels of a bank must hold the same value. The macros and the
load order are described in the header of the template and in the thermocouple settings paragraph of
the user documentation. A site record that follows the value of `Scale` through a
channel-process link (`CP` or `CPP`), as a site database that converts limits with the
scale does, sees `Scale` go from INVALID to NO_ALARM at the first connection of an IOC
started with the device off when `measCompTemperatureIn.template` is loaded with the
default `PINI=YES`, because the failed PINI write leaves `Scale` INVALID, and a
conversion that disables its record on an alarm change disables it for a few seconds at
that connection. With `PINI=NO`, as the reconnect template requires, `Scale` and `Filter`
are not processed before the first connection and show no alarm. The shipped templates
have no such link, and a recovery after a loss does not show it, because `Scale` is
already without alarm then. Waveform acquisition
and generation are marked stopped; output commands are not automatically replayed.

## Analog enum initialization

After a successful connection, the poller publishes model-specific enum labels,
values and severities to every registered driver address. Publication waits until
IOC record initialization is complete, because asyn ignores enum callbacks while
`interruptAccept` is zero. Reconnection publishes the enums again.

The analog-input, voltage-input and analog-output templates define an initial
`Unavailable` state for their dynamic mbbo enums. This makes Base initialize
`SDEF=1` even when the device is offline. The model-specific enum replaces that
initial label after connection, and selecting an item then writes its numeric
enum value instead of its menu index. Custom mbbo templates using these dynamic
enums also need a nonempty initial state label with asyn 4.45.

Enum updates do not process output records or replay failed startup writes.
Reapply configuration after an offline start as described above. ADC conversion
coefficients are separate from enum metadata and selection conversion.

## Analog conversion bounds

`measCompAnalogIn.template` uses this repository's `measCompInt32Average`
device support. It delegates sample averaging and I/O interrupt handling to
asyn 4.45's `asynInt32Average`, and obtains ADC bounds separately through the
public asynInt32 interface. A successful query with `high > low` confirms the
bounds for the configured device's lifetime.

If startup is offline, record processing retries the bounds query. LINEAR
conversion remains INVALID until bounds are confirmed and a valid sample is
available. Confirming bounds alone does not validate an input. Before conversion,
the support calculates `ESLO=(EGUF-EGUL)/(high-low)` and
`EOFF=(high*EGUL-low*EGUF)/(high-low)`. Changing `EGUF` or `EGUL` recalculates
these coefficients; manual SLOPE coefficients remain under user control.

Periodic and Passive records use asyn's accumulated-sample average; I/O Intr
records retain its `SVAL` sample-count behavior. Missing samples and transport
errors retain invalid input alarms. The floating-point temperature and voltage
templates do not use this raw ADC conversion support.

Rebuild the IOC with `measCompSupport.dbd`, which includes `devMeasComp.dbd`,
and the asyn device support definitions. Custom raw analog templates need
`DTYP="measCompInt32Average"` with the existing `@asyn` input link to obtain
this behavior. After an offline start, apply the input Range and Type settings
through their records once enums are available; failed PINI writes are not
replayed by bounds recovery.

## MAC device rediscovery

A device selected by MAC address is looked up in the inventory built by the
startup broadcast discovery. When the MAC is not in the inventory, for example
because the device was powered off at startup, the connection attempt refreshes
the inventory with one new broadcast and searches again. The poller's connect
retry, at most once every five seconds per port for the first three failed
attempts and spaced by their duration afterwards, drives the attempts. The
refresh itself runs at most once every four seconds for the whole IOC, so
several ports waiting for absent devices share one broadcast. The interval is
shorter than the retry because a retry starts before it waits for the vendor
call lock; an equal interval would skip every second refresh under contention.
The auto-connect and port-enable settings apply as for any reconnection; while
either is off no discovery takes place.

A refresh queries Ethernet devices only and appends the devices whose MAC is
not yet in the inventory. Existing entries and the vendor device objects of
connected ports are never touched, so their handles stay valid. A broadcast
query waits 250 ms for each non-loopback IPv4 interface, and the vendor calls
of the other ports wait for the same time. Devices selected by IP address or a
resolvable host name use their own lookup and do not trigger a refresh; a name
that cannot be resolved is treated like a MAC address and triggers the same
bounded refresh. USB serial numbers never trigger one. MAC addresses and
serial numbers are matched without regard to case. A refresh whose vendor
query fails is reported once, and once more when the query succeeds again,
so a persistent failure does not flood the log. The refresh belongs to
the shared lookup, but a driver that calls it only once at construction, such
as `USBCTR`, does not retry: a MAC that is absent at that call is found only
if the single refresh allowed at that moment sees it. A known device that
later changes its IP address is not tracked; reconnection uses the last
discovery information. The Windows build uses the same logic and is not
verified.

## Discovery endpoint identity

A device selected by IP address or host name is looked up in the inventory by
its resolved IP address and its discovery port together. Two devices at one IP
address on different discovery ports therefore keep separate entries and
separate connections; before this identity, the second one reused the first
one's entry and reported its values. Entries found by broadcast discovery
carry the default discovery port, 54211, so a device found at startup matches a
later selector that names its address with or without that port. A host name
is resolved before the lookup, so it is equivalent to the address it resolves
to. When a direct query returns a device whose MAC is already in the
inventory, that entry is reused rather than duplicated. A selector that names
the wrong discovery port for a device does not find it; the query times out
and the port retries as for an absent device.

## Silent devices

Every vendor call of the IOC runs under one process-wide lock. ULDAQ protects
each network device's own sockets, but its registry of created devices, which
every call reads and device creation and release modify, has no lock, so calls
on different devices cannot safely run in parallel.
A network device that stops answering without closing its connection, as one
that loses power does, makes each connection attempt wait for the vendor
library's timeouts, about three seconds, and all other ports of the IOC wait
for the lock in the meantime. With a five-second retry the healthy ports were
blocked for about 30 percent of the time in steady state, and for about half of
it in the first 20 seconds after the device went silent.

The first three consecutive failed attempts of a port keep the five-second
interval, so an outage of a few seconds recovers as quickly as before. From
the third failure on, the next attempt waits ten times as long as the failed
attempt took, at least five and at most 60 seconds; a device whose attempts
time out after three seconds is then retried every 30 seconds and holds the
lock about a tenth of the time. A real TC-32 and a real E-TC, powered off for
three hours with the IOC running, were retried every 30 to 33 seconds, and all
their channels returned after the power-on without an IOC restart. A device
that answers again is connected at its next attempt, so it can take up to that
interval to reappear. Disabling and enabling the port, or turning
auto-connect off and on, starts the interval over, so an operator who has
restored a device can ask for a prompt retry.
The poller reads these settings every 0.1 seconds but not during a connection
attempt, so keep the port disabled until an attempt in progress has ended,
a few seconds; a shorter change can go unnoticed and leave the spaced
interval in place.

The spacing reduces how often a silent device blocks the other ports; it does
not remove the blocking. These limits remain:

- Each attempt to a silent device still stops every other port for the
  vendor's connection timeout, about three seconds. From `uldaq-env`
  commit 0d9b592 the ULDAQ patch can set the connection and command timeouts
  of a network device (`DEV_CFG_NET_CONNECT_TIMEOUT` and
  `DEV_CFG_NET_COMMAND_TIMEOUT`, default 3000 ms), but the driver does not set
  them, so the defaults apply.
- The read in progress when a device goes silent waits for one command
  timeout, and the first three attempts of an outage, about 15 seconds, keep
  the five-second retry, so the other ports are blocked during that time as
  before.
- The lock cannot be split per device while the vendor's device registry is
  unprotected; with a protected registry a silent device would no longer
  block the other ports at all.

## Thermocouple reads and acquisition time

A network TC32 and an E-TC are read with one `ulTInArray()` request for each run of
consecutive channels that share a temperature scale, so a poll issues one
temperature request when every channel has the same scale and one more for
each change of scale between neighbouring channels. The USB
boards still read one channel per request. The result of each channel comes
from its value: -9999 is an open thermocouple and a valid reading, -11111 is a
disabled channel and also a valid reading, and -7777, which only a TC32 reports, is a common-mode error
that makes only that channel INVALID with its last value and is reported as
described below. Any other error of a request fails every channel of the
request, and a connection error disconnects the port.

The driver updates the acquisition time once per poll, after the channels are
read, and every channel of the poll carries it. A record that is scanned
`I/O Intr` and has `TSE=-2` takes that time instead of the time its processing
started. A periodically scanned record does not: the `asynFloat64Average`
device support of the template sets the time of a record only when it is
scanned `I/O Intr`, so a record with `TSE=-2` and a periodic scan keeps the time
it had when `TSE` was set. The shipped `TC32.substitutions` scan every second,
so set `SCAN` to `I/O Intr` on the records that use `TSE=-2`. The temperature
template exposes the field as the macro `TSE`, whose default 0 keeps the
previous behavior, for example
`P=TEST:,R=T0,PORT=DAQ,ADDR=0,SCAN=I/O Intr,PREC=3,TSE=-2`. Use `TSE=-2` only
with a network TC32: the other boards do not update the acquisition time.

## Network TC32 diagnostics

A network TC32 (board type `ETH_TC32`, which the record `<prefix>ModelNumber`
shows as 306; a USB TC-32 shows 305) exposes four more items. They are in two
templates that `TC32.substitutions` does not load, because that file serves the
USB TC-32 too and its driver rejects these settings. The file
`TC32Network.substitutions` loads them for the 32 channels and for bank 0, and
`iocBoot/iocTC32/st.cmd` carries its `dbLoadTemplate` line commented out:

```
#dbLoadTemplate("$(MEASCOMP)/db/TC32Network.substitutions", "P=$(PREFIX),PORT=$(PORT)")
```

Remove the `#` for a TC32 reached over Ethernet; the records are in place when
`caget <prefix>Ti0ColdJunction` returns a temperature. Leave the line commented
out for a USB TC-32: its driver reads no cold-junction values, rejects a
write to the rejection frequency record with the message "The rejection
frequency needs a network TC32" and rejects a write to the calibration table
record with the message "The calibration table needs a network TC32 or an
E-TC".

- **Cold-junction temperatures.** The record `<channel>ColdJunction`
  (`measCompTemperatureCJC.template`, for example `Ti0ColdJunction`) shows the
  cold-junction temperature of its channel in Celsius whatever the scale of the
  channel. The driver reads all 32 values once per poll with one `ulTInArray()`
  call over the cold-junction channels, which are the channel numbers offset by
  0x80, so a poll costs one more request. A failed read that is not a lost
  connection makes only these records INVALID and leaves the temperature records
  alone; it is reported as described under Persistent input read errors
  below, with one line in the IOC log when it starts and one when it ends, and
  `LAST_ERROR_MESSAGE` names it while it lasts. A lost connection disconnects
  the port.
- **Mains rejection frequency and calibration table.**
  `Bank0RejectFreq` sets the mains rejection frequency of the base bank, with the
  states 60 Hz (value 1) and 50 Hz (value 2), and `Bank0CalTable` sets its
  calibration table, with the states Factory (value 1) and Field (value 2); both
  are in `measCompTemperatureBank.template`, and the values are the ULDAQ
  enumerators. A record offers only its two states. The driver parameters behind
  them are `REJECT_FREQUENCY` and `CAL_TABLE_TYPE`; any other value written to a
  parameter is rejected with an error before the device is touched, and the
  readback keeps its value. A readback changes only after the device accepted a
  write. The records have no `PINI`, so an IOC start does not write them, and an
  IOC restart forgets the values written: the device reports its own setting
  after the connection, and a setting that must hold at every start has to be
  written again once the IOC is up. Each setting is one bit of the measurement
  byte of its bank, beside the open thermocouple detection, and the driver
  changes only its own bit. Within one IOC run the last value written is written
  again after a reconnect, and the value the device reports is published after
  every connection. The two records follow that published value (they carry the asyn readback), and
  they show an alarm before the first connection and while the device is not
  connected, because the driver holds the 60 Hz and factory-table defaults until it
  has asked the device. The base bank is the channels 0 to 31 (address 0) and the
  expansion bank the channels from 32 (address 32), the split that the open
  thermocouple detection uses; no record is provided for the expansion bank,
  whose code path has not been exercised.
- **Calibration dates.** The records `Bank0CalDateFactory` and `Bank0CalDateField`
  show the factory and field calibration dates as ULDAQ returns them: the local
  time formatted with `%c`, for example `Thu Mar 11 03:38:19 2021` in the C
  locale. They are read after every connection. ULDAQ picks the field date of the
  base bank at the connection from the rejection frequency the device reports
  then and keeps it until the next connection, so the field date does not change
  when the rejection frequency is changed, and after a reconnect that lost the
  device configuration it is the 60 Hz date although the driver then restores 50
  Hz. The factory and field date of a unit can be equal; the real TC32 used for
  the verification reports the same date for both.

## E-TC calibration table and dates

An E-TC has one calibration table and one pair of calibration dates for the
whole unit and no rejection frequency. `ETC.substitutions` loads
`measCompTemperatureCalibration.template` with the record name `Unit`:
`UnitCalTable` (states Factory and Field, which carry the ULDAQ values 1 and 2),
`UnitCalDateFactory` and `UnitCalDateField`. The dates are shown as for a TC32.
The driver publishes what the unit reports after each connection, after it
has written back the table written before the connection, so a unit that
lost its configuration in a power-off holds the same table again. The record
carries the asyn readback and follows that published value; it shows an alarm before
the first connection and while the unit is not connected, because the driver holds the
factory table until it has asked the unit. A write of the
asyn parameter `REJECT_FREQUENCY` to an E-TC, which has no record for it, is
refused with the message "The rejection frequency needs a network TC32".

The Factory state needs a ULDAQ library built from `uldaq-env` commit df3beb4
or later. The factory branch of `AiETc::setCfg_CalTableType` in ULDAQ 1.2.2
clears the open detection bit of the measurement byte instead of the
calibration bit, so with an earlier library a write of the Factory state leaves
the field table selected and enables the open detection, although the record
shows Factory; use the Field state only if the unit can stay on that table.

## E-TC cold-junction temperatures

An E-TC measures two cold-junction temperatures for its 8 channels.
`ETC.substitutions` loads `measCompTemperatureCJC.template` twice, and the
records `UnitColdJunction0` and `UnitColdJunction1` show the first and the second
value of the unit in Celsius. ULDAQ does not say which channels each value
belongs to, so the records are named for the unit and not for channels.

The driver reads both values in every poll with one `ulTIn()` call each, on the
channels 0x80 and 0x81, because `ulTInArray()` accepts only the 8 thermocouple
channels of an E-TC. Each call sends one request, whose answer holds both
values. When a call fails without a lost connection, the read ends
there, both records become INVALID and the temperature records are not
affected; the failure is reported as described under Persistent input read
errors below, with one line in the IOC log when it starts and one when it
ends. A lost connection disconnects the port. The records are in place when
`caget <prefix>UnitColdJunction0` returns a temperature.

## Persistent input read errors

When a thermocouple channel keeps returning the same error, as a TC32 channel
outside its common-mode input range does on every read, the driver prints one
error line that names the channel when the error starts and one line when the
channel reads normally again, not one line per poll. A different error on the
same channel prints a new line. Both lines use the error trace level, which
the trace mask shown above keeps enabled. The channel's record stays INVALID
with its last value for as long as the error lasts. `LAST_ERROR_MESSAGE`
names the latest failure; a channel that recovers while another still fails
does not replace it, and it clears once every channel reads normally. A
reconnect starts the channel state over, so an error that is still present is
reported once more.

An analog input channel is reported by the same rules, for example one whose
input range the device does not support, which ULDAQ refuses on every read. Its
lines name the channel by its asyn address: `Calling AIn channel 3, err=13
Invalid range` when the error starts and `Analog input channel 3 read returned
to normal` when it ends. A channel that is not read, because its type is not a
voltage, because the E-1608 is in differential mode or because the waveform
digitizer runs, starts over in the same way. The digital input, counter and scan
status reads print one line only when the poll before had no error of any read,
so their error is not printed while another read keeps failing.

## Linux vendor dependency

Linux builds require ULDAQ 1.2.2 with the TCP receive patch maintained by
[`uldaq-env`](https://github.com/jeonghanlee/uldaq-env). Without the patch, EOF or
an incomplete TCP response header can be reported as success, allowing an invalid
measurement before a later call detects the disconnection. The patch returns a
connection error for these responses without changing complete-frame parsing.
From `uldaq-env` commit d359f98 the patch also makes `ulAISetConfig()` return
`ERR_DEV_NOT_READY` when a TC-32 refuses a channel type write; with an earlier
library such a refusal returns no error, the driver does not send the write again,
and the cases `temperature-type-refused` and `temperature-type-retry` of `tests/` fail.
From commit df3beb4 it also corrects the factory calibration table write of an E-TC, described
under E-TC calibration table and dates; with an earlier library the case `etc-calibration` fails.

Follow the `uldaq-env` source initialization and platform configuration
instructions. Its configuration targets apply the required patch; its build and
install targets reject missing, reverted or incompatible patches. From the
configured `uldaq-env` checkout, verify the patch, build and install:

```bash
make patch.check
make build
make install
```

Rebuild measComp and the IOC against the headers and library from that
installation. Confirm that the IOC loads the patched library at runtime;
rebuilding measComp alone does not install the dependency fix. Identify the
ULDAQ build by its source commit, patch state and library hash: the upstream
`UL_VERSION` string remains 1.2.0 in ULDAQ 1.2.2.

## Verification scope

The [reconnect test](../tests/README.md) runs the real MultiFunction driver, asyn,
ULDAQ and shipped EPICS temperature and binary-input templates against an external
UDP/TCP TC32 fixture.
It covers offline startup, EOF, incomplete headers, receive timeout, connection
policy, invalid input alarms, last-value retention and configuration restoration.
TC-type write failures are checked immediately through the public asynInt32
cache read interface and after reconnect through normal asynInt32 SyncIO reads.
Digital cases cover full-port write EOF, a non-final bit timeout, non-transport
errors, input alarms and last values before another poll, and recovery controls.
The TC32 fixture represents a device without EXP-32. Separate enum cases load
the shipped analog templates with TC32 metadata and an E-1608 protocol fixture.
They compare every enum state and actual record selection with public driver
readback after online startup, offline startup and reconnect. An E-1608 case
also connects while IOC record initialization is complete but enum callbacks
are still disabled.
Bounds cases verify TC32 24-bit metadata without claiming voltage acquisition.
E-1608 cases pass 16-bit raw values 0, 32768 and 65535 through real ULDAQ,
driver callbacks and periodic/I/O Intr analog records, then check coefficients
and engineering-unit values after startup, changed limits and reconnect.
They also check two-sample averaging, SLOPE preservation and missing samples.
MAC cases select a TC32 fixture by MAC address through broadcast discovery:
offline startup followed by availability, online startup with EOF,
auto-connect and port-disable controls, and two ports where a second device
appears while the first keeps its connection and inventory entry, or while the
first device is absent and its inventory entry must survive the refresh.
Endpoint cases run two devices at one IP address on different discovery ports,
by address and by MAC, and check address, explicit default port, alternate
port and host name selection against single devices.
The silent-device case removes the address of a second TC32 after it has
connected and checks that the healthy port keeps polling, that the silent port
reconnects after the address returns, and that enabling it again after a spaced
outage retries promptly.
The read-error case switches a common-mode condition on for two channels of a
TC32 and counts the driver's lines, checks the records and
`LAST_ERROR_MESSAGE`, a different error on a failing channel, a reconnect while
the condition lasts, and the return to normal of each channel.
The analog-read-error case gives two analog inputs of an E-1608 a range that the
unit does not support and checks the same for them: one line for each channel at
the start and at the end of the error, a third input that stays valid, and the
report after a reconnect.
The temperature-array case reads a TC32 fixture with all channels at one scale
and with three runs of scales, counts the temperature requests of each poll,
and checks the scale of each channel, the timestamp of the records, an open, a
common-mode and a disabled channel in one request, the default of the `TSE`
macro, a request that fails without a connection error, and a transport error.
The temperature-diagnostics case checks one cold-junction request for every
poll, the cold-junction records against distinct fixture values and a change,
the rejection frequency and the calibration table bit by bit in the
measurement byte beside an open detection, their restoration after a reconnect
that lost the device configuration, the factory and field dates and the rule
for the field date, the rejection of the values 0 and 3 before the
device is touched, and a failed cold-junction read that marks only the
cold-junction records. A cold-junction read of a real TC32, one request for the
32 channels that took about 1 ms, was observed on real hardware; the
settings were not written there and the fixture dates differ where the real
unit's do not. A power-off and a network disconnect of one TC-32 were observed on real
hardware with a running IOC, and so was a device that stays linked and stops
answering: the connection retries, the records and `LAST_ERROR_MESSAGE` followed
the rules above and the records recovered at the next retry, a change of the
open detection produced one error and one return-to-normal line, and a
disabled channel reads -11111 without an error. A run of 15.6 hours with all
channels fitted showed no driver message and a flat poll time, and no outage
was long enough for the interval to reach 60 seconds. Other
real-hardware behavior, such as the effect of a silent device on a second port,
a persistent common-mode input, physical ADC calibration, analog output
voltage, scan acquisition, EXP-32, USB, Windows and other models, requires
separate verification.
