#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
# No trained parameters or network access required.
set -euo pipefail
umask 077
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
doc=docs/evidence/measurement
p=data/m3_pass.tsv
m=docs/evidence/m3_collective_matrix.tsv
r=docs/evidence/m4_routes.tsv
exe=bin/conductor-metrics
"$exe" "$p" "$m" "$r" >"$tmp/report"
cmp "$doc/routes.tsv" "$tmp/report"
reject() {
    local status=$1 rc=0
    shift
    "$exe" "$@" >"$tmp/out" || rc=$?
    if [[ $rc != "$status" || -s $tmp/out ]]; then
        echo "accepted invalid input or wrong status ($rc, expected $status) for $*" >&2
        exit 1
    fi
}
reject 2
reject 70 "$p" "$m" "$tmp/absent"
for f in "$p" "$m" "$r"; do
    head -c -1 "$f" >"$tmp/short"
    { cat "$f"; printf 'x'; } >"$tmp/long"
    for x in "$tmp/short" "$tmp/long"; do
        case "$f" in
            "$p") reject 65 "$x" "$m" "$r";;
            "$m") reject 65 "$p" "$x" "$r";;
            "$r") reject 65 "$p" "$m" "$x";;
        esac
    done
done
sed '3s/ns_02/ns_01/' "$p" >"$tmp/duplicate-id"
reject 61 "$tmp/duplicate-id" "$m" "$r"
sed '2s/\t452\t/\t755\t/' "$p" >"$tmp/tie"
reject 66 "$tmp/tie" "$m" "$r"
sed '3s/\t1\tmerged_rh_ns\t/\t0\tmerged_rh_ns\t/' "$m" >"$tmp/index"
reject 61 "$p" "$tmp/index" "$r"
sed '2s/\tcal\t/\ttest\t/' "$m" >"$tmp/leak"
reject 61 "$p" "$tmp/leak" "$r"
sed '2s/\t1\t0\t10\t/\t0\t0\t10\t/' "$m" >"$tmp/rival"
reject 61 "$p" "$tmp/rival" "$r"
sed '2s/\t1\t0\t10\t/\t1\t1\t10\t/' "$m" >"$tmp/token"
reject 61 "$p" "$tmp/token" "$r"
sed '2s/\t4\t16\t15\t/\t16\t16\t15\t/' "$r" >"$tmp/duplicate"
reject 66 "$p" "$m" "$tmp/duplicate"
sed '2s/\t4\t16\t15\t/\t14\t16\t15\t/' "$r" >"$tmp/dormant"
reject 66 "$p" "$m" "$tmp/dormant"
sed '2s/\t15\t1\t1\t/\t15\t1\t0\t/' "$r" >"$tmp/coverage"
reject 61 "$p" "$m" "$tmp/coverage"
sed '2s/\t1$/\t0/' "$r" >"$tmp/oracle"
reject 61 "$p" "$m" "$tmp/oracle"
reject 65 "$p" "$m" "$r" /dev/null
head -c 32 /dev/zero >"$tmp/header"
reject 65 "$p" "$m" "$r" "$tmp/header"
# One f64 row with a real cache header, an incorrect maximum or a NaN.
{
    printf '\x4f\x4d\xc7\x3b\x48\x55\x30\x31'
    printf '\204\0\0\0\0\0\0\0\022\0\0\0\0\0\0\0\0\020\0\0\0\0\0\0'
} >"$tmp/prefix"
{ cat "$tmp/prefix"; head -c 32768 /dev/zero; } >"$tmp/uniform"
reject 61 "$p" "$m" "$r" "$tmp/uniform"
{
    cat "$tmp/prefix"
    head -c 32760 /dev/zero
    printf '\0\0\0\0\0\0\370\177'
} >"$tmp/nonfinite"
reject 66 "$p" "$m" "$r" "$tmp/nonfinite"
printf 'matrix and malformed input checks passed\n'
LEAN=${LEAN:-lean}
timeout --kill-after=10s 120s "$LEAN" -j1 proofs/Measurement.lean >"$tmp/axioms"
cmp "$doc/axioms.txt" "$tmp/axioms"
rc=0
timeout --kill-after=10s 120s "$LEAN" -j1 tests/MeasurementNegative.lean >"$tmp/negative" || rc=$?
test "$rc" = 1
test "$(grep -c 'is false' "$tmp/negative")" = 3
test "$(grep -c 'error:' "$tmp/negative")" = 3
echo 'measurement proof and all three broken statements checked'
