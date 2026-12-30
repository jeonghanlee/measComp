#!/usr/bin/env bash
# Runs reconnect test cases one after another, each in its own network namespace with the template and
# the hosts file that the case needs, and reports the runner status of each case. Without a case name it
# runs every case that test_reconnect.pl defines.
#
# Usage: run_cases.bash [--list] [CASE...]
# Environment: BUILD, the output directory of build_reconnect.pl; OUTDIR, the directory for the records of
# the cases, by default "$BUILD/cases".
# Exit status: 0 when every case passed, 1 when any case failed, 2 on a usage or setup error.

set -u

TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly TESTS_DIR
readonly RUNNER="${TESTS_DIR}/test_reconnect.pl"
readonly TEMPLATE_DIR="${TESTS_DIR}/../measCompApp/Db"
readonly RUN_TIMEOUT=200s

function die {
    printf '%s: %s\n' "${0##*/}" "$1" >&2
    exit 2
}

function usage {
    printf 'Usage: %s [--list] [CASE...]\n' "${0##*/}" >&2
    exit 2
}

# Prints the cases in the order of the case table of the runner, one on each line.
function list_cases {
    perl -0777 -ne '
        my ($names) = /^my %CASES = map \{ \$_ => 1 \} qw\((.*?)\);/ms or die "no case table in $ARGV\n";
        print "$_\n" for split " ", $names;
    ' "${RUNNER}"
}

function run_case {
    local name="$1" outdir="$2"
    local template="measCompTemperatureIn.template" hosts=""

    case "${name}" in
        enum-* | bounds-* | analog-*) template="measCompAnalogIn.template" ;;
        endpoint-hostname*) hosts="${TESTS_DIR}/endpoint-hosts" ;;
    esac
    # The single-quoted script is expanded by the inner shell, which receives its arguments positionally.
    # shellcheck disable=SC2016
    unshare -Urnm bash -c '
        ip link set lo up &&
        ip link add sim0 type dummy &&
        ip addr add 192.0.2.1/24 dev sim0 &&
        ip link set sim0 up &&
        ip addr add 192.0.2.2/32 dev lo &&
        ip addr add 192.0.2.3/32 dev lo &&
        { [[ -z "$1" ]] || mount --bind "$1" /etc/hosts; } &&
        exec timeout "$2" perl "$3" --case "$4" "$5" "$6" "$7" "$8"
    ' bash "${hosts}" "${RUN_TIMEOUT}" "${RUNNER}" "${name}" "${BUILD}/reconnect-ioc" "${BUILD}/reconnect.dbd" \
        "${TEMPLATE_DIR}/${template}" "${outdir}/${name}.log" \
        > "${outdir}/${name}.out" 2> "${outdir}/${name}.err" < /dev/null
}

function main {
    local outdir name known status failed=0
    local -a names=() available=()

    known="$(list_cases)" || die "cannot read the cases"
    mapfile -t available <<< "${known}"
    if [[ "${1:-}" == "--list" ]]; then
        [[ $# -eq 1 ]] || usage
        printf '%s\n' "${available[@]}"
        return 0
    fi
    for name in "$@"; do
        [[ "${name}" != -* ]] || usage
        [[ $'\n'"${known}"$'\n' == *$'\n'"${name}"$'\n'* ]] || die "unknown case: ${name}"
        names+=("${name}")
    done
    [[ ${#names[@]} -gt 0 ]] || names=("${available[@]}")

    [[ -n "${BUILD:-}" ]] || die "BUILD is not set"
    [[ -x "${BUILD}/reconnect-ioc" && -s "${BUILD}/reconnect.dbd" ]] || die "no build in ${BUILD}"
    outdir="${OUTDIR:-${BUILD}/cases}"
    mkdir -p "${outdir}" || die "cannot create ${outdir}"

    for name in "${names[@]}"; do
        status=0
        run_case "${name}" "${outdir}" || status=$?
        if [[ "${status}" -eq 0 ]]; then
            printf '[ PASS ] %s\n' "${name}"
        else
            failed=$((failed + 1))
            printf '[ FAIL ] %s: status %s: %s\n' "${name}" "${status}" "$(tail -n 1 "${outdir}/${name}.err")"
        fi
    done
    printf '%d cases, %d passed, %d failed\n' "${#names[@]}" "$((${#names[@]} - failed))" "${failed}"
    [[ "${failed}" -eq 0 ]]
}

main "$@"
