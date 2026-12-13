#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
# Optional model replay. Host isolation, mounts and comparisons only.
set -euo pipefail
umask 077
cd "$(dirname "$0")/.."
here=$PWD
doc="$here/docs/evidence/measurement"
base=/home/drakestapleton
root=$base/workspace/omega-conductor
test $# = 1 || exit 2
case "$1" in
    all|core|matrix|offline|refusals) action="$1";;
    *) exit 2;;
esac
work=$(mktemp -d /dev/shm/conductor.XXXXXXXX)
trap 'rm -rf -- "$work"' EXIT
mkdir -p "$work"/{data,docs/evidence,build}
# Reproduce the historical absolute paths inside an empty namespace.
box=(bwrap --unshare-all --die-with-parent --new-session --dir /run --chdir /run)
(
    cd "$HOME"
    sha256sum --quiet -c "$doc/models.sha256"
)
while read -r sum path; do
    case "$path" in
        *..*|/*) exit 65;;
        work/*|.local/opt/ollm/*) ;;
        *) exit 65;;
    esac
    box+=(--ro-bind "$HOME/$path" "$base/$path")
done <"$doc/models.sha256"
invoke() {
    local tool=$1
    shift
    env -i PATH=/usr/bin:/bin "${box[@]}" --ro-bind "$here/bin/$tool" /tool -- /tool "$@"
}
setup_core() {
    box+=(--bind "$work" "$root")
    for f in specialists_17.tsv heldout_problems.tsv substrate_panel.tsv; do
        box+=(--ro-bind "$here/data/$f" "$root/data/$f")
    done
}
compare() {
    local x
    for x in "$@"; do
        cmp "$work/docs/evidence/$x" "docs/evidence/$x"
    done
}
readonly -a common=("${box[@]}")
if [[ $action == core || $action == all ]]; then
    setup_core
    invoke conductor-audit
    compare core-identity-audit.tsv
    # Timings vary. Keep every load, byte count, control and hash in the comparison.
    stable() { sed -E 's/, wall_ms=[0-9]+$//' "$1/docs/evidence/core-stepA-schedule.md"; }
    stable "$work" >"$work/schedule"
    stable "$here" | cmp "$work/schedule" -
    invoke substrate-lab run
    compare substrate_stepB_probe.md substrate_stepCD_results.md
    cmp "$work/build/merged_rank1_reverted.sp" "$HOME/work/omega_principia_1/strands/merged_rh_ns_orth.sp"
    echo 'core identity and rank-one replay matched'
    if [[ $action == core ]]; then exit 0; fi
fi
if [[ $action == matrix || $action == all ]]; then
    box=("${common[@]}")
    setup_core
    invoke collective-eval trunk
    invoke collective-eval shard 0 5
    invoke collective-eval shard 6 11
    invoke collective-eval shard 12 16
    invoke collective-eval reduce
    (cd "$work"; sha256sum --quiet -c "$doc/caches.sha256")
    cmp "$work/data/m3_pass.tsv" data/m3_pass.tsv
    compare m3_summary.txt m3_collective_matrix.tsv
    bin/conductor-metrics data/m3_pass.tsv docs/evidence/m3_collective_matrix.tsv docs/evidence/m4_routes.tsv "$work/data/m3_logits.bin" >"$work/readout"
    cmp "$work/readout" "$doc/routes.tsv"
    echo 'matrix replay matched all four cache hashes and both metrics'
    if [[ $action == matrix ]]; then exit 0; fi
    cache=$work
    box=("${common[@]}")
else
    cache=${CONDUCTOR_CACHE:-$HOME/workspace/omega-conductor}
fi
(cd "$cache"; sha256sum --quiet -c "$doc/caches.sha256")
box+=(--tmpfs /run --dir /run/build)
for f in data/m3_h_deltas.bin data/m3_logits.bin data/h_in_cache.bin build/m3_trunk.bin; do
    box+=(--ro-bind "$cache/$f" "/run/$f")
done
box+=(--ro-bind "$here/bin/substrate-lab" /run/bin/substrate-lab)
out="$work/log"
expect() {
    local status=$1 rc=0
    shift
    invoke "$@" >"$out" || rc=$?
    if [[ $rc != "$status" ]]; then
        printf 'unexpected status %s, wanted %s for %s\n' "$rc" "$status" "$*" >&2
        exit 1
    fi
    if [[ $rc != 76 ]] && grep -Eq '^M7_REPLAY_END|^M8_OFFLINE|REJECTED.*eligible|NEEDS_INDEPENDENT_VERIFICATION' "$out"; then
        echo 'incomplete replay emitted a verdict' >&2
        exit 1
    fi
}
if [[ $action == refusals || $action == all ]]; then
    expect 2 conductor-recurse
    expect 2 conductor-immortal bad
    (box+=(--ro-bind /dev/null /run/build/m3_trunk.bin); expect 65 conductor-recurse replay)
    (box+=(--ro-bind /dev/null /run/build/replay1178.sp); expect 73 conductor-recurse replay)
    (box+=(--ro-bind "$here/bin/conductor-metrics" /run/bin/substrate-lab); expect 71 conductor-recurse replay)
    echo 'invalid mode, missing input, stale output and failed child refused'
    if [[ $action == refusals ]]; then exit 0; fi
fi
expect 76 conductor-recurse replay
cmp "$out" "$doc/m7-replay.txt"
expect 76 conductor-recurse uncut
cmp "$out" "$doc/m7-uncut.txt"
expect 76 conductor-immortal
cmp "$out" "$doc/m8-replay.txt"
expect 76 conductor-immortal uncut
cmp "$out" "$doc/m8-uncut.txt"
echo 'four offline rejections reproduced byte for byte'
