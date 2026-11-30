#!/bin/bash
# irulescan-action: scans the iRules of the GitHub workspace with irulescan, see action.yaml.
#
# The scan runs in INPUT_SCANDIR (default: the workspace), so file paths in the result are
# relative to it. Its output becomes the step output "result" and is printed to the log.
# Exit code: that of irulescan (1: differences to expected_results_file, or findings of the
# fail_on type; 2: an error such as an invalid option or an unreadable file).
set -u

die() { echo "irulescan-action: $*" >&2; exit 2; }

workspace=$(realpath "${GITHUB_WORKSPACE:?}") || die "GITHUB_WORKSPACE is not a directory"
scandir=$(realpath "$workspace/${INPUT_SCANDIR:-.}") || die "scandir '${INPUT_SCANDIR:-}' does not exist"
[[ -d $scandir ]] || die "scandir '${INPUT_SCANDIR:-}' is not a directory"

if [[ -n ${INPUT_FILE_EXTENSIONS:-} ]]; then
    export IRULESCAN_FILE_EXTENSIONS=$INPUT_FILE_EXTENSIONS
fi

# additional options for irulescan check, split at whitespace
read -r -a options <<< "${INPUT_OPTIONS:-}"
fail_on=()
case ${INPUT_FAIL_ON:-} in
    "") ;;
    warning|dangerous) fail_on=(--fail-on "$INPUT_FAIL_ON") ;;
    *) die "fail_on must be 'warning' or 'dangerous', not '$INPUT_FAIL_ON'" ;;
esac

output=$(mktemp)
exit_code=0
if [[ -n ${1:-} ]]; then
    # custom command, run in the workspace, split at whitespace
    read -r -a command <<< "$1"
    cd "$workspace" || die "cannot change to $workspace"
    "${command[@]}" > "$output"
    exit_code=$?
else
    cd "$scandir" || die "cannot change to $scandir"
    if [[ -n ${INPUT_EXPECTED_RESULTS_FILE:-} ]]; then
        reference=$(realpath "$workspace/$INPUT_EXPECTED_RESULTS_FILE") \
            || die "expected_results_file '$INPUT_EXPECTED_RESULTS_FILE' does not exist"
        # the whole scandir is scanned: an iRule that is missing from the reference is a difference
        irulescan check "${options[@]}" --reference "$reference" . > "$output"
        exit_code=$?
    else
        irulescan check "${options[@]}" "${fail_on[@]}" . > "$output"
        exit_code=$?
    fi
    if [[ -n ${INPUT_SARIF_FILE:-} ]]; then
        # SARIF for GitHub code scanning; paths in it are relative to the repository root
        sarif_file=$workspace/$INPUT_SARIF_FILE
        mkdir -p "$(dirname "$sarif_file")" || die "cannot create the directory of $INPUT_SARIF_FILE"
        prefix=${scandir#"$workspace"}
        prefix=${prefix#/}
        irulescan check "${options[@]}" --format sarif --output "$sarif_file" \
            ${prefix:+--sarif-path-prefix "$prefix"} . || die "SARIF output failed"
    fi
fi

# multiline step output, https://docs.github.com/en/actions/reference/workflows-and-actions/workflow-commands#multiline-strings
delimiter=$(cat /proc/sys/kernel/random/uuid)
{
    echo "result<<$delimiter"
    printf '%s\n' "$(cat "$output")"
    echo "$delimiter"
} >> "${GITHUB_OUTPUT:?}"
printf '%s\n' "$(cat "$output")"
rm -f "$output"

exit "$exit_code"
