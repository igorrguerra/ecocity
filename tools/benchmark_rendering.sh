#!/usr/bin/env bash
# Comparação visual reproduzível com a versão anterior (requer sessão gráfica).
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
baseline_file=$(mktemp "$PWD/tests/.perf-baseline-XXXXXX.gd")
trap 'rm -f "$baseline_file" "$baseline_file.uid"' EXIT
git show d52833f:scripts/exploration/exploration.gd > "$baseline_file"
"$GODOT" --windowed --resolution 1280x720 --path . -s res://tests/benchmark_rendering.gd -- "--baseline=res://tests/$(basename "$baseline_file")"
