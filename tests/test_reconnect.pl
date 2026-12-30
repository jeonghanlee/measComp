#!/usr/bin/env perl
use strict;
use warnings;

use Errno qw(EINTR);
use File::Basename qw(basename dirname);
use File::Spec;
use FindBin qw($RealBin);
use lib $RealBin;
use Getopt::Long qw(GetOptionsFromArray);
use IO::Handle;
use IO::Select;
use JSON::PP;
use Pod::Usage qw(pod2usage);
use POSIX qw(WNOHANG);
use Scalar::Util qw(looks_like_number);
use Time::HiRes qw(clock_gettime CLOCK_MONOTONIC sleep);
use TC32;
use E1608;
use ETC;

my $JSON = JSON::PP->new->canonical;
my $signal_status = 0;
my @STATE_FIELDS = qw(connected auto enabled pact udf severity value severity31 value31 digital_severity digital_value);
my $READ_TIMEOUT = 8;
my $RECOVERY_TIMEOUT = 12;
my $EXIT_TIMEOUT = 5;
my $DIGITAL_POLL_MS = 10000;
my $POLICY_WINDOW = 12;
my $ABSENT_WINDOW = 11;
my $RECONNECT_DELAY = 5;
my $REFRESH_INTERVAL = 4;
my $INTERVAL_TOLERANCE = 0.1;
my $REDISCOVERY_LIMIT = 8;
my $POLL_GAP_LIMIT = 3;
my $MAC_A = "\x02\0\0\0\0\x32";
my $MAC_B = "\x02\0\0\0\xab\x33";
my %CASES = map { $_ => 1 } qw(reconnect digital-word digital-control digital-policy digital-bits
    enum-tc32-online enum-tc32-offline enum-e1608-online enum-e1608-offline enum-e1608-init
    bounds-tc32-online bounds-tc32-offline bounds-e1608-online bounds-e1608-offline
    mac-tc32-online mac-tc32-offline mac-two-ports mac-known-absent
    endpoint-same-ip endpoint-mixed endpoint-distinct-ip endpoint-default-port endpoint-alt-port
    endpoint-hostname endpoint-hostname-port endpoint-wrong-port silent-device read-error temperature-array
    temperature-diagnostics temperature-sensor temperature-reapply-offline temperature-reapply-cycle
    temperature-cold-start-reapply temperature-cold-start-online temperature-cold-start-values
    temperature-write-count-on temperature-write-count-off
    temperature-first-start-on temperature-first-start-on-reapply temperature-first-start-off-reapply
    temperature-first-start-default
    temperature-calibration-reported etc-calibration-reported etc-connect etc-sensor etc-reapply-offline etc-calibration etc-calibration-cycle
    etc-cold-junction analog-read-error poll-time-status temperature-type-refused temperature-type-retry);
my $SENSOR_DISABLED = 1073741824;
my $SENSOR_THERMOCOUPLE = 2;
my $TC_TYPE_K = 2;
my $TC_TYPE_REFUSED = 4;
my $TYPE_WRITE_COMMAND = 0x15;
my $FRAME_STATUS_PARAMETER = 2;
my $FRAME_STATUS_BUSY = 3;
my $TYPE_REFUSED_SETTLE = 0.5;
my $REFUSED_WRITE_ATTEMPTS = 5;
my $REFUSED_WRITE_WAIT = 0.05;
my $TYPE_RECORD = 'TEST:T0TCType';
my $TYPE_RECORD_STATE = 5;
my $ALT_DISCOVERY_PORT = 54221;
my $UNUSED_DISCOVERY_PORT = 54231;
my $SILENT_ADDRESS = '192.0.2.3';
my $SILENT_WINDOW = 40;
my $SILENT_SETTLE = 25;
my $SILENT_RATIO = 0.8;
my $SILENT_PAUSE_LIMIT = 4;
my $SILENT_RECOVERY = 70;
my $SILENT_RESPACE = 22;
my @READ_ERROR_CHANNELS = (0, 31);
my $READ_ERROR_WINDOW = 8;
my $READ_ERROR_POLLS = 100;
my $READ_ERROR_CODE = 107;
my $READ_ERROR_SETTLE = 1;
my $ANALOG_IN_COMMAND = 0x10;
my $ANALOG_HEALTHY = 2;
my $ANALOG_REFUSED_CODE = 13;
my $ANALOG_SETTLE_POLLS = 10;
my $ANALOG_POLL_TIMEOUT = 40;
my $RANGE_UNSUPPORTED = 15;
my $RANGE_10V = 1;
my $ARRAY_WINDOW = 3;
my $ARRAY_SETTLE = 1;
my $ARRAY_MIN_POLLS = 20;
my $ARRAY_SCALE_MASKS = '00000001,7ffffffe,80000000';
my $TIMESTAMP_TOLERANCE = 2;
my $ARRAY_CHANNEL_COUNT = 32;
my $DIAG_WINDOW = 3;
my $DIAG_SETTLE = 1;
my $DIAG_MIN_POLLS = 20;
my $DIAG_MASKS = 'ffffffff-00000000';
my $DIAG_FAILURE_WINDOW = 3;
my $DIAG_OPEN_DETECT_BIT = 0x01;
my $DIAG_REJECT_BIT = 0x02;
my $DIAG_CAL_BIT = 0x04;
my $EPICS_EPOCH_OFFSET = 631152000;
my $FIXTURE_HOSTNAME = 'fixture-a';
my @ANALOG_FIELDS = qw(bounds_status low high raw value slope offset egul eguf udf severity pact linear timestamp);
my $ANALOG_TOLERANCE = 1e-10;
my $POLL_TIME_RECORD = 'TEST:PollTimeMS';
my $POLL_TIME_OFFLINE = 2;
my $DIGITAL_IN_COMMAND = 0x00;

sub now {
    return clock_gettime(CLOCK_MONOTONIC);
}

sub launch_ioc {
    my ($run, $executable, $dbd, $template) = @_;
    my $binary_template = File::Spec->catfile(dirname($template), 'measCompBinaryIn.template');
    my $startup = ($run->{family} // '') eq 'bounds' ? "bounds-$run->{startup}" : $run->{startup};
    my @extra = $run->{model} ? ($run->{model}, $startup)
        : defined $run->{second_id} ? ($run->{second_id}) : ();
    my $device_id = $run->{device_id} // $run->{device}{address};
    pipe(my $input_read, my $input_write) or die "IOC input pipe: $!\n";
    pipe(my $output_read, my $output_write) or die "IOC output pipe: $!\n";
    my $pid = fork();
    defined $pid or die "IOC fork: $!\n";
    if (!$pid) {
        open(STDIN, '<&', $input_read) or POSIX::_exit(126);
        open(STDOUT, '>&', $output_write) or POSIX::_exit(126);
        open(STDERR, '>&', $output_write) or POSIX::_exit(126);
        $SIG{INT} = $SIG{TERM} = $SIG{PIPE} = 'DEFAULT';
        delete $ENV{RECONNECT_REAPPLY};
        $ENV{RECONNECT_REAPPLY} = 1 if $run->{reapply};
        delete $ENV{RECONNECT_DEVICE};
        $ENV{RECONNECT_DEVICE} = 1 if $run->{device_records};
        delete $ENV{RECONNECT_ETC};
        $ENV{RECONNECT_ETC} = 1 if $run->{etc};
        {
            no warnings 'exec';
            exec { $executable } $executable, $dbd, $template, $device_id, $binary_template, @extra;
        }
        POSIX::_exit(127);
    }
    $run->{pid} = $pid;
    close($input_read) or die "IOC input reader: close: $!\n";
    close($output_write) or die "IOC output writer: close: $!\n";
    $input_write->autoflush(1);
    $run->{input} = $input_write;
    $run->{output} = $output_read;
    $run->{selector} = IO::Select->new($output_read);
    return;
}

sub pump {
    my ($run, $seconds) = @_;
    # Two fixtures share the wait so that neither device waits a whole slice for the other.
    my $slice = $run->{device2} ? $seconds / 2 : $seconds;
    $run->{device}->poll($slice);
    $run->{device2}->poll($slice) if $run->{device2};
    while (!$run->{eof} && $run->{selector}->can_read(0)) {
        my $count = sysread($run->{output}, my $data, 65536);
        next if !defined($count) && $! == EINTR;
        defined $count or die "IOC output read: $!\n";
        if (!$count) { $run->{eof} = 1; last; }
        print {$run->{log}} $data or die "$run->{log_path}: write: $!\n";
        $run->{buffer} .= $data;
        while ($run->{buffer} =~ s/\A([^\n]*)\n//) {
            my $line = $1;
            $line =~ s/\s+\z//;
            push @{$run->{lines}}, $line;
            push @{$run->{diagnostics}}, $line if $line =~ /err=\d+/;
            push @{$run->{driver_lines}}, $line if $line =~ /MultiFunction::/;
        }
    }
    return;
}

sub pause {
    my ($run, $seconds) = @_;
    my $deadline = now() + $seconds;
    while (now() < $deadline) {
        my $left = $deadline - now();
        pump($run, $left < 0.02 ? $left : 0.02) if $left > 0;
    }
    return;
}

sub read_prefix {
    my ($run, $prefix, $timeout) = @_;
    $timeout //= $READ_TIMEOUT;
    my $deadline = now() + $timeout;
    while (now() < $deadline) {
        while (@{$run->{lines}}) {
            my $line = shift @{$run->{lines}};
            return $line if index($line, $prefix) == 0;
        }
        die "IOC output closed before $prefix\n" if $run->{eof};
        pump($run, 0.02);
    }
    die "deadline exceeded waiting for $prefix\n";
}

sub command {
    my ($run, $line, $prefix) = @_;
    $prefix //= 'RESULT';
    print {$run->{input}} "$line\n" or die "IOC input write: $!\n";
    return read_prefix($run, $prefix);
}

sub state {
    my ($run) = @_;
    my @values = split /\s+/, command($run, 'STATE', 'STATE');
    shift @values;
    die "malformed IOC state\n" unless @values == @STATE_FIELDS;
    for my $value (@values) { die "non-numeric IOC state: $value\n" unless looks_like_number($value); }
    my %state;
    @state{@STATE_FIELDS} = map { 0 + $_ } @values;
    return \%state;
}

sub wait_for {
    my ($run, $predicate, $timeout) = @_;
    $timeout //= $RECOVERY_TIMEOUT;
    my $deadline = now() + $timeout;
    my $observed;
    while (now() < $deadline) {
        $observed = state($run);
        return $observed if $predicate->($observed);
        pause($run, 0.1);
    }
    die 'deadline exceeded; last state=' . $JSON->encode($observed)
        . '; simulator errors=' . $JSON->encode($run->{device}{errors}) . "\n";
}

sub check {
    my ($run, $name, $condition, $evidence) = @_;
    my $result = {name => $name, passed => $condition ? JSON::PP::true : JSON::PP::false,
                  evidence => $evidence};
    push @{$run->{checks}}, $result;
    print $JSON->encode($result), "\n" or die "stdout: $!\n";
    die "$name\n" unless $condition;
    return;
}

sub healthy {
    my ($run, $value) = @_;
    return wait_for($run, sub {
        my ($state) = @_;
        return $state->{connected} == 1 && $state->{severity} == 0 && $state->{udf} == 0
            && abs($state->{value} - $value) < 0.001 && $state->{severity31} == 0
            && abs($state->{value31} - $value) < 0.001;
    });
}

sub tc_write_failures {
    my ($run) = @_;
    my $device = $run->{device};
    for my $case ([0, 2, 3], [0, 4, 5], [31, 6, 7]) {
        my ($address, $confirmed, $rejected) = @$case;
        my $write = $address ? 'TC31' : 'TC';
        my $name = "TC channel $address type $confirmed";
        my $result = command($run, "$write $confirmed");
        my $readback = command($run, "READTC $address", 'TCREAD');
        check($run, "$name successful write", $result eq 'RESULT 0'
            && $readback eq "TCREAD 0 $confirmed"
            && ord(substr($device->{types}, $address, 1)) == $confirmed,
            {result => $result, readback => $readback, device => unpack('C*', substr($device->{types}, $address, 1))});
        my $fault_count = @{$device->{faults}};
        $device->{fault} = [0x15, 'eof'];
        $result = command($run, "$write $rejected");
        my $cached = command($run, "CACHETC $address", 'TCREAD');
        my $failed = state($run);
        check($run, "$name write reaches transport failure", $result eq 'RESULT 3'
            && !defined($device->{fault}) && @{$device->{faults}} == $fault_count + 1
            && $device->{faults}[-1][0] == 0x15 && $failed->{connected} == 0,
            {result => $result, cache => $cached, state => $failed, fault => $device->{faults}[-1]});
        $device->{types} = chr(1) x 64;
        $device->{online} = 1;
        healthy($run, $device->{temperature});
        # Without the reconnect records nothing writes the type at the connection, so the device keeps the
        # type it holds; the driver keeps the confirmed type as the readback.
        $readback = command($run, "READTC $address", 'TCREAD');
        check($run, "$name survives failed write", $cached eq "TCREAD 0 $confirmed"
            && $readback eq "TCREAD 0 $confirmed",
            {cache_after_failure => $cached, readback_after_reconnect => $readback,
             device => ord(substr($device->{types}, $address, 1))});
    }
    return;
}

sub reap {
    my ($run) = @_;
    return 1 if defined $run->{ioc_exit};
    my $waited = waitpid($run->{pid}, WNOHANG);
    return 0 if !$waited || ($waited == -1 && $! == EINTR);
    $waited == $run->{pid} or die "IOC waitpid: $!\n";
    my $status = $?;
    $run->{ioc_exit} = ($status & 127) ? -($status & 127) : $status >> 8;
    return 1;
}

sub enum_snapshot {
    my ($run, $address, $parameter, $record) = @_;
    my $line = command($run, "ENUM $address $parameter $record", 'ENUM');
    my @parts = split / \|/, $line, -1;
    my $header = shift @parts;
    my ($status, $count, $error) = $header =~ /\AENUM (\d+) (\d+) (\d+)\z/;
    die "malformed enum header: $header\n" unless defined $error;
    die "incomplete enum snapshot: $line\n" unless @parts == $count + 16;
    my @entries;
    for my $part (@parts) {
        my ($hex, $value, $severity) = $part =~ /\A((?:[0-9a-f]{2})*),(-?\d+),(-?\d+)\z/;
        die "malformed enum entry: $part\n" unless defined $severity;
        push @entries, [pack('H*', $hex), 0 + $value, 0 + $severity];
    }
    my @driver = splice @entries, 0, $count;
    return {status => 0 + $status, error => 0 + $error, driver => \@driver, record => \@entries};
}

sub enum_targets {
    my ($model) = @_;
    my @targets;
    my $ranges = $model eq 'tc32' ? [['N.A.', 0, 0]]
        : [['+= 10V', 1, 0], ['+= 5V', 0, 0], ['+= 2V', 14, 0], ['+= 1V', 4, 0]];
    my $types = $model eq 'tc32' ? [['TC deg.', 2, 0]] : [['Volts', 1, 0]];
    for my $address (0, $model eq 'tc32' ? 31 : 7) {
        push @targets, [$address, 'ANALOG_IN_RANGE', "TEST:A${address}Range", $ranges],
            [$address, 'ANALOG_IN_TYPE', "TEST:A${address}Type", $types];
        push @targets, [$address, 'VOLTAGE_IN_RANGE', "TEST:V${address}Range", $ranges]
            if $model eq 'e1608';
    }
    if ($model eq 'e1608') {
        for my $address (0, 1) {
            push @targets, [$address, 'ANALOG_OUT_RANGE', "TEST:O${address}Range", [['+= 10V', 1, 0]]];
        }
    }
    return @targets;
}

sub wait_connected {
    my ($run, $expected) = @_;
    my $deadline = now() + $RECOVERY_TIMEOUT;
    while (now() < $deadline) {
        my $line = command($run, 'CONNECTED', 'CONNECTED');
        return $line if $line eq "CONNECTED $expected";
        pause($run, 0.1);
    }
    die "connection state $expected deadline exceeded\n";
}

sub verify_enums {
    my ($run, $phase) = @_;
    my $verified = 0;
    for my $target (enum_targets($run->{model})) {
        my ($address, $parameter, $record, $expected) = @$target;
        my $snapshot;
        my @record_expected = (@$expected, map { ['', 0, 0] } @$expected .. 15);
        my $deadline = now() + $RECOVERY_TIMEOUT;
        while (1) {
            $snapshot = enum_snapshot($run, $address, $parameter, $record);
            last if $snapshot->{status} == 0 && !$snapshot->{error}
                && $JSON->encode($snapshot->{record}) eq $JSON->encode(\@record_expected);
            last if now() >= $deadline;
            pause($run, 0.1);
        }
        check($run, "$phase $record driver enums", $snapshot->{status} == 0
            && $JSON->encode($snapshot->{driver}) eq $JSON->encode($expected), $snapshot);
        check($run, "$phase $record record enums", !$snapshot->{error}
            && $JSON->encode($snapshot->{record}) eq $JSON->encode(\@record_expected), $snapshot);
        for my $index (0 .. $#$expected) {
            my $raw = $expected->[$index][1];
            my $result = command($run, "ENUMSET $record $index");
            check($run, "$phase $record selection $index accepted", $result eq 'RESULT 0', $result);
            my $selection;
            my $deadline = now() + $RECOVERY_TIMEOUT;
            while (1) {
                $selection = command($run, "ENUMVALUE $address $parameter $record", 'ENUMVALUE');
                die "malformed enum value: $selection\n"
                    unless $selection =~ /\AENUMVALUE(?: -?\d+){6}\z/;
                last if $selection eq "ENUMVALUE 0 $raw $raw 0 0 1" || now() >= $deadline;
                pause($run, 0.02);
            }
            check($run, "$phase $record selection $index maps to $raw",
                $selection eq "ENUMVALUE 0 $raw $raw 0 0 1", $selection);
        }
        $verified++;
    }
    check($run, "$phase enum target coverage", $verified == ($run->{model} eq 'tc32' ? 4 : 8), $verified);
    return;
}

sub exercise_enums {
    my ($run) = @_;
    my $device = $run->{device};
    if ($run->{startup} eq 'init') {
        check($run, 'records initialized before interrupt acceptance',
            read_prefix($run, 'ENUMINIT', 15) eq 'ENUMINIT 0' && !$device->{connections},
            $device->{connections});
        $device->{online} = 1;
        my $deadline = now() + $RECOVERY_TIMEOUT;
        while (now() < $deadline && !grep { $_->{command} == 0x00 && $_->{reply} } @{$device->{traffic}}) {
            pause($run, 0.02);
        }
        check($run, 'device polling before IOC initialization completes',
            scalar(grep { $_->{command} == 0x00 && $_->{reply} } @{$device->{traffic}}), $device->{traffic});
        print {$run->{input}} "GO\n" or die "IOC input write: $!\n";
        check($run, 'connected while enum callbacks are disabled',
            read_prefix($run, 'ENUMCONNECTED') eq 'ENUMCONNECTED 1 0', 'interruptAccept=0');
    }
    read_prefix($run, 'READY', 15);
    if ($run->{case} =~ /-offline\z/) {
        check($run, 'enum startup is disconnected',
            command($run, 'CONNECTED', 'CONNECTED') eq 'CONNECTED 0' && !$device->{connections},
            $device->{connections});
        $device->{online} = 1;
    }
    wait_connected($run, 1);
    verify_enums($run, 'startup');
    for my $cycle (1 .. 2) {
        my $fault_count = @{$device->{faults}};
        $device->{fault} = [0x00, 'eof'];
        wait_connected($run, 0);
        check($run, "enum cycle $cycle transport fault", !defined($device->{fault})
            && @{$device->{faults}} == $fault_count + 1 && $device->{faults}[-1][0] == 0x00,
            $device->{faults}[-1]);
        $device->{online} = 1;
        wait_connected($run, 1);
        verify_enums($run, "reconnect $cycle");
    }
    check($run, 'enum fixture commands supported', !@{$device->{errors}}, $device->{errors});
    print {$run->{input}} "QUIT\n" or die "IOC input write: $!\n";
    wait_exit($run, $EXIT_TIMEOUT) or die "IOC exit deadline exceeded\n";
    check($run, 'IOC exits normally', $run->{ioc_exit} == 0, $run->{ioc_exit});
    return;
}

sub analog_snapshot {
    my ($run, $address) = @_;
    my @values = split /\s+/, command($run, "ANALOG $address TEST:A$address", 'ANALOG');
    shift @values;
    die "malformed analog snapshot\n" unless @values == @ANALOG_FIELDS;
    for my $value (@values) { die "non-numeric analog snapshot: $value\n" unless looks_like_number($value); }
    my %observed;
    @observed{@ANALOG_FIELDS} = map { 0 + $_ } @values;
    return \%observed;
}

sub put_analog {
    my ($run, $address, $field, $value) = @_;
    my $request = "PUT TEST:A$address.$field $value";
    my $result = command($run, $request);
    # Process-passive fields may return device-support failure after the write.
    my ($status, $actual) = $result =~ /\ARESULT (0|-1|-2) (\S+)\z/;
    my $accepted = defined $status && looks_like_number($actual)
        && ($field eq 'PROC' || near($actual, $value));
    check($run, $request, $accepted, $result);
    return;
}

sub near {
    my ($actual, $expected) = @_;
    return abs($actual - $expected) <= $ANALOG_TOLERANCE;
}

sub verify_coefficients {
    my ($run, $address, $phase, $observed, $low, $high) = @_;
    check($run, "$phase A$address confirmed model bounds", !$observed->{bounds_status}
        && $observed->{low} == $low && $observed->{high} == $high, $observed);
    my $slope = ($observed->{eguf} - $observed->{egul}) / ($high - $low);
    my $offset = ($high * $observed->{egul} - $low * $observed->{eguf}) / ($high - $low);
    check($run, "$phase A$address conversion coefficients", near($observed->{slope}, $slope)
        && near($observed->{offset}, $offset), $observed);
    return ($slope, $offset);
}

sub wait_analog {
    my ($run, $address, $raw, $after, $process) = @_;
    my $deadline = now() + $RECOVERY_TIMEOUT;
    my $observed;
    while (now() < $deadline) {
        command($run, "PUT TEST:A$address.PROC 1") if $process;
        $observed = analog_snapshot($run, $address);
        return $observed if !$observed->{bounds_status} && !$observed->{udf}
            && !$observed->{severity} && !$observed->{pact} && $observed->{raw} == $raw
            && (!defined $after || $observed->{timestamp} > $after);
        pause($run, 0.05);
    }
    die 'deadline exceeded waiting for analog sample: ' . $JSON->encode($observed) . "\n";
}

# Checks each raw value through the device path. Every value differs from the one the fixture answered
# before it, so a sample from a request sent before the value was set cannot satisfy the check; the first
# value is not 32768, the default answer of the E-1608 fixture.
sub verify_raw_values {
    my ($run, $phase) = @_;
    for my $raw (0, 65535, 32768) {
        my @previous = map { analog_snapshot($run, $_)->{timestamp} } (0, 1);
        my $start = scalar @{$run->{device}{traffic}};
        $run->{device}{analog_raw} = {0 => $raw, 1 => $raw};
        for my $address (0, 1) {
            my $observed = wait_analog($run, $address, $raw, $previous[$address]);
            my @fresh = grep {
                $_->{command} == 0x10 && $_->{reply}
                && hex(substr($_->{payload}, 0, 2)) % 8 == $address
                && substr($_->{reply}, 12, 4) eq unpack('H*', pack('v', $raw))
            } @{$run->{device}{traffic}}[$start .. $#{$run->{device}{traffic}}];
            check($run, "$phase A$address raw $raw reached device path", scalar @fresh, \@fresh);
            my $expected = $observed->{egul} + $raw * ($observed->{eguf} - $observed->{egul}) / 65535;
            check($run, "$phase A$address raw $raw engineering value",
                near($observed->{value}, $expected), $observed);
            verify_coefficients($run, $address, "$phase raw $raw", $observed, 0, 65535);
        }
    }
    return;
}

sub configure_analog {
    my ($run) = @_;
    for my $address (0 .. 2) {
        for my $setting (['Range', 'ANALOG_IN_RANGE', '+= 10V'], ['Type', 'ANALOG_IN_TYPE', 'Volts']) {
            my ($suffix, $parameter, $label) = @$setting;
            my $record = "TEST:A$address$suffix";
            my $deadline = now() + $RECOVERY_TIMEOUT;
            while (1) {
                my $snapshot = enum_snapshot($run, $address, $parameter, $record);
                last if !$snapshot->{status} && !$snapshot->{error}
                    && $snapshot->{record}[0][0] eq $label && $snapshot->{record}[0][1] == 1;
                die "$record enum delivery deadline exceeded\n" if now() >= $deadline;
                pause($run, 0.05);
            }
            my $result = command($run, "ENUMSET $record 0");
            check($run, "$record configuration accepted", $result eq 'RESULT 0', $result);
            $deadline = now() + $RECOVERY_TIMEOUT;
            while (1) {
                $result = command($run, "ENUMVALUE $address $parameter $record", 'ENUMVALUE');
                last if $result eq 'ENUMVALUE 0 1 1 0 0 1';
                die "$record configuration deadline exceeded: $result\n" if now() >= $deadline;
                pause($run, 0.05);
            }
            check($run, "$record configuration confirmed", 1, $result);
        }
    }
    return;
}

sub exercise_bounds {
    my ($run) = @_;
    my $device = $run->{device};
    read_prefix($run, 'READY', 15);
    if ($run->{startup} eq 'offline') {
        check($run, 'bounds startup is disconnected',
            command($run, 'CONNECTED', 'CONNECTED') eq 'CONNECTED 0' && !$device->{connections},
            $device->{connections});
        put_analog($run, 2, 'PROC', 1);
        my $offline = analog_snapshot($run, 2);
        check($run, 'offline bounds do not validate input', $offline->{udf} && $offline->{severity} == 3, $offline);
        $device->{online} = 1;
    }
    wait_connected($run, 1);
    if ($run->{model} eq 'tc32') {
        for my $phase ('startup', 'changed limits') {
            for my $address (0, 2) {
                if ($phase eq 'changed limits') {
                    put_analog($run, $address, 'EGUL', -2);
                    put_analog($run, $address, 'EGUF', 3);
                }
                put_analog($run, $address, 'PROC', 1);
                my $observed = analog_snapshot($run, $address);
                verify_coefficients($run, $address, $phase, $observed, 0, 16777215);
                check($run, "$phase A$address metadata does not validate a sample",
                    $observed->{udf} && $observed->{severity} == 3, $observed);
            }
        }
    } else {
        configure_analog($run);
        verify_raw_values($run, 'startup');
        for my $address (0, 1) {
            put_analog($run, $address, 'EGUL', 2);
            put_analog($run, $address, 'EGUF', 7);
        }
        verify_raw_values($run, 'changed limits');

        put_analog($run, 1, 'SVAL', 2);
        $device->{analog_raw}{1} = [1000, 3000];
        $device->{analog_index}{1} = 0;
        my $average = wait_analog($run, 1, 2000);
        check($run, 'I/O Intr retains two-sample averaging',
            near($average->{value}, 2 + 2000 * 5 / 65535), $average);
        $device->{analog_raw}{1} = 32768;

        put_analog($run, 0, 'LINR', 1);
        put_analog($run, 0, 'ESLO', 2);
        put_analog($run, 0, 'EOFF', 3);
        $device->{analog_raw}{0} = 1000;
        my $manual = wait_analog($run, 0, 1000);
        check($run, 'manual SLOPE conversion remains unchanged',
            $manual->{slope} == 2 && $manual->{offset} == 3 && $manual->{value} == 2003, $manual);
        put_analog($run, 0, 'LINR', 2);

        my $fault_count = @{$device->{faults}};
        $device->{fault} = [0x10, 'eof'];
        wait_connected($run, 0);
        check($run, 'analog EOF reached transport', !defined($device->{fault})
            && @{$device->{faults}} == $fault_count + 1 && $device->{faults}[-1][0] == 0x10,
            $device->{faults}[-1]);
        put_analog($run, 0, 'PROC', 1);
        my $disconnected = analog_snapshot($run, 0);
        check($run, 'analog input is invalid after transport failure',
            $disconnected->{severity} == 3, $disconnected);
        $device->{online} = 1;
        wait_connected($run, 1);
        verify_raw_values($run, 'reconnect');

        my $passive = wait_analog($run, 2, 32768, undef, 1);
        check($run, 'passive input has a valid sample before no-sample check',
            near($passive->{value}, -10 + 32768 * 20 / 65535), $passive);
        my $disable_sent = now();
        check($run, 'disable polling for no-sample check', command($run, 'ENABLE 0') eq 'RESULT 0', 'ENABLE 0');
        my $disable_done = now();
        my $requests = $device->{requests};
        my $traffic_mark = scalar @{$device->{traffic}};
        pause($run, 0.25);
        check($run, 'polling stopped before no-sample check', $requests == $device->{requests},
            {requests_at_mark => $requests, requests => $device->{requests}, disable_sent => $disable_sent,
             disable_done => $disable_done, window_end => now(), traffic_mark => $traffic_mark,
             earlier_traffic => [map { {command => $_->{command}, time => $_->{time}} }
                 @{$device->{traffic}}[($traffic_mark > 6 ? $traffic_mark - 6 : 0) .. $traffic_mark - 1]],
             later_traffic => [map { {command => $_->{command}, time => $_->{time}} }
                 @{$device->{traffic}}[$traffic_mark .. $#{$device->{traffic}}]]});
        put_analog($run, 2, 'PROC', 1);
        my $before = analog_snapshot($run, 2);
        put_analog($run, 2, 'PROC', 1);
        my $empty = analog_snapshot($run, 2);
        check($run, 'no new sample preserves value and marks invalid',
            $empty->{udf} && $empty->{severity} == 3 && $empty->{value} == $before->{value}, $empty);
    }
    check($run, 'bounds fixture commands supported', !@{$device->{errors}}, $device->{errors});
    print {$run->{input}} "QUIT\n" or die "IOC input write: $!\n";
    wait_exit($run, $EXIT_TIMEOUT) or die "IOC exit deadline exceeded\n";
    check($run, 'IOC exits normally', $run->{ioc_exit} == 0, $run->{ioc_exit});
    return;
}

sub mac_text {
    my ($mac) = @_;
    return join(':', map { sprintf('%02X', ord($_)) } split(//, $mac));
}

sub setup_mac {
    my ($run) = @_;
    $run->{device} = TC32->new(undef, undef, {broadcast => 1, mac => $MAC_A});
    $run->{device_id} = mac_text($MAC_A);
    return unless $run->{case} eq 'mac-two-ports' || $run->{case} eq 'mac-known-absent';
    $run->{device}{online} = 1;
    $run->{device2} = TC32->new('192.0.2.3', undef, {broadcast => 1, mac => $MAC_B});
    $run->{device2}{temperature} = 37.25;
    # The second device is selected by a lower-case MAC; the driver must match it to the upper-case
    # MAC the vendor library reports.
    $run->{second_id} = lc mac_text($MAC_B);
    return;
}

sub broadcast_times {
    my ($device) = @_;
    return map { $_->{time} } grep { $_->{source} eq 'broadcast' } @{$device->{discovery_requests}};
}

sub spaced {
    my (@times) = @_;
    for my $index (1 .. $#times) {
        return 0 if $times[$index] - $times[$index - 1] < $REFRESH_INTERVAL - $INTERVAL_TOLERANCE;
    }
    return 1;
}

# Longest stretch without a request from the device between two monotonic times, counting the
# edges of the interval, so a port that stops polling is not hidden by a few early requests.
sub max_gap {
    my ($device, $from, $to) = @_;
    my @times = grep { $_ >= $from && $_ <= $to } map { $_->{time} } @{$device->{traffic}};
    my ($previous, $largest) = ($from, 0);
    for my $time (@times, $to) {
        $largest = $time - $previous if $time - $previous > $largest;
        $previous = $time;
    }
    return $largest;
}

sub inventory {
    my ($run) = @_;
    print {$run->{input}} "SHOW\n" or die "IOC input write: $!\n";
    my @lines;
    my $deadline = now() + $READ_TIMEOUT;
    while (now() < $deadline) {
        while (@{$run->{lines}}) {
            my $line = shift @{$run->{lines}};
            if ($line eq 'SHOWEND') {
                my ($count) = map { /\AmeasCompShowDevices, numDevices=(\d+)\z/ ? $1 : () } @lines;
                my @identifiers = map { /\AUniqueID: (\S+)\z/ ? $1 : () } map { s/\A\s+//r } @lines;
                my @reserved = map { /\AReserved: (\S*)\z/ ? $1 : () } map { s/\A\s+//r } @lines;
                die "malformed inventory listing\n" unless defined $count;
                return {count => 0 + $count, identifiers => \@identifiers, reserved => \@reserved};
            }
            push @lines, $line;
        }
        die "IOC output closed before SHOWEND\n" if $run->{eof};
        pump($run, 0.02);
    }
    die "deadline exceeded waiting for SHOWEND\n";
}

sub state_b {
    my ($run) = @_;
    my @values = split /\s+/, command($run, 'STATEB', 'STATEB');
    shift @values;
    die "malformed second port state\n" unless @values == 5;
    for my $value (@values) { die "non-numeric second port state: $value\n" unless looks_like_number($value); }
    my %state;
    @state{qw(connected pact udf severity value)} = map { 0 + $_ } @values;
    return \%state;
}

# Waits for the second port to report the expected value. With $lenient the last observed state is
# returned at the deadline, so a case can assert the value by name instead of dying.
sub wait_b {
    my ($run, $value, $lenient) = @_;
    my $deadline = now() + $RECOVERY_TIMEOUT;
    my $observed;
    while (now() < $deadline) {
        $observed = state_b($run);
        return $observed if $observed->{connected} == 1 && $observed->{severity} == 0
            && $observed->{udf} == 0 && abs($observed->{value} - $value) < 0.001;
        pause($run, 0.1);
    }
    return $observed if $lenient;
    die 'deadline exceeded waiting for second port; last state=' . $JSON->encode($observed) . "\n";
}

sub exercise_mac {
    my ($run) = @_;
    my $device = $run->{device};
    read_prefix($run, 'READY');
    if ($run->{case} eq 'mac-tc32-offline') {
        my $initial = state($run);
        check($run, 'mac startup is disconnected', $initial->{connected} == 0
            && $initial->{severity} == 3 && !$device->{connections}, $initial);
        pause($run, $ABSENT_WINDOW);
        my @times = broadcast_times($device);
        my $absent = state($run);
        check($run, 'mac port stays disconnected while absent', $absent->{connected} == 0
            && $absent->{severity} == 3 && !$device->{connections}, $absent);
        $device->{online} = 1;
        my $enabled = now();
        my $state = healthy($run, 22.5);
        my $elapsed = now() - $enabled;
        check($run, 'mac device connects after becoming available', $elapsed < $RECOVERY_TIMEOUT
            && $device->{connections} == 1, {seconds => $elapsed, state => $state});
        check($run, 'mac rediscovery requests while absent', @times >= 2 && @times <= 3 && spaced(@times), \@times);
    } else {
        my $state = healthy($run, 22.5);
        my @times = broadcast_times($device);
        check($run, 'mac online startup uses one discovery request', @times == 1, \@times);
        pause($run, $RECONNECT_DELAY + 1);
        @times = broadcast_times($device);
        check($run, 'mac connected port sends no further discovery', @times == 1, \@times);
        $device->{fault} = [0x12, 'eof'];
        wait_for($run, sub { my ($s) = @_; return $s->{connected} == 0 && $s->{severity} == 3; });
        check($run, 'mac EOF reached transport', !defined($device->{fault})
            && $device->{faults}[-1][1] eq 'eof', $device->{faults}[-1]);
        $device->{online} = 1;
        healthy($run, 22.5);
        @times = broadcast_times($device);
        check($run, 'mac EOF recovery reconnects without discovery', @times == 1, \@times);

        check($run, 'mac disable autoconnect', command($run, 'AUTO 0') eq 'RESULT 0', 'AUTO 0');
        $device->{fault} = [0x00, 'eof'];
        wait_for($run, sub { my ($s) = @_; return $s->{connected} == 0 && $s->{severity} == 3; });
        my $connections = $device->{connections};
        my $unchanged = 1;
        my $deadline = now() + $POLICY_WINDOW;
        while (now() < $deadline) {
            $unchanged = 0 if state($run)->{connected};
            pause($run, 0.1);
        }
        @times = broadcast_times($device);
        check($run, 'mac autoconnect off prevents discovery and connection', $unchanged
            && $device->{connections} == $connections && @times == 1,
            {connections => $device->{connections}, discovery => \@times});
        check($run, 'mac enable autoconnect', command($run, 'AUTO 1') eq 'RESULT 0', 'AUTO 1');
        $device->{online} = 1;
        healthy($run, 22.5);
        @times = broadcast_times($device);
        check($run, 'mac autoconnect recovery reconnects without discovery', @times == 1, \@times);

        $device->{fault} = [0x00, 'eof'];
        wait_for($run, sub { my ($s) = @_; return $s->{connected} == 0 && $s->{severity} == 3; });
        check($run, 'mac disable port', command($run, 'ENABLE 0') eq 'RESULT 0', 'ENABLE 0');
        $connections = $device->{connections};
        $unchanged = 1;
        $deadline = now() + $POLICY_WINDOW;
        while (now() < $deadline) {
            $unchanged = 0 if state($run)->{connected};
            pause($run, 0.1);
        }
        @times = broadcast_times($device);
        check($run, 'mac disabled port prevents discovery and connection', $unchanged
            && $device->{connections} == $connections && @times == 1,
            {connections => $device->{connections}, discovery => \@times});
        check($run, 'mac enable port', command($run, 'ENABLE 1') eq 'RESULT 0', 'ENABLE 1');
        $device->{online} = 1;
        healthy($run, 22.5);
        @times = broadcast_times($device);
        check($run, 'mac enabled port reconnects without discovery', @times == 1, \@times);
    }
    check($run, 'mac fixture commands supported', !@{$device->{errors}}, $device->{errors});
    print {$run->{input}} "QUIT\n" or die "IOC input write: $!\n";
    wait_exit($run, $EXIT_TIMEOUT) or die "IOC exit deadline exceeded\n";
    check($run, 'mac IOC exits normally', $run->{ioc_exit} == 0, $run->{ioc_exit});
    return;
}

sub exercise_mac_two {
    my ($run) = @_;
    my $first = $run->{device};
    my $second = $run->{device2};
    read_prefix($run, 'READY');
    healthy($run, 22.5);
    my $polling_from = now();
    my $absent = state_b($run);
    check($run, 'mac second port is absent and invalid', $absent->{connected} == 0
        && $absent->{severity} == 3 && !$second->{connections}, $absent);
    pause($run, $ABSENT_WINDOW);
    my @first_times = broadcast_times($first);
    my @second_times = broadcast_times($second);
    my $connections = $first->{connections};
    $second->{online} = 1;
    my $enabled = now();
    my $second_state = wait_b($run, 37.25);
    my $elapsed = now() - $enabled;
    check($run, 'mac second device connects with its own value', $elapsed < $REDISCOVERY_LIMIT
        && $second->{connections} == 1, {seconds => $elapsed, state => $second_state});
    check($run, 'mac absent port shares bounded discovery', @first_times >= 2 && @first_times <= 3
        && spaced(@first_times) && @second_times == @first_times,
        {first => \@first_times, second => \@second_times});
    my $requests = $first->{requests};
    pause($run, 2);
    my $gap = max_gap($first, $polling_from, now());
    my $first_state = state($run);
    check($run, 'mac first port keeps its connection', $first->{connections} == $connections
        && $connections == 1 && $first_state->{connected} == 1 && $first_state->{severity} == 0
        && abs($first_state->{value} - 22.5) < 0.001, {connections => $first->{connections}, state => $first_state});
    check($run, 'mac first port continues polling', $first->{requests} > $requests && $gap < $POLL_GAP_LIMIT,
        {before => $requests, after => $first->{requests}, longest_gap => $gap});
    my $listing = inventory($run);
    my %distinct = map { $_ => 1 } @{$listing->{identifiers}};
    check($run, 'mac inventory has two distinct devices', $listing->{count} == 2
        && @{$listing->{identifiers}} == 2 && keys(%distinct) == 2
        && $distinct{mac_text($MAC_A)} && $distinct{mac_text($MAC_B)}, $listing);
    check($run, 'mac fixture commands supported', !@{$first->{errors}} && !@{$second->{errors}},
        {first => $first->{errors}, second => $second->{errors}});
    print {$run->{input}} "QUIT\n" or die "IOC input write: $!\n";
    wait_exit($run, $EXIT_TIMEOUT) or die "IOC exit deadline exceeded\n";
    check($run, 'mac IOC exits normally', $run->{ioc_exit} == 0, $run->{ioc_exit});
    return;
}

sub exercise_mac_known {
    my ($run) = @_;
    my $first = $run->{device};
    my $second = $run->{device2};
    read_prefix($run, 'READY');
    healthy($run, 22.5);
    $first->{fault} = [0x12, 'eof'];
    wait_for($run, sub { my ($s) = @_; return $s->{connected} == 0 && $s->{severity} == 3; });
    check($run, 'mac known device is absent', !defined($first->{fault}) && !$first->{online},
        $first->{faults}[-1]);
    my $connections = $first->{connections};
    $second->{online} = 1;
    my $enabled = now();
    my $second_state = wait_b($run, 37.25);
    my $elapsed = now() - $enabled;
    check($run, 'mac second device connects while the first is absent', $elapsed < $RECOVERY_TIMEOUT
        && $second->{connections} == 1, {seconds => $elapsed, state => $second_state});
    my $listing = inventory($run);
    my %distinct = map { $_ => 1 } @{$listing->{identifiers}};
    check($run, 'mac inventory keeps the absent known device', $listing->{count} == 2
        && @{$listing->{identifiers}} == 2 && keys(%distinct) == 2
        && $distinct{mac_text($MAC_A)} && $distinct{mac_text($MAC_B)}, $listing);
    my @times = broadcast_times($first);
    $first->{online} = 1;
    my $first_state = healthy($run, 22.5);
    my @after = broadcast_times($first);
    check($run, 'mac known device reconnects from its inventory entry', $first->{connections} > $connections
        && @after == @times, {connections => $first->{connections}, state => $first_state,
        discovery_before => \@times, discovery_after => \@after});
    my $second_after = state_b($run);
    check($run, 'mac second port keeps its connection', $second->{connections} == 1
        && $second_after->{connected} == 1 && $second_after->{severity} == 0
        && abs($second_after->{value} - 37.25) < 0.001, $second_after);
    check($run, 'mac fixture commands supported', !@{$first->{errors}} && !@{$second->{errors}},
        {first => $first->{errors}, second => $second->{errors}});
    print {$run->{input}} "QUIT\n" or die "IOC input write: $!\n";
    wait_exit($run, $EXIT_TIMEOUT) or die "IOC exit deadline exceeded\n";
    check($run, 'mac IOC exits normally', $run->{ioc_exit} == 0, $run->{ioc_exit});
    return;
}

# Endpoint cases select devices by IP address, discovery port, hostname or MAC. Each case names
# the first fixture's address and port, whether it answers broadcast discovery, the IOC's selector
# for it, and optionally the second fixture and its selector.
sub setup_endpoint {
    my ($run) = @_;
    my %layout = (
        'endpoint-same-ip'      => ['192.0.2.2', undef, 0, '192.0.2.2', ['192.0.2.2', $ALT_DISCOVERY_PORT, "192.0.2.2:$ALT_DISCOVERY_PORT"]],
        'endpoint-mixed'        => ['192.0.2.2', undef, 1, mac_text($MAC_A), ['192.0.2.2', $ALT_DISCOVERY_PORT, "192.0.2.2:$ALT_DISCOVERY_PORT"]],
        'endpoint-distinct-ip'  => ['192.0.2.2', undef, 0, '192.0.2.2', ['192.0.2.3', undef, '192.0.2.3']],
        'endpoint-default-port' => ['192.0.2.2', undef, 1, '192.0.2.2:54211', undef],
        'endpoint-alt-port'     => ['192.0.2.2', $ALT_DISCOVERY_PORT, 0, "192.0.2.2:$ALT_DISCOVERY_PORT", undef],
        'endpoint-hostname'     => ['192.0.2.2', undef, 0, $FIXTURE_HOSTNAME, undef],
        'endpoint-hostname-port' => ['192.0.2.2', $ALT_DISCOVERY_PORT, 0, "$FIXTURE_HOSTNAME:$ALT_DISCOVERY_PORT", undef],
        'endpoint-wrong-port'   => ['192.0.2.2', undef, 0, "192.0.2.2:$UNUSED_DISCOVERY_PORT", undef],
    );
    my ($address, $port, $broadcast, $selector, $second) = @{$layout{$run->{case}}};
    $run->{device} = TC32->new($address, $port, {broadcast => $broadcast, mac => $MAC_A});
    $run->{device}{online} = 1;
    $run->{device_id} = $selector;
    return unless $second;
    my ($address2, $port2, $selector2) = @$second;
    $run->{device2} = TC32->new($address2, $port2, {mac => $MAC_B});
    $run->{device2}{online} = 1;
    $run->{device2}{temperature} = 37.25;
    $run->{second_id} = $selector2;
    return;
}

sub exercise_endpoint {
    my ($run) = @_;
    my $first = $run->{device};
    my $second = $run->{device2};
    read_prefix($run, 'READY');
    if ($run->{case} eq 'endpoint-wrong-port') {
        # A selector with a discovery port nobody listens on must find nothing: the direct query
        # times out, the port keeps retrying as for an absent device, and the inventory stays empty.
        pause($run, $RECOVERY_TIMEOUT);
        my $absent = state($run);
        my $listing = inventory($run);
        check($run, 'endpoint wrong port finds no device', $absent->{connected} == 0 && $absent->{severity} == 3
            && !$first->{connections} && $listing->{count} == 0,
            {state => $absent, connections => $first->{connections}, inventory => $listing});
        check($run, 'endpoint fixture commands supported', !@{$first->{errors}}, $first->{errors});
        print {$run->{input}} "QUIT\n" or die "IOC input write: $!\n";
        wait_exit($run, $EXIT_TIMEOUT) or die "IOC exit deadline exceeded\n";
        check($run, 'endpoint IOC exits normally', $run->{ioc_exit} == 0, $run->{ioc_exit});
        return;
    }
    my $healthy_from = now();
    my $first_state = healthy($run, 22.5);
    check($run, 'endpoint first port reads its device', abs($first_state->{value} - 22.5) < 0.001
        && $first_state->{severity} == 0, $first_state);
    if ($second) {
        my $second_state = wait_b($run, 37.25, 1);
        check($run, 'endpoint second port reads its device', abs($second_state->{value} - 37.25) < 0.001
            && $second_state->{severity} == 0 && $second->{connections} == 1,
            {state => $second_state, connections => $second->{connections},
             first_connections => $first->{connections}});
        pause($run, 2);
        my $gap = max_gap($first, $healthy_from, now());
        my $again = state($run);
        check($run, 'endpoint first port keeps its single connection', $first->{connections} == 1
            && $again->{connected} == 1 && abs($again->{value} - 22.5) < 0.001 && $gap < $POLL_GAP_LIMIT,
            {connections => $first->{connections}, state => $again, longest_gap => $gap});
    } else {
        pause($run, 2);
        check($run, 'endpoint single port keeps its single connection', $first->{connections} == 1,
            {connections => $first->{connections}});
    }
    my $listing = inventory($run);
    my %distinct = map { $_ => 1 } @{$listing->{identifiers}};
    my $expected = $second ? 2 : 1;
    check($run, "endpoint inventory has $expected distinct device" . ($expected == 1 ? '' : 's'),
        $listing->{count} == $expected && @{$listing->{identifiers}} == $expected && keys(%distinct) == $expected
        && $distinct{mac_text($MAC_A)} && ($expected == 1 || $distinct{mac_text($MAC_B)}), $listing);
    if ($run->{case} =~ /\Aendpoint-hostname/) {
        check($run, 'endpoint hostname resolves to the device address', @{$listing->{reserved}} == 1
            && $listing->{reserved}[0] eq $first->{address}, $listing);
    }
    if ($first->{broadcast}) {
        # A device found by the startup broadcast must be matched in the inventory, so the only
        # addressed discovery request it receives is the vendor library's MAC check at connection.
        my @times = broadcast_times($first);
        my @unicast = grep { $_->{source} eq 'unicast' } @{$first->{discovery_requests}};
        check($run, 'endpoint broadcast-discovered device is not queried again', @times == 1 && @unicast == 1,
            {broadcast => \@times, unicast => scalar @unicast});
    }
    check($run, 'endpoint fixture commands supported', !@{$first->{errors}} && (!$second || !@{$second->{errors}}),
        {first => $first->{errors}, second => $second ? $second->{errors} : []});
    print {$run->{input}} "QUIT\n" or die "IOC input write: $!\n";
    wait_exit($run, $EXIT_TIMEOUT) or die "IOC exit deadline exceeded\n";
    check($run, 'endpoint IOC exits normally', $run->{ioc_exit} == 0, $run->{ioc_exit});
    return;
}

# The silent-device case runs a healthy TC32 port beside a second TC32 that is removed from the
# network after it has connected, so its packets are dropped without a reset, as for a device that
# loses power. A control window with both devices healthy precedes the silent window in the same run.
sub setup_silent {
    my ($run) = @_;
    $run->{device} = TC32->new('192.0.2.2', undef, {mac => $MAC_A});
    $run->{device}{online} = 1;
    $run->{device_id} = '192.0.2.2';
    $run->{device2} = TC32->new($SILENT_ADDRESS, undef, {mac => $MAC_B});
    $run->{device2}{online} = 1;
    $run->{device2}{temperature} = 37.25;
    $run->{second_id} = $SILENT_ADDRESS;
    return;
}

sub requests_between {
    my ($device, $from, $to) = @_;
    return scalar grep { $_->{time} >= $from && $_->{time} <= $to } @{$device->{traffic}};
}

sub exercise_silent {
    my ($run) = @_;
    my $first = $run->{device};
    my $second = $run->{device2};
    read_prefix($run, 'READY');
    healthy($run, 22.5);
    wait_b($run, 37.25);
    my $control_from = now();
    pause($run, $SILENT_WINDOW);
    my $control_to = now();
    my $control = requests_between($first, $control_from, $control_to);
    my $control_gap = max_gap($first, $control_from, $control_to);
    system('ip', 'addr', 'del', "$SILENT_ADDRESS/32", 'dev', 'lo') == 0
        or die "cannot remove the second device address\n";
    my $silent_from = now();
    pause($run, $SILENT_SETTLE);
    my $from = now();
    pause($run, $SILENT_WINDOW);
    my $to = now();
    my $requests = requests_between($first, $from, $to);
    my $gap = max_gap($first, $from, $to);
    my $absent = state_b($run);
    check($run, 'silent second port reported disconnected', $absent->{connected} == 0 && $absent->{severity} == 3,
        $absent);
    check($run, 'silent healthy port keeps polling',
        $control > 0 && $requests >= $SILENT_RATIO * $control && $gap <= $SILENT_PAUSE_LIMIT,
        {control => $control, control_gap => $control_gap, requests => $requests, longest_gap => $gap,
         ratio => $control ? $requests / $control : undef, window_start => $from - $silent_from});
    system('ip', 'addr', 'add', "$SILENT_ADDRESS/32", 'dev', 'lo') == 0
        or die "cannot restore the second device address\n";
    my $back = now();
    my $state = state_b($run);
    while (now() < $back + $SILENT_RECOVERY) {
        $state = state_b($run);
        last if $state->{connected} == 1 && $state->{severity} == 0 && abs($state->{value} - 37.25) < 0.001;
        pause($run, 0.5);
    }
    check($run, 'silent second port reconnects with its own value', $state->{connected} == 1
        && $state->{severity} == 0 && abs($state->{value} - 37.25) < 0.001,
        {state => $state, seconds => now() - $back});

    # A second outage lasts until the interval is spaced; enabling the port again must retry promptly.
    system('ip', 'addr', 'del', "$SILENT_ADDRESS/32", 'dev', 'lo') == 0
        or die "cannot remove the second device address\n";
    pause($run, $SILENT_RESPACE);
    system('ip', 'addr', 'add', "$SILENT_ADDRESS/32", 'dev', 'lo') == 0
        or die "cannot restore the second device address\n";
    check($run, 'silent disable second port', command($run, 'ENABLEB 0') eq 'RESULT 0', 'ENABLEB 0');
    pause($run, 0.5);
    check($run, 'silent enable second port', command($run, 'ENABLEB 1') eq 'RESULT 0', 'ENABLEB 1');
    my $enabled_at = now();
    my $again = state_b($run);
    while (now() < $enabled_at + $RECOVERY_TIMEOUT) {
        $again = state_b($run);
        last if $again->{connected} == 1 && $again->{severity} == 0 && abs($again->{value} - 37.25) < 0.001;
        pause($run, 0.5);
    }
    check($run, 'silent second port reconnects promptly after it is enabled again', $again->{connected} == 1
        && $again->{severity} == 0 && abs($again->{value} - 37.25) < 0.001,
        {state => $again, seconds => now() - $enabled_at});
    check($run, 'silent fixture commands supported', !@{$first->{errors}} && !@{$second->{errors}},
        {first => $first->{errors}, second => $second->{errors}});
    print {$run->{input}} "QUIT\n" or die "IOC input write: $!\n";
    wait_exit($run, $EXIT_TIMEOUT) or die "IOC exit deadline exceeded\n";
    check($run, 'silent IOC exits normally', $run->{ioc_exit} == 0, $run->{ioc_exit});
    return;
}

# The read-error case switches a persistent common-mode condition on for two channels of a healthy TC32
# and counts the driver's lines. The records stay INVALID with their held value while the condition
# lasts, the driver reports each channel once, reports a different error on a failing channel as a new
# line, reports the condition again after a reconnect, and prints one line when each channel returns to
# normal without replacing LAST_ERROR_MESSAGE while another still fails.
sub driver_lines_since {
    my ($run, $mark) = @_;
    my $count = scalar @{$run->{driver_lines}};
    return $mark < $count ? @{$run->{driver_lines}}[$mark .. $count - 1] : ();
}

sub read_error_starts {
    my (@lines) = @_;
    return grep { /Calling TIn.*err=$READ_ERROR_CODE\b/ } @lines;
}

sub read_error_ends {
    my (@lines) = @_;
    return grep { /Channel \d+ read returned to normal/ } @lines;
}

sub line_channels {
    my (@lines) = @_;
    return sort { $a <=> $b } map { /[Cc]hannel (\d+)/ ? ($1) : () } @lines;
}

sub channel_requests {
    my ($device, $channel, $from, $to) = @_;
    return scalar grep {
        my (undef, undef, $base) = unpack('CCV', pack('H*', $_->{payload}));
        $_->{command} == 0x12 && $_->{time} >= $from && $_->{time} <= $to && ($base & (1 << $channel));
    } @{$device->{traffic}};
}

sub last_message {
    my ($run) = @_;
    my $line = command($run, 'MESSAGE', 'MESSAGE');
    $line =~ /\AMESSAGE (-?\d+) ?(.*)\z/ or die "malformed IOC message: $line\n";
    return {status => 0 + $1, text => $2};
}

# True when the message text names the common-mode error and its code. The result is a scalar so that
# a failed match cannot turn into an empty list and shift the arguments of check().
sub names_condition {
    my ($text) = @_;
    return ($text =~ /Common-mode/ && $text =~ /\($READ_ERROR_CODE\)/) ? 1 : 0;
}

sub exercise_read_error {
    my ($run) = @_;
    my $device = $run->{device};
    read_prefix($run, 'READY');
    healthy($run, 22.5);
    my $held = 22.5;
    my $mark = scalar @{$run->{driver_lines}};
    my $from = now();
    $device->set_common_mode(@READ_ERROR_CHANNELS);
    wait_for($run, sub {
        my ($state) = @_;
        return $state->{connected} == 1 && $state->{severity} == 3 && $state->{severity31} == 3;
    });
    pause($run, $READ_ERROR_WINDOW);
    my $to = now();
    my @lines = driver_lines_since($run, $mark);
    my @starts = read_error_starts(@lines);
    my $polls = channel_requests($device, $READ_ERROR_CHANNELS[0], $from, $to);
    check($run, 'read error window covers many polls', $polls >= $READ_ERROR_POLLS,
        {polls => $polls, seconds => $to - $from});
    check($run, 'read error reported once per channel', @starts == @READ_ERROR_CHANNELS,
        {count => scalar(@starts), lines => [@starts[0 .. ($#starts < 3 ? $#starts : 3)]]});
    check($run, 'read error lines name their channels',
        join(',', line_channels(@starts)) eq join(',', @READ_ERROR_CHANNELS), [line_channels(@starts)]);
    my $state = state($run);
    check($run, 'read error records stay invalid with their held value', $state->{connected} == 1
        && $state->{severity} == 3 && $state->{severity31} == 3 && abs($state->{value} - $held) < 0.001
        && abs($state->{value31} - $held) < 0.001, $state);
    my $message = last_message($run);
    check($run, 'LAST_ERROR_MESSAGE names the condition', $message->{status} == 0
        && names_condition($message->{text}), $message);

    # A different error on a channel that already fails is reported as a new line, and the original
    # error is reported again when it returns.
    my $change_mark = scalar @{$run->{driver_lines}};
    $device->{fault} = [0x12, 'bad-size'];
    pause($run, $READ_ERROR_SETTLE + 1);
    my $failing = $READ_ERROR_CHANNELS[1];
    my @change = grep { /Calling TIn channel $failing, err=/ } driver_lines_since($run, $change_mark);
    my @codes = map { /err=(\d+)/ ? ($1) : () } @change;
    check($run, 'a different error on a failing channel is reported again', @codes == 2
        && $codes[0] != $READ_ERROR_CODE && $codes[1] == $READ_ERROR_CODE, [@change]);

    # A reconnect while the condition lasts starts the per-channel state over.
    my $reconnect_mark = scalar @{$run->{driver_lines}};
    $device->{fault} = [0x12, 'eof'];
    wait_for($run, sub { my ($observed) = @_; return $observed->{connected} == 0; });
    $device->{online} = 1;
    wait_for($run, sub { my ($observed) = @_; return $observed->{connected} == 1 && $observed->{severity} == 3; });
    pause($run, $READ_ERROR_SETTLE + 2);
    my @again = read_error_starts(driver_lines_since($run, $reconnect_mark));
    check($run, 'read error reported again once per channel after reconnect', @again == @READ_ERROR_CHANNELS
        && join(',', line_channels(@again)) eq join(',', @READ_ERROR_CHANNELS),
        {count => scalar(@again), channels => [line_channels(@again)]});

    # One channel returns to normal while the other still fails.
    my $end_mark = scalar @{$run->{driver_lines}};
    $device->clear_channel_values($READ_ERROR_CHANNELS[0]);
    wait_for($run, sub { my ($observed) = @_; return $observed->{severity} == 0 && $observed->{severity31} == 3; });
    pause($run, $READ_ERROR_SETTLE);
    my @first_end = read_error_ends(driver_lines_since($run, $end_mark));
    $message = last_message($run);
    check($run, 'first channel reports its return to normal once', @first_end == 1
        && join(',', line_channels(@first_end)) eq $READ_ERROR_CHANNELS[0], \@first_end);
    check($run, 'LAST_ERROR_MESSAGE keeps naming the failing channel', names_condition($message->{text}),
        $message);

    # The other channel returns to normal and the message clears.
    $device->clear_channel_values($READ_ERROR_CHANNELS[1]);
    healthy($run, 22.5);
    pause($run, $READ_ERROR_SETTLE);
    my @all_ends = read_error_ends(driver_lines_since($run, $end_mark));
    $message = last_message($run);
    check($run, 'each channel reports its return to normal once', @all_ends == @READ_ERROR_CHANNELS
        && join(',', line_channels(@all_ends)) eq join(',', @READ_ERROR_CHANNELS), \@all_ends);
    check($run, 'LAST_ERROR_MESSAGE clears when every channel is normal', $message->{status} == 0
        && $message->{text} eq '', $message);
    check($run, 'read error fixture commands supported', !@{$device->{errors}}, $device->{errors});
    print {$run->{input}} "QUIT\n" or die "IOC input write: $!\n";
    wait_exit($run, $EXIT_TIMEOUT) or die "IOC exit deadline exceeded\n";
    check($run, 'read error IOC exits normally', $run->{ioc_exit} == 0, $run->{ioc_exit});
    return;
}

# The temperature-array case checks that a network TC32 is read with one request per run of channels
# that share a temperature scale, that every channel keeps its own scale, that the records of one poll
# carry the time of that poll, that an open, a common-mode and a disabled channel in one request are
# told apart, and that a transport error fails the request and recovers.
sub temperature_polls {
    my ($device, $from, $to) = @_;
    my ($digital, @masks) = (0);
    for my $entry (grep { $_->{time} >= $from && $_->{time} <= $to } @{$device->{traffic}}) {
        if ($entry->{command} == 0x00) { $digital++; }
        elsif ($entry->{command} == 0x12) {
            my (undef, undef, $base) = unpack('CCV', pack('H*', $entry->{payload}));
            push @masks, $base;
        }
    }
    return {polls => $digital, requests => scalar(@masks), masks => [@masks]};
}

sub mask_set {
    my ($polls) = @_;
    my %seen = map { sprintf('%08x', $_) => 1 } @{$polls->{masks}};
    return join(',', sort keys %seen);
}

sub record_values {
    my ($run, $name) = @_;
    my @fields = split /\s+/, command($run, "RECORD $name", 'RECORD');
    shift @fields;
    die "malformed IOC record: $name\n" unless @fields == 6;
    return {value => 0 + $fields[0], severity => 0 + $fields[1], undefined => 0 + $fields[2],
        time => $fields[3] + $EPICS_EPOCH_OFFSET + $fields[4] / 1e9, tse => 0 + $fields[5]};
}

sub put_ok {
    my ($run, $record, $value) = @_;
    return command($run, "PUT $record $value") =~ /\ARESULT 0 / ? 1 : 0;
}

sub exercise_array {
    my ($run) = @_;
    my $device = $run->{device};
    read_prefix($run, 'READY');
    healthy($run, 22.5);

    # With every channel at one scale a poll issues one temperature request for all channels.
    my $from = now();
    pause($run, $ARRAY_WINDOW);
    my $one = temperature_polls($device, $from, now());
    check($run, 'temperature array one request per poll', $one->{polls} >= $ARRAY_MIN_POLLS
        && abs($one->{requests} - $one->{polls}) <= 1 && mask_set($one) eq 'ffffffff',
        {polls => $one->{polls}, requests => $one->{requests}, masks => mask_set($one)});

    # Channel 0 at Fahrenheit and channel 31 at Kelvin split the poll into three runs.
    check($run, 'temperature array scale writes', put_ok($run, 'TEST:T0Scale', 1)
        && put_ok($run, 'TEST:T31Scale', 2), 'TEST:T0Scale 1, TEST:T31Scale 2');
    pause($run, $ARRAY_SETTLE);
    $from = now();
    pause($run, $ARRAY_WINDOW);
    my $three = temperature_polls($device, $from, now());
    check($run, 'temperature array one request per scale run', $three->{polls} >= $ARRAY_MIN_POLLS
        && abs($three->{requests} - 3 * $three->{polls}) <= 3 && mask_set($three) eq $ARRAY_SCALE_MASKS,
        {polls => $three->{polls}, requests => $three->{requests}, masks => mask_set($three)});
    my ($fahrenheit, $kelvin) = (record_values($run, 'TEST:T0'), record_values($run, 'TEST:T31'));
    check($run, 'temperature array keeps the scale of each channel', abs($fahrenheit->{value} - 72.5) < 0.01
        && abs($kelvin->{value} - 295.65) < 0.01 && $fahrenheit->{severity} == 0 && $kelvin->{severity} == 0,
        {fahrenheit => $fahrenheit->{value}, kelvin => $kelvin->{value}});
    check($run, 'temperature array scale restore', put_ok($run, 'TEST:T0Scale', 0)
        && put_ok($run, 'TEST:T31Scale', 0), 'TEST:T0Scale 0, TEST:T31Scale 0');
    healthy($run, 22.5);

    # The TSE macro of the template defaults to 0, and a record that sets it takes the value.
    my ($default_tse, $set_tse) = (record_values($run, 'TEST:T2')->{tse}, record_values($run, 'TEST:T0')->{tse});
    check($run, 'temperature array TSE macro defaults to 0', $default_tse == 0 && $set_tse == -2,
        {default => $default_tse, set => $set_tse});

    # The records of one poll carry the time of that poll.
    my @names = qw(TEST:T0 TEST:T1 TEST:T31);
    my ($same, $first, $attempts) = (undef, undef, 0);
    while (!$same && $attempts++ < 50) {
        my @times = map { record_values($run, $_)->{time} } @names;
        $same = \@times if $times[0] == $times[1] && $times[1] == $times[2];
    }
    $first = $same ? $same->[0] : undef;
    check($run, 'temperature array records of one poll share a timestamp', defined($same), {attempts => $attempts});
    check($run, 'temperature array timestamp is the time of the poll', abs(time() - $first) < $TIMESTAMP_TOLERANCE,
        {age => time() - $first});
    pause($run, 1);
    my $later = record_values($run, 'TEST:T0')->{time};
    check($run, 'temperature array timestamp advances with the poll', $later - $first > 0.5,
        {advance => $later - $first});

    # An open, a common-mode and a disabled channel in one request are told apart.
    my $mark = scalar @{$run->{driver_lines}};
    $device->set_open(0);
    $device->set_disabled(1);
    $device->set_common_mode(31);
    wait_for($run, sub { my ($state) = @_; return $state->{severity31} == 3; });
    pause($run, $ARRAY_SETTLE);
    my ($open, $disabled, $common) = map { record_values($run, $_) } @names;
    check($run, 'temperature array open channel reads -9999 and stays valid', $open->{value} == -9999
        && $open->{severity} == 0 && $open->{undefined} == 0, $open);
    check($run, 'temperature array disabled channel reads -11111', $disabled->{value} == -11111
        && $disabled->{severity} == 0, $disabled);
    check($run, 'temperature array common-mode channel is invalid with its held value', $common->{severity} == 3
        && abs($common->{value} - 22.5) < 0.001, $common);
    my @starts = read_error_starts(driver_lines_since($run, $mark));
    check($run, 'temperature array only the common-mode channel reports an error', @starts == 1
        && join(',', line_channels(@starts)) eq '31', [@starts]);
    $device->clear_channel_values(0, 1, 31);
    healthy($run, 22.5);

    # A request that fails without a connection error fails every channel and keeps the port connected.
    my $failure_mark = scalar @{$run->{driver_lines}};
    $device->{fault} = [0x12, 'bad-size'];
    pause($run, $ARRAY_SETTLE + 1);
    my %failed_channels = map { /Calling TIn channel (\d+), err=\d+/ ? ($1 => 1) : () }
        driver_lines_since($run, $failure_mark);
    my $after_failure = state($run);
    check($run, 'temperature array request failure fails every channel and keeps the port connected',
        scalar(keys %failed_channels) == $ARRAY_CHANNEL_COUNT && $after_failure->{connected} == 1,
        {channels => scalar(keys %failed_channels), connected => $after_failure->{connected}});
    check($run, 'temperature array recovers after the request failure', 1, healthy($run, 22.5));

    # A transport error fails the request, so every channel, and the port recovers.
    $device->{fault} = [0x12, 'eof'];
    my $failed = wait_for($run, sub {
        my ($state) = @_;
        return $state->{connected} == 0 && $state->{severity} == 3 && $state->{severity31} == 3;
    });
    check($run, 'temperature array transport error fails the channels', 1, $failed);
    $device->{online} = 1;
    check($run, 'temperature array reconnects after the transport error', 1, healthy($run, 22.5));
    check($run, 'temperature array fixture commands supported', !@{$device->{errors}}, $device->{errors});
    print {$run->{input}} "QUIT\n" or die "IOC input write: $!\n";
    wait_exit($run, $EXIT_TIMEOUT) or die "IOC exit deadline exceeded\n";
    check($run, 'temperature array IOC exits normally', $run->{ioc_exit} == 0, $run->{ioc_exit});
    return;
}

# The temperature-diagnostics case checks the cold-junction temperatures, the mains rejection frequency,
# the calibration table and the calibration dates of a network TC32: one cold-junction request for every
# poll, records that follow the fixture, settings that change only their own bit of the measurement byte
# and come back after a reconnect that lost the device configuration, the dates read after each
# connection, values other than the two valid ones rejected before the device is touched, and a failed
# cold-junction read that marks only the cold-junction records.
sub diagnostic_polls {
    my ($device, $from, $to) = @_;
    my ($digital, $requests, %masks) = (0, 0);
    for my $entry (grep { $_->{time} >= $from && $_->{time} <= $to } @{$device->{traffic}}) {
        if ($entry->{command} == 0x00) { $digital++; }
        elsif ($entry->{command} == 0x13) {
            my ($base, $expansion) = unpack('VV', pack('H*', $entry->{payload}));
            $requests++;
            $masks{sprintf('%08x-%08x', $base, $expansion)} = 1;
        }
    }
    return {polls => $digital, requests => $requests, masks => join(',', sort keys %masks)};
}

sub measurement {
    my ($device, $bank) = @_;
    return ord(substr($device->{measure}, $bank // 0, 1));
}

sub config_writes {
    my ($device) = @_;
    return scalar grep { $_->{command} == 0x19 } @{$device->{traffic}};
}

# The text of a calibration date as ULDAQ returns it: the local time formatted with %c. The date is the six
# bytes the device sends, with the year counted from 2000. The IOC never sets a locale, so it formats in the
# C locale, and the expected text must too, whatever locale the test runs in.
sub date_text {
    my ($date) = @_;
    my ($year, $month, $day, $hour, $minute, $second) = @$date;
    POSIX::setlocale(POSIX::LC_TIME(), 'C') or die "cannot select the C locale: $!\n";
    return POSIX::strftime('%c', $second, $minute, $hour, $day, $month - 1, $year + 100);
}

sub string_value {
    my ($run, $record) = @_;
    my $line = command($run, "STRING $record", 'STRING');
    $line =~ /\ASTRING(?: (.*))?\z/ or die "malformed IOC string: $line\n";
    return $1 // '';
}

sub setting_value {
    my ($run, $parameter) = @_;
    my $line = command($run, "READSET $parameter", 'SETTING');
    $line =~ /\ASETTING (-?\d+) (-?\d+)\z/ or die "malformed IOC setting: $line\n";
    return {status => 0 + $1, value => 0 + $2};
}

sub wait_condition {
    my ($run, $test, $timeout) = @_;
    my $deadline = now() + ($timeout // $READ_TIMEOUT);
    while (now() < $deadline) {
        return 1 if $test->();
        pause($run, 0.05);
    }
    return 0;
}

sub wait_record {
    my ($run, $record, $value) = @_;
    my $deadline = now() + $READ_TIMEOUT;
    my $last;
    while (now() < $deadline) {
        $last = record_values($run, $record);
        return $last if abs($last->{value} - $value) < 0.001 && $last->{severity} == 0 && $last->{undefined} == 0;
        pause($run, 0.1);
    }
    return $last;
}

sub wait_string {
    my ($run, $record, $text) = @_;
    my $deadline = now() + $READ_TIMEOUT;
    my $last = '';
    while (now() < $deadline) {
        $last = string_value($run, $record);
        return $last if $last eq $text;
        pause($run, 0.1);
    }
    return $last;
}

# Drops the connection, lets the device forget its configuration when asked, and waits for the port to
# come back.
sub reconnect_device {
    my ($run, $lose_configuration) = @_;
    my $device = $run->{device};
    $device->{fault} = [0x12, 'eof'];
    wait_for($run, sub { my ($state) = @_; return $state->{connected} == 0; });
    if ($lose_configuration) {
        $device->{types} = chr(1) x 64;
        $device->{measure} = "\x01\x01";
    }
    $device->{online} = 1;
    return healthy($run, $device->{temperature});
}

# The temperature-sensor case checks the thermocouple type that a network TC32 holds after the sensor of
# a channel is disabled and enabled again; ULDAQ sets the type of an enabled channel to J.
sub device_type {
    my ($device, $channel) = @_;
    return unpack('C', substr($device->{types}, $channel, 1));
}

sub exercise_sensor {
    my ($run) = @_;
    my $device = $run->{device};
    read_prefix($run, 'READY');
    healthy($run, 22.5);

    check($run, 'temperature sensor type K written to channel 0',
        command($run, "TC $TC_TYPE_K") eq 'RESULT 0'
        && wait_condition($run, sub { device_type($device, 0) == $TC_TYPE_K; }), unpack('H*', $device->{types}));
    check($run, 'temperature sensor disabled channel holds type 0',
        command($run, "WRITESET TEMPERATURE_SENSOR $SENSOR_DISABLED") eq 'RESULT 0'
        && wait_condition($run, sub { device_type($device, 0) == 0; }), unpack('H*', $device->{types}));
    check($run, 'temperature sensor enabled channel holds the type written before',
        command($run, "WRITESET TEMPERATURE_SENSOR $SENSOR_THERMOCOUPLE") eq 'RESULT 0'
        && wait_condition($run, sub { device_type($device, 0) == $TC_TYPE_K; }), unpack('H*', $device->{types}));
    my $type = setting_value($run, 'THERMOCOUPLE_TYPE');
    check($run, 'temperature sensor type parameter equals the type of the device',
        $type->{status} == 0 && $type->{value} == $TC_TYPE_K, $type);
    my @others = map { device_type($device, $_) } 1 .. 31;
    check($run, 'temperature sensor other channels keep their type', !grep({ $_ != 1 } @others), \@others);
    return;
}

# The type-refused case makes the fixture refuse the type write of channel 0 as a real TC32 does: a
# complete reply with a non-zero frame status and no payload. It checks the reply bytes, that the unit keeps
# its type, that the port stays connected with valid temperatures, and that the next type write is applied.
# The fault stays armed through every attempt of the driver, and the IOC must return an error for the write.
sub exercise_type_refused {
    my ($run) = @_;
    my $device = $run->{device};
    read_prefix($run, 'READY');
    healthy($run, $device->{temperature});
    check($run, 'type refused starts from an accepted type K', command($run, "TC $TC_TYPE_K") eq 'RESULT 0'
        && device_type($device, 0) == $TC_TYPE_K, unpack('H*', substr($device->{types}, 0, 4)));
    for my $status ($FRAME_STATUS_BUSY, $FRAME_STATUS_PARAMETER) {
        my $faults = @{$device->{faults}};
        my $mark = scalar @{$device->{traffic}};
        my $connections = $device->{connections};
        $device->{fault} = [$TYPE_WRITE_COMMAND, 'status', 1, $status];
        my $result = command($run, "TC $TC_TYPE_REFUSED");
        $device->{fault} = undef;
        my ($request) = grep { $_->{command} == $TYPE_WRITE_COMMAND }
            @{$device->{traffic}}[$mark .. $#{$device->{traffic}}];
        my $expected = defined $request
            ? pack('CCCCv', 0xdb, $TYPE_WRITE_COMMAND | 0x80, $request->{frame}, $status, 0) : '';
        $expected .= chr((255 - unpack('%32C*', $expected)) & 255) if length $expected;
        check($run, "type write is refused with frame status $status", $result =~ /\ARESULT [1-9]\d*\z/
            && @{$device->{faults}} > $faults && $device->{faults}[-1][1] eq 'status'
            && defined $request && ($request->{reply} // '') eq unpack('H*', $expected),
            {ioc_result => $result, request => $request, expected_reply => unpack('H*', $expected)});
        check($run, "refused type write with status $status leaves the unit type",
            device_type($device, 0) == $TC_TYPE_K, unpack('H*', substr($device->{types}, 0, 4)));
        pause($run, $TYPE_REFUSED_SETTLE);
        my $state = state($run);
        check($run, "refused type write with status $status keeps the connection and valid temperatures",
            $state->{connected} == 1 && $state->{severity} == 0 && $device->{connections} == $connections,
            {state => $state, connections => $device->{connections}, before => $connections});
    }
    check($run, 'type write is applied after the refusals', command($run, "TC $TC_TYPE_REFUSED") eq 'RESULT 0'
        && device_type($device, 0) == $TC_TYPE_REFUSED, unpack('H*', substr($device->{types}, 0, 4)));
    return;
}

sub type_writes_since {
    my ($device, $mark) = @_;
    return grep { $_->{command} == $TYPE_WRITE_COMMAND } @{$device->{traffic}}[$mark .. $#{$device->{traffic}}];
}

sub type_write_evidence {
    my (@writes) = @_;
    return [map { {time => $_->{time}, fault => $_->{fault}, reply => $_->{reply}} } @writes];
}

# The type-retry case checks what the driver does when a TC32 refuses a type write. A write refused once
# must be sent again after the wait and taken. A write refused at every attempt must be sent the set number
# of times, return an error, leave the unit and the driver parameter at the old type, keep the port connected
# and leave the type record in alarm. A write after the refusals end must be taken and clear the alarm.
sub exercise_type_retry {
    my ($run) = @_;
    my $device = $run->{device};
    read_prefix($run, 'READY');
    healthy($run, $device->{temperature});
    check($run, 'type retry starts from an accepted type K', command($run, "TC $TC_TYPE_K") eq 'RESULT 0'
        && device_type($device, 0) == $TC_TYPE_K, unpack('H*', substr($device->{types}, 0, 4)));

    my $mark = scalar @{$device->{traffic}};
    $device->{fault} = [$TYPE_WRITE_COMMAND, 'status', 0, $FRAME_STATUS_BUSY];
    my $result = command($run, "TC $TC_TYPE_REFUSED");
    my @writes = type_writes_since($device, $mark);
    check($run, 'type write refused once is taken at the next attempt', $result eq 'RESULT 0' && @writes == 2
        && ($writes[0]{fault} // '') eq 'status' && !defined $writes[1]{fault}
        && device_type($device, 0) == $TC_TYPE_REFUSED,
        {result => $result, writes => type_write_evidence(@writes), unit => device_type($device, 0)});
    my $gap = @writes == 2 ? $writes[1]{time} - $writes[0]{time} : undef;
    check($run, 'type write waits before the next attempt', defined $gap && $gap >= $REFUSED_WRITE_WAIT,
        {gap => $gap, wait => $REFUSED_WRITE_WAIT});

    $mark = scalar @{$device->{traffic}};
    my $connections = $device->{connections};
    $device->{fault} = [$TYPE_WRITE_COMMAND, 'status', 1, $FRAME_STATUS_BUSY];
    $result = command($run, "TC $TC_TYPE_K");
    @writes = type_writes_since($device, $mark);
    my $cached = command($run, 'READTC 0', 'TCREAD');
    check($run, 'type write refused at every attempt returns an error after the set attempts',
        $result =~ /\ARESULT [1-9]\d*\z/ && @writes == $REFUSED_WRITE_ATTEMPTS
        && !grep({ ($_->{fault} // '') ne 'status' } @writes)
        && device_type($device, 0) == $TC_TYPE_REFUSED && $cached eq "TCREAD 0 $TC_TYPE_REFUSED",
        {result => $result, attempts => scalar(@writes), unit => device_type($device, 0), parameter => $cached});

    $mark = scalar @{$device->{traffic}};
    my $put = command($run, "PUT $TYPE_RECORD $TYPE_RECORD_STATE");
    my $sent = wait_condition($run, sub { type_writes_since($device, $mark) >= $REFUSED_WRITE_ATTEMPTS; });
    pause($run, $TYPE_REFUSED_SETTLE);
    my $record = record_values($run, $TYPE_RECORD);
    my $state = state($run);
    check($run, 'refused type write leaves the type record in alarm and the port connected',
        $sent && $record->{severity} == 3 && $state->{connected} == 1 && $state->{severity} == 0
        && $device->{connections} == $connections && device_type($device, 0) == $TC_TYPE_REFUSED,
        {put => $put, attempts => scalar(type_writes_since($device, $mark)), record => $record, state => $state,
         connections => $device->{connections}, unit => device_type($device, 0)});

    $device->{fault} = undef;
    $mark = scalar @{$device->{traffic}};
    $put = command($run, "PUT $TYPE_RECORD $TYPE_RECORD_STATE");
    $sent = wait_condition($run, sub { type_writes_since($device, $mark) >= 1; });
    pause($run, $TYPE_REFUSED_SETTLE);
    @writes = type_writes_since($device, $mark);
    $record = record_values($run, $TYPE_RECORD);
    my $written = @writes ? hex(substr($writes[-1]{payload}, 0, 2)) : -1;
    check($run, 'type write after the refusals is taken and clears the alarm', $sent && @writes == 1
        && !defined $writes[0]{fault} && $record->{severity} == 0 && device_type($device, 0) == $written
        && $written != $TC_TYPE_REFUSED,
        {put => $put, writes => type_write_evidence(@writes), record => $record, unit => device_type($device, 0)});
    return;
}

# The temperature-reapply cases check the thermocouple types and the open detection that a network TC32 holds
# when the type and open detection records of the 32 channels are processed again at a connection by
# measCompTemperatureInReconnect.template. Channel N holds the type of the record state N % 8.
sub reapply_type {
    my ($channel) = @_;
    return $channel % 8;
}

sub reapply_done {
    my ($device) = @_;
    for my $channel (0 .. 31) {
        return 0 if device_type($device, $channel) != reapply_type($channel) + 1;
    }
    return !(measurement($device, 0) & 1) ? 1 : 0;
}

sub reapply_put_records {
    my ($run) = @_;
    my @retained;
    for my $channel (0 .. 31) {
        my $type = command($run, "PUT TEST:T${channel}TCType " . reapply_type($channel));
        my $detect = command($run, "PUT TEST:T${channel}OpenTCDetect 1");
        push @retained, [$type, $detect];
    }
    return \@retained;
}

sub reapply_types {
    my ($device) = @_;
    return [map { device_type($device, $_) } 0 .. 63];
}

sub exercise_reapply_offline {
    my ($run) = @_;
    my $device = $run->{device};
    read_prefix($run, 'READY');
    check($run, 'temperature reapply IOC started with the device off', state($run)->{connected} == 0, undef);
    my $retained = reapply_put_records($run);
    my @lost = grep { $retained->[$_][0] !~ /\ARESULT -?\d+ (\d+)\z/ || $1 != reapply_type($_)
        || $retained->[$_][1] !~ /\ARESULT -?\d+ 1\z/ } 0 .. 31;
    check($run, 'temperature reapply records keep their value while the port is disconnected', !@lost, $retained);
    $device->{measure} = "\x01\x01";
    $device->{online} = 1;
    wait_connected($run, 1);
    my $reached = wait_condition($run, sub { reapply_done($device); }, 30);
    my $types = reapply_types($device);
    check($run, 'temperature reapply types of all 32 channels reach the device at the first connection', $reached,
        {types => $types, measure => unpack('H*', $device->{measure})});
    check($run, 'temperature reapply open detection of bank 0 reaches the device', !(measurement($device, 0) & 1),
        unpack('H*', $device->{measure}));
    check($run, 'temperature reapply leaves bank 32 and the channels 32 to 63 alone',
        measurement($device, 1) == 1 && !grep({ $_ != 1 } @{$types}[32 .. 63]), {types => $types,
        measure => unpack('H*', $device->{measure})});
    return;
}

sub exercise_reapply_cycle {
    my ($run) = @_;
    my $device = $run->{device};
    read_prefix($run, 'READY');
    healthy($run, $device->{temperature});
    reapply_put_records($run);
    check($run, 'temperature reapply records written to the connected device',
        wait_condition($run, sub { reapply_done($device); }, 30), reapply_types($device));
    my $start = scalar @{$device->{traffic}};
    reconnect_device($run, 1);
    check($run, 'temperature reapply types and open detection restored after a power cycle',
        wait_condition($run, sub { reapply_done($device); }, 30),
        {types => reapply_types($device), measure => unpack('H*', $device->{measure})});
    my @frames = grep { $_->{command} == 0x15 } @{$device->{traffic}}[$start .. $#{$device->{traffic}}];
    my $disagreeing = 0;
    for my $frame (@frames) {
        my @bytes = unpack('C*', pack('H*', $frame->{payload}));
        for my $channel (0 .. 31) {
            $disagreeing++ if $bytes[$channel] != reapply_type($channel) + 1 && $bytes[$channel] != 1;
        }
    }
    check($run, 'temperature reapply writes after a power cycle never disagree with the records',
        @frames && !$disagreeing, {frames => scalar(@frames), disagreeing => $disagreeing});
    return;
}

# The first-start cases start the IOC without an autosave file against a TC32 that holds type T on every
# channel and open detection disabled. Three cases load a copy of the template directory in which the database
# gives TCType type K and OpenTCDetect Enable: the unit on at the IOC start with and without the reconnect
# records, and the unit off with the reconnect records, which alone write the records again at the first
# connection. The unit must then hold type K and detection enabled, and the records must hold those values
# without alarm. temperature-first-start-default loads the shipped templates, whose default is type J and
# detection disabled, with the unit on and the reconnect records; the unit must then hold type J and detection
# disabled, the values the database gives.
sub first_start_template {
    my ($template, $log_path) = @_;
    my $source = dirname($template);
    my $target = "$log_path.db";
    mkdir $target or die "$target: $!\n" unless -d $target;
    opendir(my $dir, $source) or die "$source: $!\n";
    for my $name (grep { /\.template\z/ } readdir $dir) {
        open(my $in, '<', File::Spec->catfile($source, $name)) or die "$name: $!\n";
        my $text = do { local $/; <$in> };
        close($in) or die "$name: close: $!\n";
        if ($name eq basename($template)) {
            for my $record (qw(TCType OpenTCDetect)) {
                $text =~ s/(record\((?:mbbo|bo),"\$\(P\)\$\(R\)$record"\)\n\{\n(?:    field\([^\n]*\n)*?)    field\(VAL,  "0"\)/$1    field(VAL,  "1")/
                    or die "$name: no default value for $record\n";
            }
        }
        open(my $out, '>', File::Spec->catfile($target, $name)) or die "$target/$name: $!\n";
        print $out $text or die "$target/$name: $!\n";
        close($out) or die "$target/$name: close: $!\n";
    }
    closedir($dir);
    return File::Spec->catfile($target, basename($template));
}

sub exercise_first_start {
    my ($run) = @_;
    my $device = $run->{device};
    my $database = $run->{case} ne 'temperature-first-start-default';
    my ($type, $detect) = $database ? (2, 0) : (1, 1);
    read_prefix($run, 'READY');
    if (!$device->{online}) {
        check($run, 'first start IOC started with the unit off', state($run)->{connected} == 0, undef);
        $device->{online} = 1;
        wait_connected($run, 1);
    }
    healthy($run, $device->{temperature});
    pause($run, 3);
    # Without the reconnect records the test IOC loads the records of channels 0, 1, 2 and 31 only.
    my @channels = $run->{reapply} ? (0 .. 31) : (0, 1, 2, 31);
    my @types = map { ord(substr($device->{types}, $_, 1)) } @channels;
    my $unit = {channels => join(',', @channels), types => join(',', @types), measure => unpack('H*', $device->{measure})};
    check($run, 'first start unit holds the type the database gives on the channels that have records',
        !grep({ $_ != $type } @types), $unit);
    check($run, 'first start unit holds the open detection the database gives on bank 0',
        (ord(substr($device->{measure}, 0, 1)) & 1) == $detect, $unit);
    my %records = map { $_ => record_values($run, $_) } qw(TEST:T0TCType TEST:T0OpenTCDetect);
    check($run, 'first start type and open detection records hold the database values without alarm',
        abs($records{'TEST:T0TCType'}{value} - ($database ? 1 : 0)) < 0.001
        && abs($records{'TEST:T0OpenTCDetect'}{value} - ($database ? 1 : 0)) < 0.001
        && !grep({ $records{$_}{severity} != 0 || $records{$_}{undefined} } keys %records), \%records);
    check($run, 'first start fixture commands supported', !@{$device->{errors}}, $device->{errors});
    return;
}

# The write-count cases count the type and open detection commands a TC32 receives with the reconnect
# records loaded for the 32 channels, the temperature records loaded with PINI=NO, and a database that gives
# type K and Enable. The reconnect records are the only writer: an IOC start with the unit on (-on) or off
# until after the start (-off), and a recovery in which the unit lost its configuration, must each send one
# type write and one open detection write per channel and leave the unit at type K with detection enabled.
# A put of the value a record already holds must still reach the unit, once.
sub write_counts {
    my ($device, $from) = @_;
    my @frames = @{$device->{traffic}}[$from .. $#{$device->{traffic}}];
    return {type => scalar(grep { $_->{command} == 0x15 } @frames),
        detection => scalar(grep { $_->{command} == 0x19 } @frames),
        types => join(',', map { ord } split //, substr($device->{types}, 0, 32)),
        measure => unpack('H*', $device->{measure})};
}

sub write_count_settled {
    my ($device) = @_;
    return !grep({ ord($_) != 2 } split //, substr($device->{types}, 0, 32))
        && !(ord(substr($device->{measure}, 0, 1)) & 1);
}

sub exercise_write_count {
    my ($run) = @_;
    my $device = $run->{device};
    my $settle = 5;
    read_prefix($run, 'READY');
    if (!$device->{online}) {
        check($run, 'write count IOC started with the unit off', state($run)->{connected} == 0, undef);
        $device->{online} = 1;
        wait_connected($run, 1);
    }
    healthy($run, $device->{temperature});
    pause($run, $settle);
    my $start = write_counts($device, 0);
    check($run, 'write count start writes each type and open detection record once',
        $start->{type} == 32 && $start->{detection} == 32 && write_count_settled($device), $start);
    my $mark = scalar @{$device->{traffic}};
    reconnect_device($run, 1);
    pause($run, $settle);
    my $recovery = write_counts($device, $mark);
    check($run, 'write count recovery writes each type and open detection record once',
        $recovery->{type} == 32 && $recovery->{detection} == 32 && write_count_settled($device), $recovery);
    $mark = scalar @{$device->{traffic}};
    command($run, 'PUT TEST:T0TCType 1');
    command($run, 'PUT TEST:T0OpenTCDetect 1');
    pause($run, 2);
    my $same = write_counts($device, $mark);
    check($run, 'write count put of the held value reaches the unit once',
        $same->{type} == 1 && $same->{detection} == 1, $same);
    check($run, 'write count fixture commands supported', !@{$device->{errors}}, $device->{errors});
    return;
}

# The cold-start cases check the records that are processed once at the start of the IOC: the scale and filter
# of channels 0 and 31, the type and open detection of channel 0, the calibration table of bank 0 and the
# device records. After the first connection, and again after the settle time, every record must hold a
# defined value without alarm and the text records must not be empty, as after an IOC start with the device on.
# All cases load the reconnect records. temperature-cold-start-reapply starts with the device off and no value
# written before the connection; it does not judge the type and open detection, whose first value at a start
# without an autosave file is left to the site. The -values case starts with the device off after the records
# of channels 0 and 31 and the poll sleep were written while the port was disconnected (the value an autosave
# restore or a client gives them) and judges every record. The -online case starts with the device on.
my $COLD_START_SETTLE = 30;
my @COLD_START_RECORDS = qw(TEST:T0Scale TEST:T0Filter TEST:T31Scale TEST:T31Filter TEST:T0TCType
    TEST:T0OpenTCDetect TEST:Bank0CalTable TEST:ModelNumber TEST:PollSleepMS);
my @COLD_START_TEXT_RECORDS = qw(TEST:ModelName TEST:FirmwareVersion);

sub cold_start_snapshot {
    my ($run) = @_;
    my (%snapshot, @unfilled);
    my @unjudged = $run->{case} =~ /-reapply\z/ ? qw(TEST:T0TCType TEST:T0OpenTCDetect) : ();
    for my $record (@COLD_START_RECORDS, @COLD_START_TEXT_RECORDS) {
        my $values = record_values($run, $record);
        my $text = (grep { $_ eq $record } @COLD_START_TEXT_RECORDS) ? string_value($run, $record) : undef;
        my $filled = $values->{severity} == 0 && !$values->{undefined} && (!defined $text || length $text) ? 1 : 0;
        $snapshot{$record} = {severity => $values->{severity}, undefined => $values->{undefined},
            defined $text ? (text => $text) : (value => $values->{value})};
        push @unfilled, $record unless $filled || grep { $_ eq $record } @unjudged;
    }
    return (\%snapshot, \@unfilled);
}

sub exercise_cold_start {
    my ($run) = @_;
    my $device = $run->{device};
    read_prefix($run, 'READY');
    my $online_start = $run->{case} =~ /-online\z/ ? 1 : 0;
    check($run, 'temperature cold start IOC started with the device ' . ($online_start ? 'on' : 'off'),
        state($run)->{connected} == $online_start, undef);
    if ($run->{case} =~ /-values\z/) {
        for my $record (qw(TEST:T0Scale TEST:T31Scale TEST:T0Filter TEST:T31Filter TEST:T0TCType
            TEST:T0OpenTCDetect TEST:PollSleepMS)) {
            command($run, "PUT $record " . ($record =~ /PollSleepMS/ ? 50 : 0));
        }
    }
    if (!$online_start) {
        $device->{measure} = "\x01\x01";
        $device->{online} = 1;
        wait_connected($run, 1);
    }
    healthy($run, $device->{temperature});
    my ($first, $first_unfilled) = cold_start_snapshot($run);
    check($run, 'temperature cold start records observed after the first connection', 1, $first);
    pause($run, $COLD_START_SETTLE);
    my ($settled, $settled_unfilled) = cold_start_snapshot($run);
    check($run, "temperature cold start records hold values without alarm after $COLD_START_SETTLE s",
        !@{$settled_unfilled}, {unfilled => $settled_unfilled, records => $settled});
    return;
}

# Reads the poll time record until it was processed after the given wall-clock time or the recovery timeout
# ends, and returns the last reading, so that an unchanged record is judged instead of ending the case.
sub poll_time_after {
    my ($run, $after) = @_;
    my $deadline = now() + $RECOVERY_TIMEOUT;
    my $reading = record_values($run, $POLL_TIME_RECORD);
    while ($reading->{time} <= $after && now() < $deadline) {
        pause($run, 0.1);
        $reading = record_values($run, $POLL_TIME_RECORD);
    }
    return $reading;
}

# The poll-time case checks the status of the poll duration record of a network TC32: valid while the unit is
# connected, invalid while it is disconnected, valid with a time after the recovery once the unit returns, and
# still valid while a digital input read fails without a connection error. The disconnection and the read
# error are confirmed from the temperature and digital input records before the poll time record is judged.
sub exercise_poll_time {
    my ($run) = @_;
    my $device = $run->{device};
    read_prefix($run, 'READY');
    healthy($run, $device->{temperature});
    my $connected = poll_time_after($run, Time::HiRes::time());
    check($run, 'poll time valid while connected', $connected->{severity} == 0 && $connected->{undefined} == 0
        && $connected->{value} > 0, $connected);

    $device->{fault} = [$DIGITAL_IN_COMMAND, 'eof'];
    my $lost = wait_for($run, sub { my ($state) = @_; return $state->{connected} == 0 && $state->{severity} == 3; });
    pause($run, $POLL_TIME_OFFLINE);
    my $offline = record_values($run, $POLL_TIME_RECORD);
    check($run, 'poll time invalid while disconnected', $offline->{severity} == 3,
        {poll_time => $offline, state => $lost, fault => $device->{faults}[-1]});

    my $restored_at = Time::HiRes::time();
    $device->{online} = 1;
    my $recovered = healthy($run, $device->{temperature});
    my $returned = poll_time_after($run, $offline->{time});
    check($run, 'poll time valid with a time after the recovery', $returned->{severity} == 0
        && $returned->{time} > $restored_at, {poll_time => $returned, restored_at => $restored_at, state => $recovered});

    $device->{fault} = [$DIGITAL_IN_COMMAND, 'bad-size', 1];
    my $failing = wait_for($run, sub {
        my ($state) = @_;
        return $state->{connected} == 1 && $state->{digital_severity} == 3;
    });
    my $read_error = poll_time_after($run, Time::HiRes::time());
    my $still = state($run);
    $device->{fault} = undef;
    check($run, 'poll time valid during a read error without a disconnection', $read_error->{severity} == 0
        && $still->{connected} == 1 && $still->{digital_severity} == 3,
        {poll_time => $read_error, state => $still, exposure => $failing, fault => $device->{faults}[-1]});
    return;
}

# The E-TC cases run the same IOC against the ETC fixture, which has 8 thermocouple channels, one measurement
# byte for the whole unit and no EXP-32. The first connection case checks that the 8 channels are read, the
# sensor case that an E-TC holds the thermocouple type written before the sensor of a channel was disabled
# and enabled again, and the offline case that measCompTemperatureInReconnect.template delivers the types and
# the open detection of the 8 channels at the first connection of an IOC started with the unit off.
my $ETC_CHANNELS = 8;
my $ETC_TEMPERATURE_COMMAND = 0x10;
my $ETC_COLD_JUNCTION_COMMAND = 0x11;
my $ETC_COUNTED_POLLS = 20;

sub etc_healthy {
    my ($run, $value) = @_;
    return wait_for($run, sub {
        my ($state) = @_;
        return $state->{connected} == 1 && $state->{severity} == 0 && $state->{udf} == 0
            && abs($state->{value} - $value) < 0.001;
    });
}

sub etc_request_masks {
    my ($device) = @_;
    my %masks = map { unpack('C', pack('H*', substr($_->{payload}, 0, 2))) => 1 }
        grep { $_->{command} == 0x10 } @{$device->{traffic}};
    return join(',', map { sprintf('%02x', $_) } sort { $a <=> $b } keys %masks);
}

sub exercise_etc_connect {
    my ($run) = @_;
    my $device = $run->{device};
    read_prefix($run, 'READY');
    my $initial = state($run);
    check($run, 'E-TC IOC started with the unit off', $initial->{connected} == 0 && $initial->{severity} == 3, $initial);
    $device->{online} = 1;
    etc_healthy($run, 22.5);
    my @records = map { wait_record($run, "TEST:T$_", 22.5) } 0 .. $ETC_CHANNELS - 1;
    check($run, 'E-TC temperature records of all 8 channels show the fixture value',
        !grep({ abs($_->{value} - 22.5) >= 0.001 || $_->{severity} != 0 || $_->{undefined} } @records), \@records);
    check($run, 'E-TC channels are read with one request',
        etc_request_masks($device) eq 'ff', etc_request_masks($device));
    # An open and a disabled channel in one request are told apart and leave the other channels alone.
    $device->set_open(0);
    $device->set_disabled(1);
    my ($open, $disabled) = (wait_record($run, 'TEST:T0', -9999), wait_record($run, 'TEST:T1', -11111));
    my $other = record_values($run, 'TEST:T2');
    check($run, 'E-TC open channel reads -9999 and stays valid', $open->{value} == -9999
        && $open->{severity} == 0 && $open->{undefined} == 0, $open);
    check($run, 'E-TC disabled channel reads -11111', $disabled->{value} == -11111
        && $disabled->{severity} == 0, $disabled);
    check($run, 'E-TC other channels keep their value beside an open and a disabled channel',
        abs($other->{value} - 22.5) < 0.001 && $other->{severity} == 0, $other);
    $device->clear_channel_values(0, 1);
    check($run, 'E-TC fixture commands supported', !@{$device->{errors}}, $device->{errors});
    print {$run->{input}} "QUIT\n" or die "IOC input write: $!\n";
    wait_exit($run, $EXIT_TIMEOUT) or die "IOC exit deadline exceeded\n";
    check($run, 'E-TC IOC exits normally', $run->{ioc_exit} == 0, $run->{ioc_exit});
    return;
}

sub exercise_etc_sensor {
    my ($run) = @_;
    my $device = $run->{device};
    read_prefix($run, 'READY');
    etc_healthy($run, 22.5);
    check($run, 'E-TC type K written to channel 0',
        command($run, "TC $TC_TYPE_K") eq 'RESULT 0'
        && wait_condition($run, sub { device_type($device, 0) == $TC_TYPE_K; }), unpack('H*', $device->{types}));
    check($run, 'E-TC disabled channel holds type 0',
        command($run, "WRITESET TEMPERATURE_SENSOR $SENSOR_DISABLED") eq 'RESULT 0'
        && wait_condition($run, sub { device_type($device, 0) == 0; }), unpack('H*', $device->{types}));
    check($run, 'E-TC enabled channel holds the type written before',
        command($run, "WRITESET TEMPERATURE_SENSOR $SENSOR_THERMOCOUPLE") eq 'RESULT 0'
        && wait_condition($run, sub { device_type($device, 0) == $TC_TYPE_K; }), unpack('H*', $device->{types}));
    my $type = setting_value($run, 'THERMOCOUPLE_TYPE');
    check($run, 'E-TC type parameter equals the type of the device',
        $type->{status} == 0 && $type->{value} == $TC_TYPE_K, $type);
    my @others = map { device_type($device, $_) } 1 .. $ETC_CHANNELS - 1;
    check($run, 'E-TC other channels keep their type', !grep({ $_ != 1 } @others), \@others);
    check($run, 'E-TC fixture commands supported', !@{$device->{errors}}, $device->{errors});
    return;
}

sub etc_reapply_done {
    my ($device) = @_;
    for my $channel (0 .. $ETC_CHANNELS - 1) {
        return 0 if device_type($device, $channel) != reapply_type($channel) + 1;
    }
    return !(measurement($device, 0) & 1) ? 1 : 0;
}

sub exercise_etc_reapply_offline {
    my ($run) = @_;
    my $device = $run->{device};
    read_prefix($run, 'READY');
    check($run, 'E-TC reapply IOC started with the unit off', state($run)->{connected} == 0, undef);
    my @retained;
    for my $channel (0 .. $ETC_CHANNELS - 1) {
        push @retained, [command($run, "PUT TEST:T${channel}TCType " . reapply_type($channel)),
            command($run, "PUT TEST:T${channel}OpenTCDetect 1")];
    }
    my @lost = grep { $retained[$_][0] !~ /\ARESULT -?\d+ (\d+)\z/ || $1 != reapply_type($_)
        || $retained[$_][1] !~ /\ARESULT -?\d+ 1\z/ } 0 .. $ETC_CHANNELS - 1;
    check($run, 'E-TC reapply records keep their value while the port is disconnected', !@lost, \@retained);
    $device->{measure} = "\x01";
    $device->{online} = 1;
    wait_connected($run, 1);
    my $reached = wait_condition($run, sub { etc_reapply_done($device); }, 30);
    check($run, 'E-TC reapply types of all 8 channels reach the unit at the first connection', $reached,
        {types => unpack('H*', $device->{types}), measure => unpack('H*', $device->{measure})});
    check($run, 'E-TC reapply open detection of the unit is enabled', !(measurement($device, 0) & 1),
        unpack('H*', $device->{measure}));
    check($run, 'E-TC fixture commands supported', !@{$device->{errors}}, $device->{errors});
    return;
}

# The measurement byte of an E-TC holds the open detection in bit 0, set when the detection is disabled, and
# the calibration table in bit 1, set for the field table. The unit has one table and one pair of dates.
my $ETC_OPEN_DETECT_BIT = 1;
my $ETC_CAL_BIT = 2;

# The calibration case reads the table and the dates at the first connection, writes the field table through
# the record of the unit beside a disabled open detection and requires the write to change the calibration bit
# only. It then writes the factory table and requires the calibration bit to be cleared and the disabled open
# detection to stay. AiETc::setCfg_CalTableType of ULDAQ 1.2.2 clears the open detection bit instead, so that
# check fails with a library built before uldaq-env commit df3beb4.
sub exercise_etc_calibration {
    my ($run) = @_;
    my $device = $run->{device};
    read_prefix($run, 'READY');
    etc_healthy($run, 22.5);
    my ($factory_text, $field_text) = (date_text($device->{factory_date}), date_text($device->{field_date}));
    check($run, 'E-TC factory date is the fixture factory date',
        wait_string($run, 'TEST:UnitCalDateFactory', $factory_text) eq $factory_text, $factory_text);
    check($run, 'E-TC field date is the fixture field date',
        wait_string($run, 'TEST:UnitCalDateField', $field_text) eq $field_text, $field_text);
    my $table = setting_value($run, 'CAL_TABLE_TYPE');
    check($run, 'E-TC calibration table read at the first connection is the factory table',
        $table->{status} == 0 && $table->{value} == 1, $table);
    $device->{measure} = chr($ETC_OPEN_DETECT_BIT);
    check($run, 'E-TC field table written from its record sets the calibration bit and keeps the open detection',
        put_ok($run, 'TEST:UnitCalTable', 1)
        && wait_condition($run, sub { measurement($device) & $ETC_CAL_BIT; }) && measurement($device) == ($ETC_OPEN_DETECT_BIT | $ETC_CAL_BIT),
        unpack('H*', $device->{measure}));
    $table = setting_value($run, 'CAL_TABLE_TYPE');
    check($run, 'E-TC calibration table readback follows the field table', $table->{status} == 0 && $table->{value} == 2, $table);
    my $writes = scalar grep({ $_->{command} == 0x17 } @{$device->{traffic}});
    check($run, 'E-TC factory table written from its record reaches the unit',
        put_ok($run, 'TEST:UnitCalTable', 0)
        && wait_condition($run, sub { scalar(grep({ $_->{command} == 0x17 } @{$device->{traffic}})) > $writes; }),
        {before => $writes, after => scalar(grep({ $_->{command} == 0x17 } @{$device->{traffic}}))});
    check($run, 'E-TC factory table written from its record clears the calibration bit and keeps the open detection bit',
        measurement($device) == $ETC_OPEN_DETECT_BIT, unpack('H*', $device->{measure}));
    check($run, 'E-TC fixture commands supported', !@{$device->{errors}}, $device->{errors});
    return;
}

# The calibration-reported cases start with the unit off while it holds the field calibration table (and, for
# the TC32, the 50 Hz mains rejection frequency). The records of these settings must show an alarm before the
# first connection, because the driver holds the factory table and 60 Hz before it has asked the unit, show
# the values that the unit reports once connected, show an alarm again while the unit is off after a loss, and
# show the reported values again when it returns. The E-TC case reads the record of the unit, the TC32 case
# the records of bank 0.
sub exercise_calibration_reported {
    my ($run) = @_;
    my $device = $run->{device};
    my @records = $run->{etc} ? ('TEST:UnitCalTable') : ('TEST:Bank0CalTable', 'TEST:Bank0RejectFreq');
    my $healthy = $run->{etc} ? sub { etc_healthy($run, 22.5); } : sub { healthy($run, $device->{temperature}); };
    my $temperature_command = $run->{etc} ? 0x10 : 0x12;
    my $alarmed = sub { return !grep { record_values($run, $_)->{severity} == 0 } @records; };
    my $reported = sub {
        my %shown = map { $_ => wait_record($run, $_, 1) } @records;
        return (!grep({ abs($shown{$_}{value} - 1) >= 0.001 || $shown{$_}{severity} != 0 || $shown{$_}{undefined} }
            @records), \%shown);
    };
    read_prefix($run, 'READY');
    check($run, 'calibration IOC started with the unit off', state($run)->{connected} == 0, undef);
    my %before = map { $_ => record_values($run, $_) } @records;
    check($run, 'bank setting records show an alarm before the first connection', $alarmed->(), \%before);
    $device->{measure} = $run->{etc} ? chr($ETC_CAL_BIT) : chr($DIAG_CAL_BIT | $DIAG_REJECT_BIT) . "\0";
    $device->{online} = 1;
    wait_connected($run, 1);
    $healthy->();
    my ($ok, $shown) = $reported->();
    check($run, 'bank setting records show the values that the unit reports at the first connection', $ok, $shown);
    my $table = setting_value($run, 'CAL_TABLE_TYPE');
    check($run, 'calibration table parameter is the field table', $table->{status} == 0 && $table->{value} == 2, $table);
    if (!$run->{etc}) {
        my $reject = setting_value($run, 'REJECT_FREQUENCY');
        check($run, 'rejection frequency parameter is 50 Hz', $reject->{status} == 0 && $reject->{value} == 2, $reject);
    }
    $device->{fault} = [$temperature_command, 'eof'];
    wait_connected($run, 0);
    $device->{online} = 0;
    check($run, 'bank setting records show an alarm while the unit is off after a loss',
        wait_condition($run, $alarmed, 5), {map { $_ => record_values($run, $_) } @records});
    $device->{online} = 1;
    wait_connected($run, 1);
    $healthy->();
    ($ok, $shown) = $reported->();
    check($run, 'bank setting records show the reported values again when the unit returns', $ok, $shown);
    check($run, 'calibration fixture commands supported', !@{$device->{errors}}, $device->{errors});
    return;
}

# The calibration cycle case starts with the unit off, writes the field table once connected, lets the unit
# lose its configuration and change its dates in a reconnection, and requires the table to be written back and
# the dates to be read again.
sub exercise_etc_calibration_cycle {
    my ($run) = @_;
    my $device = $run->{device};
    read_prefix($run, 'READY');
    check($run, 'E-TC calibration IOC started with the unit off', state($run)->{connected} == 0, undef);
    $device->{online} = 1;
    wait_connected($run, 1);
    my ($factory_text, $field_text) = (date_text($device->{factory_date}), date_text($device->{field_date}));
    check($run, 'E-TC dates at the first connection are the fixture dates',
        wait_string($run, 'TEST:UnitCalDateFactory', $factory_text) eq $factory_text
        && wait_string($run, 'TEST:UnitCalDateField', $field_text) eq $field_text, {factory => $factory_text, field => $field_text});
    check($run, 'E-TC field table written before the reconnection',
        put_ok($run, 'TEST:UnitCalTable', 1) && wait_condition($run, sub { measurement($device) & $ETC_CAL_BIT; }),
        unpack('H*', $device->{measure}));
    $device->{factory_date} = [22, 5, 6, 7, 8, 9];
    $device->{field_date} = [25, 1, 2, 3, 4, 5];
    $device->{fault} = [0x10, 'eof'];
    wait_for($run, sub { my ($state) = @_; return $state->{connected} == 0; });
    $device->{types} = chr(1) x $ETC_CHANNELS;
    $device->{measure} = "\0";
    $device->{online} = 1;
    wait_connected($run, 1);
    check($run, 'E-TC calibration table is written back after the reconnection',
        wait_condition($run, sub { measurement($device) & $ETC_CAL_BIT; }, 30), unpack('H*', $device->{measure}));
    my $table = setting_value($run, 'CAL_TABLE_TYPE');
    check($run, 'E-TC calibration table readback is the field table after the reconnection',
        $table->{status} == 0 && $table->{value} == 2, $table);
    ($factory_text, $field_text) = (date_text($device->{factory_date}), date_text($device->{field_date}));
    check($run, 'E-TC dates are read again after the reconnection',
        wait_string($run, 'TEST:UnitCalDateFactory', $factory_text) eq $factory_text
        && wait_string($run, 'TEST:UnitCalDateField', $field_text) eq $field_text, {factory => $factory_text, field => $field_text});
    check($run, 'E-TC fixture commands supported', !@{$device->{errors}}, $device->{errors});
    return;
}

# Positions in the fixture traffic, from the given one on, of the temperature requests, which start the
# thermocouple part of an E-TC poll when all channels have one scale.
sub etc_poll_starts {
    my ($device, $from) = @_;
    return grep { $device->{traffic}[$_]{command} == $ETC_TEMPERATURE_COMMAND } $from .. $#{$device->{traffic}};
}

# Number of cold-junction requests in each complete poll from the given position on.
sub etc_cold_junction_counts {
    my ($device, $from) = @_;
    my @starts = etc_poll_starts($device, $from);
    return map {
        my ($first, $next) = @starts[$_, $_ + 1];
        scalar grep { $device->{traffic}[$_]{command} == $ETC_COLD_JUNCTION_COMMAND } $first .. $next - 1;
    } 0 .. $#starts - 1;
}

sub exercise_etc_cold_junction {
    my ($run) = @_;
    my $device = $run->{device};
    my @records = map { "TEST:UnitColdJunction$_" } 0, 1;
    read_prefix($run, 'READY');
    etc_healthy($run, 22.5);
    wait_record($run, $_, $device->{cold_junction}) for @records;

    # Two different values, each in its own record.
    my @expected = (24.25, 33.75);
    $device->set_cold_junction($_, $expected[$_]) for 0, 1;
    my @shown = map { wait_record($run, $records[$_], $expected[$_]) } 0, 1;
    check($run, 'E-TC cold-junction records show the two values of the unit',
        !grep({ abs($shown[$_]{value} - $expected[$_]) >= 0.001 || $shown[$_]{severity} != 0 } 0, 1), \@shown);

    # The wait ends on the number of polls, whatever they carry.
    my $from = @{$device->{traffic}};
    wait_condition($run, sub { etc_poll_starts($device, $from) > $ETC_COUNTED_POLLS; });
    my @counts = etc_cold_junction_counts($device, $from);
    check($run, 'E-TC poll reads the cold junctions with two requests',
        @counts >= $ETC_COUNTED_POLLS && !grep({ $_ != 2 } @counts), \@counts);

    # A failure that lasts: the first request of a poll fails and no second one follows. The polls are
    # judged from the first one that starts after the fixture recorded the fault.
    my $mark = scalar @{$run->{driver_lines}};
    my $faults = @{$device->{faults}};
    $device->{fault} = [$ETC_COLD_JUNCTION_COMMAND, 'bad-size', 1];
    wait_condition($run, sub { @{$device->{faults}} > $faults; }) or die "cold-junction fault not reached\n";
    $from = @{$device->{traffic}};
    wait_condition($run, sub { etc_poll_starts($device, $from) > $ETC_COUNTED_POLLS; });
    @counts = etc_cold_junction_counts($device, $from);
    my @failed = map { record_values($run, $_) } @records;
    my ($state, $temperature) = (state($run), record_values($run, 'TEST:T0'));
    my @starts = grep { /Calling TIn cold junction/ } driver_lines_since($run, $mark);
    check($run, 'E-TC failed cold-junction read ends at its first request and marks both records only',
        @counts >= $ETC_COUNTED_POLLS && !grep({ $_ != 1 } @counts) && !grep({ $_->{severity} != 3 } @failed)
        && $state->{connected} == 1 && $temperature->{severity} == 0 && abs($temperature->{value} - 22.5) < 0.001
        && @starts == 1,
        {requests => \@counts, cold_junction => \@failed, state => $state, temperature => $temperature, lines => \@starts});

    @expected = (26.5, 35.5);
    $device->set_cold_junction($_, $expected[$_]) for 0, 1;
    $device->{fault} = undef;
    @shown = map { wait_record($run, $records[$_], $expected[$_]) } 0, 1;
    wait_condition($run, sub { grep { /Cold junction read returned to normal/ } driver_lines_since($run, $mark); });
    my @ends = grep { /Cold junction read returned to normal/ } driver_lines_since($run, $mark);
    check($run, 'E-TC cold-junction records recover with the new values and report it once', @ends == 1
        && !grep({ abs($shown[$_]{value} - $expected[$_]) >= 0.001 || $shown[$_]{severity} != 0 } 0, 1),
        {records => \@shown, lines => \@ends});

    # A connection lost at a cold-junction request. The lines are read after the reconnection, so a wrong
    # line of the loss has arrived by then.
    $mark = scalar @{$run->{driver_lines}};
    $faults = @{$device->{faults}};
    $device->{fault} = [$ETC_COLD_JUNCTION_COMMAND, 'eof'];
    wait_condition($run, sub { @{$device->{faults}} > $faults; }) or die "cold-junction fault not reached\n";
    my $disconnected = wait_condition($run, sub { state($run)->{connected} == 0; });
    my @lost = map { record_values($run, $_) } @records;
    $device->{online} = 1;
    etc_healthy($run, 22.5);
    @shown = map { wait_record($run, $records[$_], $expected[$_]) } 0, 1;
    my @lines = driver_lines_since($run, $mark);
    check($run, 'E-TC connection lost at a cold-junction request disconnects the port without a cold-junction error',
        $disconnected && !grep({ $_->{severity} != 3 } @lost) && !grep({ /Calling TIn cold junction/ } @lines)
        && !grep({ abs($shown[$_]{value} - $expected[$_]) >= 0.001 || $shown[$_]{severity} != 0 } 0, 1),
        {disconnected => $disconnected, lost => \@lost, recovered => \@shown, lines => \@lines});
    check($run, 'E-TC fixture commands supported', !@{$device->{errors}}, $device->{errors});
    print {$run->{input}} "QUIT\n" or die "IOC input write: $!\n";
    wait_exit($run, $EXIT_TIMEOUT) or die "IOC exit deadline exceeded\n";
    check($run, 'E-TC IOC exits normally', $run->{ioc_exit} == 0, $run->{ioc_exit});
    return;
}

# Number of polls since a position in the fixture traffic, counted by the reads of one analog input that
# keeps a supported range; the library sends no request for an input whose range it refuses. A
# request numbers the differential channels from 8.
sub analog_polls {
    my ($device, $from, $address) = @_;
    return scalar grep {
        my $request = $device->{traffic}[$_];
        $request->{command} == $ANALOG_IN_COMMAND && (unpack('C', pack('H*', $request->{payload})) & 7) == $address;
    } $from .. $#{$device->{traffic}};
}

sub wait_analog_polls {
    my ($run, $count) = @_;
    my $device = $run->{device};
    my $from = @{$device->{traffic}};
    wait_condition($run, sub { analog_polls($device, $from, $ANALOG_HEALTHY) > $count; }, $ANALOG_POLL_TIMEOUT)
        or die "analog polls deadline exceeded\n";
    return;
}

sub set_ranges {
    my ($run, $range, @addresses) = @_;
    for my $address (@addresses) {
        my $result = command($run, "RANGE $address $range");
        die "range of analog input $address: $result\n" unless $result eq 'RESULT 0';
    }
    return;
}

# The channels that the driver's lines of refused analog reads, or of their return to normal, name.
sub refused_channels { return join ',', map { /Calling AIn channel (\d+), err=$ANALOG_REFUSED_CODE\b/ ? $1 : () } @_; }
sub normal_channels { return join ',', map { /Analog input channel (\d+) read returned to normal/ ? $1 : () } @_; }

sub exercise_analog_read_error {
    my ($run) = @_;
    my $device = $run->{device};
    my ($first, $second) = (0, 1);
    read_prefix($run, 'READY', 15);
    wait_connected($run, 1);
    $device->{analog_raw} = {$first => 10000, $second => 20000, $ANALOG_HEALTHY => 30000};
    configure_analog($run);
    wait_analog($run, $first, 10000);
    wait_analog($run, $second, 20000);

    my $mark = scalar @{$run->{driver_lines}};
    set_ranges($run, $RANGE_UNSUPPORTED, $first, $second);
    wait_analog_polls($run, $READ_ERROR_POLLS);
    my @lines = driver_lines_since($run, $mark);
    my $healthy = wait_analog($run, $ANALOG_HEALTHY, 30000, undef, 1);
    my @failed = map { analog_snapshot($run, $_) } $first, $second;
    my $connected = command($run, 'CONNECTED', 'CONNECTED');
    check($run, 'analog read error reported once per channel beside a valid channel',
        @lines == 2 && refused_channels(@lines) eq "$first,$second" && !grep({ $_->{severity} != 3 } @failed)
        && $healthy->{severity} == 0 && $connected eq 'CONNECTED 1',
        {count => scalar(@lines), lines => [@lines[0 .. ($#lines < 3 ? $#lines : 3)]], failed => \@failed,
         healthy => $healthy, connected => $connected});

    # Each wait for more polls ends on the number of polls, so a line that comes too often has been printed.
    $mark = scalar @{$run->{driver_lines}};
    $device->{analog_raw}{$first} = 11000;
    set_ranges($run, $RANGE_10V, $first);
    my $recovered = wait_analog($run, $first, 11000);
    wait_analog_polls($run, $ANALOG_SETTLE_POLLS);
    @lines = driver_lines_since($run, $mark);
    my $message = last_message($run);
    my $still = analog_snapshot($run, $second);
    check($run, 'first analog channel reports its return to normal once while the other still fails',
        @lines == 1 && normal_channels(@lines) eq $first && $still->{severity} == 3
        && $message->{text} =~ /Calling AIn channel $second/, {lines => \@lines, message => $message, other => $still});

    $device->{analog_raw}{$second} = 21000;
    set_ranges($run, $RANGE_10V, $second);
    wait_analog($run, $second, 21000);
    wait_analog_polls($run, $ANALOG_SETTLE_POLLS);
    my @all = grep { /returned to normal/ && !/Device returned/ } driver_lines_since($run, $mark);
    $message = last_message($run);
    check($run, 'both analog channels report their return to normal once and the message clears',
        normal_channels(@all) eq "$first,$second" && $message->{status} == 0 && $message->{text} eq '',
        {lines => \@all, message => $message});

    # A reconnect while both channels fail starts their state over. The loss itself has another error code.
    $mark = scalar @{$run->{driver_lines}};
    set_ranges($run, $RANGE_UNSUPPORTED, $first, $second);
    wait_analog_polls($run, $ANALOG_SETTLE_POLLS);
    die "analog reads were not refused before the reconnect\n"
        unless refused_channels(driver_lines_since($run, $mark)) eq "$first,$second";
    $mark = scalar @{$run->{driver_lines}};
    $device->{fault} = [$ANALOG_IN_COMMAND, 'eof'];
    wait_connected($run, 0);
    $device->{online} = 1;
    wait_connected($run, 1);
    wait_analog_polls($run, $ANALOG_SETTLE_POLLS);
    @lines = driver_lines_since($run, $mark);
    check($run, 'analog read error reported again once per channel after a reconnect',
        refused_channels(@lines) eq "$first,$second", \@lines);
    check($run, 'analog read error fixture commands supported', !@{$device->{errors}}, $device->{errors});
    print {$run->{input}} "QUIT\n" or die "IOC input write: $!\n";
    wait_exit($run, $EXIT_TIMEOUT) or die "IOC exit deadline exceeded\n";
    check($run, 'analog read error IOC exits normally', $run->{ioc_exit} == 0, $run->{ioc_exit});
    return;
}

sub exercise_diagnostics {
    my ($run) = @_;
    my $device = $run->{device};
    read_prefix($run, 'READY');
    healthy($run, 22.5);
    my @factory = map { [@$_] } @{$device->{factory_dates}};
    my @field = map { [@$_] } @{$device->{field_dates}};

    # One cold-junction request for all 32 channels in every poll.
    my $from = now();
    pause($run, $DIAG_WINDOW);
    my $window = diagnostic_polls($device, $from, now());
    check($run, 'temperature diagnostics one cold-junction request per poll', $window->{polls} >= $DIAG_MIN_POLLS
        && abs($window->{requests} - $window->{polls}) <= 1 && $window->{masks} eq $DIAG_MASKS,
        $window);

    # The cold-junction records show the fixture's value of each channel and follow a change.
    $device->set_cold_junction(0, 24.25);
    $device->set_cold_junction(31, 33.75);
    my ($first, $last) = (wait_record($run, 'TEST:T0ColdJunction', 24.25), wait_record($run, 'TEST:T31ColdJunction', 33.75));
    check($run, 'temperature diagnostics cold-junction records show the fixture values',
        abs($first->{value} - 24.25) < 0.001 && abs($last->{value} - 33.75) < 0.001
        && $first->{severity} == 0 && $last->{severity} == 0, {channel0 => $first, channel31 => $last});
    $device->set_cold_junction(0, 25.5);
    $device->set_cold_junction(31, 34.5);
    ($first, $last) = (wait_record($run, 'TEST:T0ColdJunction', 25.5), wait_record($run, 'TEST:T31ColdJunction', 34.5));
    check($run, 'temperature diagnostics cold-junction records follow a change',
        abs($first->{value} - 25.5) < 0.001 && abs($last->{value} - 34.5) < 0.001, {channel0 => $first, channel31 => $last});
    my $temperature = record_values($run, 'TEST:T0');
    check($run, 'temperature diagnostics temperature records are not changed by the cold junction',
        abs($temperature->{value} - 22.5) < 0.001 && $temperature->{severity} == 0, $temperature);

    # The dates read at the first connection are the fixture's: the field date is the 60 Hz one.
    my ($factory_text, $field_text) = (date_text($factory[0]), date_text($field[0]));
    check($run, 'temperature diagnostics factory date is the fixture factory date',
        wait_string($run, 'TEST:Bank0CalDateFactory', $factory_text) eq $factory_text, $factory_text);
    check($run, 'temperature diagnostics field date is the fixture 60 Hz field date',
        wait_string($run, 'TEST:Bank0CalDateField', $field_text) eq $field_text, $field_text);

    # Each setting changes only its own bit of the measurement byte, beside an open detection set before.
    check($run, 'temperature diagnostics open detection written', command($run, 'OTD 0') eq 'RESULT 0'
        && measurement($device) == $DIAG_OPEN_DETECT_BIT, unpack('H*', $device->{measure}));
    check($run, 'temperature diagnostics rejection frequency set from its record', put_ok($run, 'TEST:Bank0RejectFreq', 1)
        && wait_condition($run, sub { measurement($device) == ($DIAG_OPEN_DETECT_BIT | $DIAG_REJECT_BIT); }),
        unpack('H*', $device->{measure}));
    check($run, 'temperature diagnostics calibration table set from its record', put_ok($run, 'TEST:Bank0CalTable', 1)
        && wait_condition($run, sub {
            measurement($device) == ($DIAG_OPEN_DETECT_BIT | $DIAG_REJECT_BIT | $DIAG_CAL_BIT); }),
        unpack('H*', $device->{measure}));
    my ($reject, $table) = (setting_value($run, 'REJECT_FREQUENCY'), setting_value($run, 'CAL_TABLE_TYPE'));
    check($run, 'temperature diagnostics settings read back', $reject->{status} == 0 && $reject->{value} == 2
        && $table->{status} == 0 && $table->{value} == 2 && measurement($device, 1) == 0,
        {rejection => $reject, table => $table, expansion => measurement($device, 1)});
    my $held = string_value($run, 'TEST:Bank0CalDateField');
    check($run, 'temperature diagnostics field date does not follow a setting without a reconnect',
        $held eq $field_text, {field => $held, expected => $field_text});

    # A reconnect after which the device lost its configuration: the settings come back and both dates
    # are read again; ULDAQ picks the field date from the rejection frequency the device reports at the
    # connection, which is 60 Hz, although 50 Hz is restored afterwards.
    my @changed_factory = ([22, 5, 6, 7, 8, 9], $factory[1]);
    my @changed_field = ([25, 1, 2, 3, 4, 5], $field[1], $field[2], $field[3]);
    $device->set_calibration_dates(factory => \@changed_factory, field => \@changed_field);
    reconnect_device($run, 1);
    check($run, 'temperature diagnostics settings are written again after a reconnect that lost them',
        wait_condition($run, sub {
            measurement($device) == ($DIAG_OPEN_DETECT_BIT | $DIAG_REJECT_BIT | $DIAG_CAL_BIT); }),
        unpack('H*', $device->{measure}));
    ($reject, $table) = (setting_value($run, 'REJECT_FREQUENCY'), setting_value($run, 'CAL_TABLE_TYPE'));
    check($run, 'temperature diagnostics readbacks come back after the reconnect', $reject->{value} == 2
        && $table->{value} == 2, {rejection => $reject, table => $table});
    ($factory_text, $field_text) = (date_text($changed_factory[0]), date_text($changed_field[0]));
    check($run, 'temperature diagnostics factory date is read again after a reconnect',
        wait_string($run, 'TEST:Bank0CalDateFactory', $factory_text) eq $factory_text, $factory_text);
    check($run, 'temperature diagnostics field date stays the 60 Hz date after a reconnect that lost the settings',
        wait_string($run, 'TEST:Bank0CalDateField', $field_text) eq $field_text, $field_text);

    # A reconnect after which the device kept its configuration: the field date becomes the 50 Hz date.
    reconnect_device($run, 0);
    $field_text = date_text($changed_field[1]);
    check($run, 'temperature diagnostics field date becomes the 50 Hz date after a reconnect that kept the settings',
        wait_string($run, 'TEST:Bank0CalDateField', $field_text) eq $field_text, $field_text);

    # A value other than the two valid ones is rejected before the device is touched.
    my ($writes, $byte) = (config_writes($device), measurement($device));
    my @results = map { command($run, "WRITESET $_->[0] $_->[1]") }
        (['REJECT_FREQUENCY', 0], ['REJECT_FREQUENCY', 3], ['CAL_TABLE_TYPE', 0], ['CAL_TABLE_TYPE', 3]);
    ($reject, $table) = (setting_value($run, 'REJECT_FREQUENCY'), setting_value($run, 'CAL_TABLE_TYPE'));
    check($run, 'temperature diagnostics invalid values are rejected', !grep({ $_ eq 'RESULT 0' } @results)
        && config_writes($device) == $writes && measurement($device) == $byte
        && $reject->{value} == 2 && $table->{value} == 2,
        {results => \@results, writes => config_writes($device) - $writes, byte => measurement($device)});

    # A failed cold-junction read marks only the cold-junction records and is reported once.
    my $mark = scalar @{$run->{driver_lines}};
    $device->{fault} = [0x13, 'bad-size', 1];
    pause($run, $DIAG_FAILURE_WINDOW);
    my ($failed_first, $failed_last) = (record_values($run, 'TEST:T0ColdJunction'), record_values($run, 'TEST:T31ColdJunction'));
    my $failed_state = state($run);
    my $failed_temperature = record_values($run, 'TEST:T0');
    my @starts = grep { /Calling TIn cold junction/ } driver_lines_since($run, $mark);
    my $message = last_message($run);
    check($run, 'temperature diagnostics a failed cold-junction read marks only the cold-junction records',
        $failed_first->{severity} == 3 && $failed_last->{severity} == 3 && $failed_state->{connected} == 1
        && $failed_state->{severity} == 0 && $failed_state->{severity31} == 0
        && abs($failed_temperature->{value} - 22.5) < 0.001 && $failed_temperature->{severity} == 0,
        {cold_junction => [$failed_first->{severity}, $failed_last->{severity}], state => $failed_state});
    check($run, 'temperature diagnostics a persistent cold-junction failure is reported once', @starts == 1, [@starts]);
    check($run, 'temperature diagnostics LAST_ERROR_MESSAGE names the cold junction',
        $message->{status} == 0 && ($message->{text} =~ /cold junction/i ? 1 : 0), $message);
    $device->{fault} = undef;
    wait_record($run, 'TEST:T0ColdJunction', 25.5);
    healthy($run, 22.5);
    pause($run, $DIAG_SETTLE);
    my @ends = grep { /Cold junction read returned to normal/ } driver_lines_since($run, $mark);
    $message = last_message($run);
    check($run, 'temperature diagnostics the cold-junction records recover and report it once', @ends == 1
        && record_values($run, 'TEST:T0ColdJunction')->{severity} == 0 && $message->{text} eq '',
        {ends => [@ends], message => $message});
    check($run, 'temperature diagnostics fixture commands supported', !@{$device->{errors}}, $device->{errors});
    print {$run->{input}} "QUIT\n" or die "IOC input write: $!\n";
    wait_exit($run, $EXIT_TIMEOUT) or die "IOC exit deadline exceeded\n";
    check($run, 'temperature diagnostics IOC exits normally', $run->{ioc_exit} == 0, $run->{ioc_exit});
    return;
}

sub digital_window {
    my ($run) = @_;
    my $device = $run->{device};
    check($run, 'set digital observation interval',
        command($run, "POLL $DIGITAL_POLL_MS") eq 'RESULT 0', $DIGITAL_POLL_MS);
    my $cursor = @{$device->{traffic}};
    my $deadline = now() + $RECOVERY_TIMEOUT;
    while (now() < $deadline) {
        pump($run, 0.02);
        while ($cursor < @{$device->{traffic}}) {
            my $request = $device->{traffic}[$cursor++];
            next unless $request->{command} == 0x12;
            my (undef, undef, $channels) = unpack('CCV', pack('H*', $request->{payload}));
            next unless $channels & 0x80000000;
            # A network TC32 ends its poll with the cold-junction request, which belongs to this poll and
            # must come before the window starts.
            my $until = now() + 1;
            while (now() < $until && $cursor >= @{$device->{traffic}}) { pump($run, 0.005); }
            $cursor++ if $cursor < @{$device->{traffic}} && $device->{traffic}[$cursor]{command} == 0x13;
            my $observed = state($run);
            check($run, 'digital observation starts after a healthy poll',
                $observed->{connected} == 1 && $observed->{severity} == 0
                && $observed->{severity31} == 0 && $observed->{digital_severity} == 0
                && $observed->{digital_value} == 1, {state => $observed, request => $request});
            return {time => $request->{time}, cursor => scalar @{$device->{traffic}}, state => $observed};
        }
    }
    die "digital observation poll deadline exceeded\n";
}

sub digital_observation {
    my ($run, $window) = @_;
    my $observed = state($run);
    my $deadline = now() + 1;
    while (!$observed->{connected} && now() < $deadline
        && ($observed->{severity} != 3 || $observed->{severity31} != 3
            || $observed->{digital_severity} != 3)) {
        pause($run, 0.01);
        $observed = state($run);
    }
    my @traffic = @{$run->{device}{traffic}}[$window->{cursor} .. $#{$run->{device}{traffic}}];
    my $elapsed = now() - $window->{time};
    check($run, 'digital failure observed before another poll',
        $elapsed < $DIGITAL_POLL_MS / 1000
        && !grep({ $_->{command} == 0x00 || $_->{command} == 0x12 } @traffic),
        {elapsed => $elapsed, requests => \@traffic, state => $observed});
    return ($observed, \@traffic);
}

sub digital_policy {
    my ($run) = @_;
    my $device = $run->{device};
    my $connections = $device->{connections};
    $device->{online} = 1;
    my $deadline = now() + $POLICY_WINDOW;
    my $unchanged = 1;
    while (now() < $deadline) {
        my $observed = state($run);
        $unchanged = 0 if $observed->{connected};
        pause($run, 0.1);
    }
    check($run, 'digital autoconnect off prevents recovery',
        $unchanged && $device->{connections} == $connections,
        {seconds => $POLICY_WINDOW, connections => $device->{connections}});
    check($run, 'digital disable port', command($run, 'ENABLE 0') eq 'RESULT 0', 'ENABLE 0');
    check($run, 'digital enable autoconnect', command($run, 'AUTO 1') eq 'RESULT 0', 'AUTO 1');
    $deadline = now() + $POLICY_WINDOW;
    $unchanged = 1;
    while (now() < $deadline) {
        my $observed = state($run);
        $unchanged = 0 if $observed->{connected};
        pause($run, 0.1);
    }
    my $requests = $device->{requests};
    my $result = command($run, 'DOUT 3 ffffffff');
    check($run, 'digital disabled port prevents recovery and writes',
        $unchanged && $device->{connections} == $connections
        && $result eq 'RESULT 5' && $device->{requests} == $requests,
        {seconds => $POLICY_WINDOW, result => $result, connections => $device->{connections},
         requests_before => $requests, requests_after => $device->{requests}});
    check($run, 'digital enable port', command($run, 'ENABLE 1') eq 'RESULT 0', 'ENABLE 1');
    return;
}

sub exercise_digital {
    my ($run) = @_;
    my $device = $run->{device};
    read_prefix($run, 'READY');
    my $initial = state($run);
    check($run, 'digital offline startup', $initial->{connected} == 0, $initial);
    $device->{online} = 1;
    healthy($run, $device->{temperature});
    check($run, 'digital output direction', command($run, 'DIR ffffffff ffffffff') eq 'RESULT 0',
        $device->{digital_out});
    my $cursor = @{$device->{traffic}};
    my $result = command($run, 'DOUT a5a5a5a5 ffffffff');
    my @writes = grep { $_->{command} == 0x03 }
        @{$device->{traffic}}[$cursor .. $#{$device->{traffic}}];
    check($run, 'digital full-port write reaches device', $result eq 'RESULT 0'
        && @writes == 1 && $writes[0]{payload} eq '01a5a5a5a5'
        && $device->{digital_out}[0] == 0xa5a5a5a5, {result => $result, requests => \@writes});

    my $case = $run->{case};
    if ($case eq 'digital-policy' || $case eq 'digital-bits') {
        check($run, 'digital disable autoconnect', command($run, 'AUTO 0') eq 'RESULT 0', 'AUTO 0');
    }
    my $window = digital_window($run);
    my $mode = $case eq 'digital-control' ? 'bad-size' : $case eq 'digital-bits' ? 'drop' : 'eof';
    my $faults = @{$device->{faults}};
    $device->{fault} = [0x03, $mode];
    my $started = now();
    $result = command($run, $case eq 'digital-bits' ? 'DOUT 3 3' : 'DOUT 3 ffffffff');
    my $duration = now() - $started;
    my ($observed, $traffic) = digital_observation($run, $window);
    check($run, 'digital fault reaches selected write', !defined($device->{fault})
        && @{$device->{faults}} == $faults + 1 && $device->{faults}[-1][0] == 0x03
        && $device->{faults}[-1][1] eq $mode,
        {fault => $device->{faults}[-1], duration => $duration, result => $result});

    if ($case eq 'digital-control') {
        my ($fault) = grep { ($_->{fault} // '') eq 'bad-size' } @$traffic;
        my $reply = pack('H*', $fault->{reply});
        my ($start, $code, $frame, $status, $length) = unpack('CCCCv', $reply);
        check($run, 'digital non-transport response is complete', length($reply) == 8
            && $start == 0xdb && $code == 0x83 && $frame == $fault->{frame}
            && $status == 0 && $length == 1 && unpack('%32C*', $reply) % 256 == 255, $fault);
        check($run, 'digital non-transport error keeps connection', $result eq 'RESULT 3'
            && $observed->{connected} == 1 && $observed->{severity} == 0
            && $observed->{digital_severity} == 0
            && scalar(grep { /writeUInt32Digital.*err=9\b/ } @{$run->{diagnostics}}),
            {result => $result, state => $observed, diagnostics => $run->{diagnostics}});
        $result = command($run, 'DOUT 5 ffffffff');
        check($run, 'digital write succeeds after non-transport error', $result eq 'RESULT 0'
            && $device->{digital_out}[0] == 5, {result => $result, device => $device->{digital_out}});
    } else {
        if ($case eq 'digital-bits') {
            check($run, 'digital bit response timeout reaches driver', $duration >= 3
                && $duration < $DIGITAL_POLL_MS / 1000 && $device->{online}
                && scalar(grep { /writeUInt32Digital.*err=(?:7|103)\b/ } @{$run->{diagnostics}}),
                {duration => $duration, result => $result, requests => $traffic, diagnostics => $run->{diagnostics}});
        }
        my $name = $case eq 'digital-bits' ? 'digital bit write preserves transport error'
                                         : 'digital word error disconnects immediately';
        check($run, $name, $result eq 'RESULT 3' && $observed->{connected} == 0
            && $observed->{severity} == 3 && $observed->{severity31} == 3
            && $observed->{digital_severity} == 3
            && $observed->{value} == $window->{state}{value}
            && $observed->{value31} == $window->{state}{value31}
            && $observed->{digital_value} == $window->{state}{digital_value},
            {result => $result, state => $observed, baseline => $window->{state}, requests => $traffic});
        if ($case eq 'digital-bits') {
            check($run, 'digital bit write stops after first error', @$traffic == 2
                && $traffic->[0]{command} == 0x02 && $traffic->[1]{command} == 0x03, $traffic);
            check($run, 'digital restore autoconnect', command($run, 'AUTO 1') eq 'RESULT 0', 'AUTO 1');
        }
        if ($case eq 'digital-policy') { digital_policy($run); }
        else { $device->{online} = 1; }
        my $recovered = wait_for($run, sub {
            my ($state) = @_;
            return $state->{connected} == 1 && $state->{severity} == 0 && $state->{severity31} == 0
                && $state->{digital_severity} == 0;
        });
        check($run, 'digital recovery restores valid inputs',
            $recovered->{value} == $window->{state}{value}
            && $recovered->{value31} == $window->{state}{value31}
            && $recovered->{digital_value} == $window->{state}{digital_value}, $recovered);
    }
    check($run, 'digital fixture commands supported', !@{$device->{errors}}, $device->{errors});
    print {$run->{input}} "QUIT\n" or die "IOC input write: $!\n";
    wait_exit($run, $EXIT_TIMEOUT) or die "IOC exit deadline exceeded\n";
    check($run, 'digital IOC exits normally', $run->{ioc_exit} == 0, $run->{ioc_exit});
    return;
}

sub wait_exit {
    my ($run, $timeout) = @_;
    my $deadline = now() + $timeout;
    while (now() < $deadline) {
        if (reap($run)) { pump($run, 0); return 1; }
        pump($run, 0.02);
    }
    return reap($run);
}

sub exercise {
    my ($run) = @_;
    my $device = $run->{device};
    read_prefix($run, 'READY');
    my $initial = state($run);
    check($run, 'offline record initialized', $initial->{pact} == 0 && $initial->{connected} == 0
        && $initial->{auto} == 1 && $initial->{severity} == 3, $initial);
    $device->{online} = 1;
    check($run, 'offline startup recovers', 1, healthy($run, 22.5));
    tc_write_failures($run);
    my $result = command($run, 'TC 2');
    check($run, 'TC configuration write', $result eq 'RESULT 0', ord(substr($device->{types}, 0, 1)));
    $result = command($run, 'OTD31 0');
    check($run, 'bank configuration write', $result eq 'RESULT 0', unpack('H*', $device->{measure}));
    $result = command($run, 'OTD 1');
    check($run, 'open detection write', $result eq 'RESULT 0', unpack('H*', $device->{measure}));
    check($run, 'settings reached device', ord(substr($device->{types}, 0, 1)) == 2
        && !(ord(substr($device->{measure}, 0, 1)) & 1),
        {tc => ord(substr($device->{types}, 0, 1)), measurement => unpack('H*', $device->{measure})});

    for my $fault (['eof', 0x12], ['short', 0x00], ['timeout', 0x12]) {
        my ($mode, $command_id) = @$fault;
        my $baseline = state($run);
        $device->{fault} = [$command_id, $mode];
        my $failed = wait_for($run, sub {
            my ($state) = @_;
            return $state->{connected} == 0 && $state->{severity} == 3 && $state->{severity31} == 3;
        });
        check($run, "$mode preserves last valid value",
            abs($failed->{value} - $baseline->{value}) < 0.001
            && abs($failed->{value31} - $baseline->{value31}) < 0.001, $failed);
        check($run, "$mode reached transport", !defined($device->{fault})
            && $device->{faults}[-1][1] eq $mode, $device->{faults}[-1]);
        if ($mode eq 'timeout') {
            my $elapsed = now() - $device->{faults}[-1][2];
            check($run, 'timeout before fixture closes socket', $elapsed >= 3 && $elapsed < 10, $elapsed);
        }
        $device->{types} = chr(1) x 64;
        $device->{measure} = "\x01\x01";
        $device->{temperature} += 1.25;
        $device->{online} = 1;
        check($run, "$mode reconnects", 1, healthy($run, $device->{temperature}));
        # The driver writes neither the type nor the open detection at a connection; without the reconnect
        # records the unit keeps the configuration it lost.
        check($run, "$mode leaves the type and open detection to the records", ord(substr($device->{types}, 0, 1)) == 1
            && (ord(substr($device->{measure}, 0, 1)) & 1),
            {tc => ord(substr($device->{types}, 0, 1)), measurement => unpack('H*', $device->{measure})});
    }

    check($run, 'disable autoconnect', command($run, 'AUTO 0') eq 'RESULT 0', 'AUTO 0');
    $device->{fault} = [0x00, 'eof'];
    wait_for($run, sub { my ($state) = @_; return $state->{connected} == 0 && $state->{severity} == 3; });
    my $connections = $device->{connections};
    $device->{online} = 1;
    my $deadline = now() + 6;
    while (now() < $deadline) {
        my $observed = state($run);
        die "autoconnect disabled but connected\n" if $observed->{connected} != 0;
        pause($run, 0.1);
    }
    check($run, 'autoconnect off prevents retries', $device->{connections} == $connections, $device->{connections});
    check($run, 'enable autoconnect', command($run, 'AUTO 1') eq 'RESULT 0', 'AUTO 1');
    check($run, 'autoconnect on recovers', 1, healthy($run, $device->{temperature}));

    check($run, 'disable port', command($run, 'ENABLE 0') eq 'RESULT 0', 'ENABLE 0');
    my $requests = $device->{requests};
    pause($run, 0.5);
    check($run, 'disabled port stops polling', $device->{requests} == $requests, $device->{requests});
    check($run, 'enable port', command($run, 'ENABLE 1') eq 'RESULT 0', 'ENABLE 1');
    $device->{temperature} += 1.25;
    check($run, 'enabled port resumes polling', 1, healthy($run, $device->{temperature}));
    check($run, 'fixture commands supported', !@{$device->{errors}}, $device->{errors});
    print {$run->{input}} "QUIT\n" or die "IOC input write: $!\n";
    wait_exit($run, $EXIT_TIMEOUT) or die "IOC exit deadline exceeded\n";
    check($run, 'IOC exits normally', $run->{ioc_exit} == 0, $run->{ioc_exit});
    return;
}

sub finalize {
    my ($run) = @_;
    if ($run->{pid} && !reap($run)) {
        kill 'TERM', $run->{pid};
        if (!wait_exit($run, $EXIT_TIMEOUT)) {
            kill 'KILL', $run->{pid};
            wait_exit($run, $EXIT_TIMEOUT) or die "IOC could not be reaped\n";
        }
    }
    $run->{device}->close() if $run->{device};
    $run->{device2}->close() if $run->{device2};
    for my $name (qw(input output)) {
        close($run->{$name}) or die "IOC $name: close: $!\n" if $run->{$name};
    }
    my $device = $run->{device};
    my $second = $run->{device2};
    my $evidence = {checks => $run->{checks}, faults => $device ? $device->{faults} : [],
        fixture_errors => $device ? $device->{errors} : [], ioc_exit => $run->{ioc_exit},
        case => $run->{case}, diagnostics => $run->{diagnostics},
        traffic => $device ? $device->{traffic} : [],
        discovery => $device ? $device->{discovery_requests} : []};
    if ($second) {
        $evidence->{second_device} = {faults => $second->{faults}, fixture_errors => $second->{errors},
            traffic => $second->{traffic}, discovery => $second->{discovery_requests}};
    }
    my $path = "$run->{log_path}.json";
    open(my $out, '>:raw', $path) or die "$path: $!\n";
    print {$out} $JSON->pretty->indent_length(2)->encode($evidence) or die "$path: write: $!\n";
    close($out) or die "$path: close: $!\n";
    close($run->{log}) or die "$run->{log_path}: close: $!\n";
    return;
}

sub main {
    my (@args) = @_;
    my $help;
    my $case = 'reconnect';
    Getopt::Long::Configure('no_auto_abbrev', 'no_ignore_case');
    GetOptionsFromArray(\@args, 'help' => \$help, 'case=s' => \$case)
        or pod2usage(-exitval => 2, -verbose => 0);
    pod2usage(-exitval => 0, -verbose => 1) if $help;
    pod2usage(-exitval => 2, -message => "Unknown case: $case") unless $CASES{$case};
    pod2usage(-exitval => 2, -message => 'Expected IOC, DBD, template and log paths') unless @args == 4;
    my ($executable, $dbd, $template, $log_path) = @args;
    my $run = {checks => [], lines => [], diagnostics => [], driver_lines => [], buffer => '',
        log_path => $log_path, ioc_exit => undef, case => $case};
    open($run->{log}, '>:raw', $log_path) or die "$log_path: $!\n";
    $run->{log}->autoflush(1);
    STDOUT->autoflush(1);
    my $success = eval {
        ($run->{family}, $run->{model}, $run->{startup}) = $case =~ /\A(enum|bounds)-(tc32|e1608)-(online|offline|init)\z/;
        if ($case =~ /\Amac-/) { setup_mac($run); }
        elsif ($case =~ /\Aendpoint-/) { setup_endpoint($run); }
        elsif ($case eq 'silent-device') { setup_silent($run); }
        elsif ($case eq 'read-error' || $case eq 'temperature-array' || $case eq 'temperature-diagnostics'
            || $case eq 'temperature-sensor' || $case eq 'temperature-type-refused' || $case eq 'temperature-type-retry') {
            $run->{device} = TC32->new();
            $run->{device}{online} = 1;
        }
        elsif ($case =~ /\Aetc-/) {
            $run->{device} = ETC->new();
            $run->{device}{online} = 1 unless $case eq q(etc-reapply-offline) || $case eq q(etc-connect)
                || $case eq q(etc-calibration-cycle)
                || $case eq q(etc-calibration-reported);
            $run->{etc} = 1;
            $run->{reapply} = 1 if $case eq q(etc-reapply-offline);
        }
        elsif ($case eq q(temperature-calibration-reported)) {
            $run->{device} = TC32->new();
        }
        elsif ($case =~ /\Atemperature-write-count-/) {
            $run->{device} = TC32->new();
            $run->{device}{types} = chr(3) x 64;
            $run->{device}{measure} = "\x01\0";
            $run->{device}{online} = 1 if $case =~ /-on\z/;
            $run->{reapply} = 1;
            $template = first_start_template($template, $log_path);
        }
        elsif ($case =~ /\Atemperature-first-start-/) {
            $run->{device} = TC32->new();
            $run->{device}{types} = chr(3) x 64;
            $run->{device}{measure} = "\x01\0";
            $run->{device}{online} = 1 unless $case =~ /-off/;
            $run->{reapply} = 1 if $case =~ /-(?:reapply|default)\z/;
            $template = first_start_template($template, $log_path) unless $case eq q(temperature-first-start-default);
        }
        elsif ($case =~ /\Atemperature-cold-start/) {
            $run->{device} = TC32->new();
            $run->{device_records} = 1;
            $run->{reapply} = 1;
        }
        elsif ($case =~ /\Atemperature-reapply-/) {
            $run->{device} = TC32->new();
            $run->{device}{online} = 1 if $case eq 'temperature-reapply-cycle';
            $run->{reapply} = 1;
        }
        elsif ($case eq q(analog-read-error)) {
            $run->{device} = E1608->new();
            $run->{device}{online} = 1;
            ($run->{model}, $run->{startup}) = (q(e1608), q(bounds-online));
        }
        elsif ($case eq q(poll-time-status)) {
            $run->{device} = TC32->new();
            $run->{device}{online} = 1;
            $run->{device_records} = 1;
        }
        else { $run->{device} = ($run->{model} // '') eq 'e1608' ? E1608->new() : TC32->new(); }
        $run->{device}{online} = 1 if $case =~ /-online\z/;
        launch_ioc($run, $executable, $dbd, $template);
        if (($run->{family} // '') eq 'bounds') { exercise_bounds($run); }
        elsif ($case eq 'mac-two-ports') { exercise_mac_two($run); }
        elsif ($case eq 'mac-known-absent') { exercise_mac_known($run); }
        elsif ($case =~ /\Aendpoint-/) { exercise_endpoint($run); }
        elsif ($case eq 'silent-device') { exercise_silent($run); }
        elsif ($case eq 'read-error') { exercise_read_error($run); }
        elsif ($case eq 'temperature-array') { exercise_array($run); }
        elsif ($case eq 'temperature-diagnostics') { exercise_diagnostics($run); }
        elsif ($case eq 'temperature-sensor') { exercise_sensor($run); }
        elsif ($case eq 'temperature-type-refused') { exercise_type_refused($run); }
        elsif ($case eq 'temperature-type-retry') { exercise_type_retry($run); }
        elsif ($case eq 'temperature-reapply-offline') { exercise_reapply_offline($run); }
        elsif ($case eq 'temperature-reapply-cycle') { exercise_reapply_cycle($run); }
        elsif ($case =~ /\Atemperature-write-count-/) { exercise_write_count($run); }
        elsif ($case =~ /\Atemperature-first-start-/) { exercise_first_start($run); }
        elsif ($case =~ /\Atemperature-cold-start/) { exercise_cold_start($run); }
        elsif ($case eq q(analog-read-error)) { exercise_analog_read_error($run); }
        elsif ($case eq q(poll-time-status)) { exercise_poll_time($run); }
        elsif ($case eq q(etc-connect)) { exercise_etc_connect($run); }
        elsif ($case eq q(etc-sensor)) { exercise_etc_sensor($run); }
        elsif ($case eq q(etc-reapply-offline)) { exercise_etc_reapply_offline($run); }
        elsif ($case eq q(etc-calibration)) { exercise_etc_calibration($run); }
        elsif ($case eq q(etc-calibration-cycle)) { exercise_etc_calibration_cycle($run); }
        elsif ($case eq q(etc-cold-junction)) { exercise_etc_cold_junction($run); }
        elsif ($case eq q(temperature-calibration-reported) || $case eq q(etc-calibration-reported)) {
            exercise_calibration_reported($run);
        }
        elsif ($case =~ /\Amac-/) { exercise_mac($run); }
        elsif ($run->{model}) { exercise_enums($run); }
        elsif ($case eq 'reconnect') { exercise($run); }
        else { exercise_digital($run); }
        1;
    };
    my $error = $@;
    eval { finalize($run); 1 } or do { $error .= $@; $success = 0; };
    die $error unless $success;
    return 0;
}

my $status;
local $SIG{PIPE} = 'IGNORE';
local $SIG{INT} = sub { $signal_status = 130; die "interrupted\n"; };
local $SIG{TERM} = sub { $signal_status = 143; die "terminated\n"; };
eval {
    $status = main(@ARGV);
    defined $status or die "internal error: main returned no status\n";
    1;
} or do {
    my $error = $@;
    print STDERR "test_reconnect: $error";
    $status = $signal_status || 1;
};
exit $status;

__END__

=head1 NAME

test_reconnect.pl - Exercise the real IOC through external Ethernet device fixtures

=head1 SYNOPSIS

perl tests/test_reconnect.pl IOC DBD TEMPLATE LOG

=head1 OPTIONS

=over 4

=item --help

Print usage and exit successfully.

=item --case NAME

Select reconnect (default), digital-word, digital-control, digital-policy, digital-bits, enum-tc32-online, enum-tc32-offline, enum-e1608-online, enum-e1608-offline, enum-e1608-init, bounds-tc32-online, bounds-tc32-offline, bounds-e1608-online, bounds-e1608-offline, mac-tc32-online, mac-tc32-offline, mac-two-ports, mac-known-absent, endpoint-same-ip, endpoint-mixed, endpoint-distinct-ip, endpoint-default-port, endpoint-alt-port, endpoint-hostname, endpoint-hostname-port, endpoint-wrong-port, silent-device, read-error, temperature-array, temperature-diagnostics, temperature-sensor, temperature-reapply-offline, temperature-reapply-cycle, temperature-cold-start-reapply, temperature-cold-start-online, temperature-cold-start-values, temperature-write-count-on, temperature-write-count-off, temperature-first-start-on, temperature-first-start-on-reapply, temperature-first-start-off-reapply, temperature-first-start-default, temperature-calibration-reported, etc-calibration-reported, etc-connect, etc-sensor, etc-reapply-offline, etc-calibration, etc-calibration-cycle, etc-cold-junction, analog-read-error, poll-time-status, temperature-type-refused or temperature-type-retry. Each invocation creates a fresh IOC and its external fixtures.

Enum cases compare all record enum states with public driver reads and model-specific expected values, write every supported selection through the record, and check RVAL, SDEF, asynchronous completion, alarm severity and public driver readback. They repeat two transport failures and reconnects. The init case holds the real IOC after record initialization, enables device responses, proves connection while interruptAccept is zero, and resumes IOC initialization.

Bounds cases check TC32 24-bit conversion metadata without valid voltage samples, or E-1608 16-bit raw samples through periodic and I/O Intr records. They check engineering-limit changes; E-1608 also checks two-sample averaging, manual SLOPE coefficients, transport recovery and missing-sample alarms. The external fixture supplies raw values; real ULDAQ, driver and device support produce the record values.

MAC cases select each TC32 fixture by MAC address, so the real driver finds it through broadcast discovery. mac-tc32-offline observes the absent device for eleven seconds while the fixture records every broadcast discovery request, then makes it available and requires a valid reading within twelve seconds. The recorded requests must number two or three and be at least 3.9 seconds apart, the four-second minimum refresh interval less a tolerance. mac-tc32-online requires the startup discovery to be the only discovery request through an idle interval, an EOF reconnect, and periods with auto-connect disabled and with the port disabled while the device is absent. mac-two-ports runs a second port, selected by a lower-case MAC with hexadecimal letters and with a different temperature, whose device appears while the first port stays connected and must connect within eight seconds, which a skipped refresh would exceed; the first port must keep its single connection and value, must never go three seconds without a request from the moment it is healthy, and the inventory must list exactly two distinct MAC addresses. mac-known-absent takes the first device offline before the second device appears, then requires the inventory to keep both MAC addresses and the first port to reconnect from its inventory entry without another discovery request.

Endpoint cases select devices by IP address, discovery port, hostname or MAC and require every port to read its own device with a single connection per fixture. endpoint-same-ip runs two fixtures at one IP address on discovery ports 54211 and 54221; endpoint-mixed selects the first of them by MAC through broadcast discovery and the second by IP address and port 54221; endpoint-distinct-ip runs two fixtures at distinct addresses. endpoint-default-port selects a broadcast-discovered device with an explicit default port and requires one inventory entry; endpoint-alt-port runs one fixture on port 54221; endpoint-hostname selects one fixture by a name that the namespace resolves through a bind-mounted hosts file and requires the resolved address in the inventory; endpoint-hostname-port selects a fixture on port 54221 by that name and port. endpoint-wrong-port names a discovery port nobody listens on and requires the port to stay disconnected with an empty inventory.

The silent-device case runs a healthy TC32 port beside a second TC32 whose address is removed from the namespace after it has connected, so its packets are dropped without a reset. It compares the healthy port's requests in a 40-second window that begins 25 seconds after the removal with a 40-second window measured before it, requires at least 80 percent of that count and no pause longer than 4 seconds, then restores the address and requires the second port to reconnect with its own value within 70 seconds. A second outage of 22 seconds, long enough for the interval to be spaced, ends with the address restored and the second port disabled and enabled again, which must reconnect it within 12 seconds. It needs the network namespace of the other cases and the ip command.

The read-error case switches a persistent common-mode condition on for channels 0 and 31 of a healthy TC32 and counts the driver's lines over an 8-second window of at least 100 polls. It requires one error line per channel that names the channel, INVALID records with their held value and LAST_ERROR_MESSAGE naming the condition. It injects a different error on channel 31 while its condition lasts and requires a new line for that error and another when the common-mode error returns. It forces a reconnect while the condition lasts and requires one new line per channel, switches the condition off on channel 0 and requires one line for its return to normal with the message unchanged, then off on channel 31, and requires its line and a cleared message.

The temperature-array case checks that a network TC32 is read with one request for all channels when they share a temperature scale and with three requests when channel 0 is at Fahrenheit and channel 31 at Kelvin, counted from the fixture traffic against the digital read of each poll. It requires each channel to keep its own scale, the records of one poll to carry the time of that poll and to advance with it, an open channel to read -9999 and stay valid beside a disabled channel that reads -11111 and a common-mode channel that is invalid with its held value, the TSE macro of the template to default to 0, a request that fails without a connection error to fail every channel and keep the port connected, a transport error to fail every channel, and the port to recover.

The temperature-diagnostics case checks the cold-junction temperatures, the mains rejection frequency, the calibration table and the calibration dates of a network TC32. It counts the cold-junction requests of polls against the digital read of each poll and checks their channel mask, compares the cold-junction records of channels 0 and 31 with distinct fixture values and follows a change, sets the open detection and then the rejection frequency and the calibration table and checks that each changes only its own bit of the measurement byte, forces a connection error with the device configuration reset and requires the bits and the readbacks to come back, and compares the factory and field date strings with strings built from the fixture dates in the format ULDAQ returns, the local time formatted with %c. It checks the field date in three steps: it stays the 60 Hz date when the rejection frequency is set without a reconnect, it stays the 60 Hz date after a reconnect that lost the device configuration although 50 Hz is restored, and it becomes the 50 Hz date after a reconnect that kept the configuration. It writes 0 and 3 to each setting through the IOC and requires both writes to be rejected with the measurement byte and the readback unchanged and no configuration write on the wire. It also makes every cold-junction read fail with the bad-size fault kept armed and checks that only the cold-junction records go to error, that the failure is reported once, and that the records recover with one return-to-normal line. It requires the IOC to exit normally.

The temperature-sensor case writes thermocouple type K to channel 0 of a network TC32, writes the sensor of that channel to disabled and then to thermocouple, and reads the type of every channel from the fixture. It requires type 0 while the channel is disabled, type K after the channel is enabled again, the type parameter of the driver to equal it, and the other 31 channels to keep type J. ULDAQ sets the type of an enabled channel to J, so a driver that does not send the saved type again leaves J on the channel.

The temperature-reapply-offline case starts the IOC with a network TC32 off, sets the type and open detection records of the 32 channels while the port is disconnected, requires the records to keep their values, switches the device on and requires each channel to hold the type of its record and bank 0 the open detection of its records at the first connection, with bank 32 and the channels 32 to 63 unchanged. The temperature-reapply-cycle case writes the same records to a connected device, makes the device lose its configuration and reconnect, and requires the types and the open detection to be restored and no type write after the reconnect to disagree with the records. Both load the asyn record of the port and measCompTemperatureInReconnect.template for the 32 channels, which the test IOC does only when the case asks for it.

The etc-connect, etc-sensor and etc-reapply-offline cases run the same IOC against the ETC fixture, an E-TC with 8 thermocouple channels. The test IOC loads the temperature records of the 8 channels when RECONNECT_ETC is set in its environment, which the test script does for these cases. etc-connect starts with the unit off, switches it on, and requires the 8 temperature records to show the fixture value with severity 0, one temperature request that covers all 8 channels, an open channel that reads -9999 and stays valid beside a disabled channel that reads -11111 with the other channels unchanged, and no unsupported fixture command. etc-sensor does for channel 0 of the E-TC what temperature-sensor does for a TC32 and requires the other 7 channels to keep type J. etc-reapply-offline does for the 8 channels what temperature-reapply-offline does for 32: it loads measCompTemperatureInReconnect.template and requires the types and the open detection of the unit at the first connection. The test IOC also loads measCompTemperatureCalibration.template with the record name Unit for the E-TC cases. etc-calibration reads the calibration table and both dates at the first connection, writes the Field state through the record beside a disabled open detection and requires the calibration bit to be set with the open detection bit unchanged, then writes the Factory state and requires the calibration bit to be cleared with the open detection bit unchanged, which fails with a ULDAQ library built before uldaq-env commit df3beb4. etc-calibration-cycle starts with the unit off, writes the Field state, lets the unit lose its configuration and change both dates in a reconnection, and requires the table to be written back and the dates to be read again. etc-cold-junction gives the two cold-junction values of the unit different values and requires each of the records UnitColdJunction0 and UnitColdJunction1 to show its own, two cold-junction requests in every poll, a failed read that ends after its first request and marks both records but no temperature, the recovery of both, and a connection lost at a cold-junction request that disconnects the port without a cold-junction error.

The analog-read-error case gives two analog inputs of an E-1608 an input range that the unit does not support, so that the vendor library refuses every read of them while the connection stays, and requires one error line for each channel during 100 polls beside a third channel that stays valid, one line for the first channel that is set back while the other still fails, one line for the other and an empty LAST_ERROR_MESSAGE when both are back, and one line for each channel after a reconnect during the failure.

The poll-time-status case loads measCompDevice.template through RECONNECT_DEVICE and reads TEST:PollTimeMS of a network TC32. It requires the record to be valid with a value while the unit is connected, INVALID while the unit is disconnected after an EOF, valid with a time stamp later than the moment the unit returns, and valid while a digital input read fails with the bad-size fault kept armed and the port stays connected. The disconnection and the read error are confirmed from the temperature and digital input records before the poll time record is judged.

The temperature-type-refused case arms the status fault of the fixture on the type write of a network TC32 (command 0x15), with frame status 3 and then 2, and writes a type to channel 0. It requires the reply to be the complete frame a refusing unit sends (the status, no payload), the unit to keep its type, the port to stay connected with valid temperatures and no new connection, and the next type write to be applied. The fault stays armed through every attempt of the driver, and the IOC must return an error for the write, which needs the ULDAQ patch that reports the refusal.

The temperature-type-retry case checks the driver with the same fault: a type write refused once is sent again after at least 50 ms and taken; a write refused at every attempt is sent five times and returns an error, with the unit and the driver parameter at the old type; a put to the type record under that refusal leaves the record INVALID and the port connected; a put after the fault is cleared is taken with one request and clears the alarm.

=back

=head1 ARGUMENTS

IOC is the executable built by build_reconnect.pl; DBD is its generated database definition. TEMPLATE is the shipped measCompTemperatureIn.template for reconnect/digital cases, or measCompAnalogIn.template for enum/bounds cases. The shipped measCompBinaryIn.template, measCompVoltageIn.template and measCompAnalogOut.template must be in the same directory. LOG receives the complete IOC output and LOG.json receives assertion evidence, timestamped device requests, response frames, injected faults, fixture errors and the IOC exit status. Run inside the isolated network namespace described in tests/README.md.

=head1 EXIT STATUS

0 requires every assertion and normal IOC exit. Assertion, runtime or evidence errors return 1. Invalid usage returns 2. INT and TERM return 130 and 143 after terminating and reaping the IOC and retaining evidence.

=cut
