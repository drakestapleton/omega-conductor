#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
# Orchestration only. Kernel dependency checks live in ProofLinks.lean.
set -euo pipefail
umask 077
cd "$(dirname "$0")/.."
root=$PWD
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
principia=${PRINCIPIA_REPO:-"$HOME/workspace/omega-principia"}
pin=049c1a96eb7188500604d7dac7347e8e7f05ce4b
lean=${LEAN:-lean}
bounded() { timeout --kill-after=10s 120s "$@"; }
bounded "$lean" --version | grep -F 'version 4.36.0,'
for name in OmegaRoleEdits OmegaRnsFp64OnBf16Hmma; do
  bounded git -C "$principia" show "$pin:proofs/$name.lean" >"$work/$name.lean"
done
cp proofs/Rank1Locality.lean proofs/Measurement.lean proofs/bridges/*.lean "$work/"
cp tests/CheckWeightMargins.lean tests/WeightMarginsNegative.lean "$work/"
cd "$work"
sha256sum -c <<'PINS'
78c21c010f823885ae19ed4618251f28d85877688acb10b051d89c4ef328ccfa  OmegaRoleEdits.lean
5f3f5251fb61ee906388b490358f7d5f44197fbd3da4b11456c0f5c00456781e  OmegaRnsFp64OnBf16Hmma.lean
98c93921729b5cb96faf458e3926e39337be0e5090ca5ba5f05fb35ec7670791  Interference.lean
PINS
export LEAN_PATH="$work"
for name in OmegaRoleEdits OmegaRnsFp64OnBf16Hmma Interference Rank1Locality Measurement ProofLinks WeightMargins; do
  bounded "$lean" -DwarningAsError=true -o "$name.olean" "$name.lean" >"$name.log" ||
    { cat "$name.log" >&2; exit 1; }
done
cat WeightMargins.log
bounded "$lean" -DwarningAsError=true CheckWeightMargins.lean >direct.log ||
  { cat direct.log >&2; exit 1; }
cat direct.log
cmp direct.log "$root/docs/evidence/weight-margin-links.txt"
rc=0
bounded "$lean" WeightMarginsNegative.lean >negative.log 2>&1 || rc=$?
test "$rc" = 1
grep -F 'no direct dependency from WeightMargins.signed17 to Astra.restore' negative.log
test "$(grep -c '^is false$' negative.log)" = 3
test "$(grep -c 'error:' negative.log)" = 4
echo 'PASS Conductor weight margins, 12 references, 3 refutations and 1 absent link'
