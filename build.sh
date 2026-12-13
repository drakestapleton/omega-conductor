#!/bin/sh
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
# Pure Seeded Omega (OM-2) build script for omega-conductor (3 core + 7 engine binaries).
set -eu

ROOT="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
OMC="${OMC:-/home/drakestapleton/omega-mv/seed/out/omc}"
PIN_SHA="$(awk '$1=="omc-sha256"{print $2}' "$ROOT/PIN")"
ACT_SHA="$(sha256sum "$OMC" | awk '{print $1}')"

if [ "$ACT_SHA" != "$PIN_SHA" ]; then
  echo "error: omc sha256 mismatch: got $ACT_SHA want $PIN_SHA" >&2
  exit 2
fi

mkdir -p "$ROOT/bin" "$ROOT/build"

build_core() {
  name="$1"
  entry="$2"
  tmp_om="$ROOT/build/${name}.om"
  tmp_bin="$ROOT/bin/${name}.tmp"
  {
    printf 'om2\n'
    # Keep each file in its original order within the two sections.
    # Every module has exactly one declarations section, before its first fn.
    set -- \
      "$ROOT/om/core/lib_io.om" \
      "$ROOT/om/core/lib_bpe.om" \
      "$ROOT/om/core/lib_spine.om" \
      "$ROOT/om/core/lib_manifest.om" \
      "$ROOT/$entry"
    for part do sed '/^fn /,$d' "$part"; done
    for part do sed -n '/^fn /,$p' "$part"; done
  } > "$tmp_om"
  timeout --kill-after=10s 120s "$OMC" < "$tmp_om" > "$tmp_bin"
  chmod +x "$tmp_bin"
  mv -f "$tmp_bin" "$ROOT/bin/$name"
  printf 'built bin/%s (%s bytes)\n' "$name" "$(wc -c < "$ROOT/bin/$name" | tr -d ' ')"
}

build_engine() {
  name="$1"
  entry="$2"
  tmp_bin="$ROOT/bin/${name}.tmp"
  unit="$ROOT/$entry"
  case "$name" in
    conductor-recurse|conductor-immortal)
      unit="$ROOT/build/$name.om"
      cat "$ROOT/$entry" "$ROOT/om/engine/replay_math.om" > "$unit"
      ;;
  esac
  timeout --kill-after=10s 120s "$OMC" < "$unit" > "$tmp_bin"
  chmod +x "$tmp_bin"
  mv -f "$tmp_bin" "$ROOT/bin/$name"
  printf 'built bin/%s (%s bytes)\n' "$name" "$(wc -c < "$ROOT/bin/$name" | tr -d ' ')"
}

TARGET="${1:-all}"
case "$TARGET" in
  audit) build_core conductor-audit om/core/conductor_audit.om ;;
  collective) build_core collective-eval om/core/collective_eval.om ;;
  substrate) build_core substrate-lab om/core/substrate_lab.om ;;
  core)
    build_core conductor-audit om/core/conductor_audit.om
    build_core collective-eval om/core/collective_eval.om
    build_core substrate-lab om/core/substrate_lab.om
    ;;
  engine)
    build_engine conductor-score om/engine/cortex_score.om
    build_engine conductor-route om/engine/conductor_route.om
    build_engine conductor-compose om/engine/conductor_compose.om
    build_engine conductor-opt om/engine/conductor_opt.om
    build_engine conductor-recurse om/engine/conductor_recurse.om
    build_engine conductor-immortal om/engine/conductor_immortal.om
    build_engine conductor-metrics om/engine/conductor_metrics.om
    ;;
  all)
    build_core conductor-audit om/core/conductor_audit.om
    build_core collective-eval om/core/collective_eval.om
    build_core substrate-lab om/core/substrate_lab.om
    build_engine conductor-score om/engine/cortex_score.om
    build_engine conductor-route om/engine/conductor_route.om
    build_engine conductor-compose om/engine/conductor_compose.om
    build_engine conductor-opt om/engine/conductor_opt.om
    build_engine conductor-recurse om/engine/conductor_recurse.om
    build_engine conductor-immortal om/engine/conductor_immortal.om
    build_engine conductor-metrics om/engine/conductor_metrics.om
    ;;
  *)
    echo "usage: sh build.sh [all|core|engine|audit|collective|substrate]" >&2
    exit 2
    ;;
esac
