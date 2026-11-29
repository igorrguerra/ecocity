#!/usr/bin/env bash
# Importa o projeto (gera o cache de classes) e roda os testes headless.
# Usa $GODOT, ou `godot` no PATH, ou o Godot.app em /Applications.
set -euo pipefail
export ECOCITY_TEST_MODE=1
cd "$(dirname "$0")/.."

GODOT="${GODOT:-$(command -v godot || true)}"
[[ -n "$GODOT" ]] || GODOT="/Applications/Godot.app/Contents/MacOS/Godot"
[[ -x "$GODOT" ]] || { echo "Godot não encontrado. Defina GODOT=/caminho/do/godot"; exit 1; }

"$GODOT" --headless --path . --editor --import --quit
"$GODOT" --headless --path . -s res://tests/test_graph.gd

"$GODOT" --headless --path . -s res://tests/test_level.gd

"$GODOT" --headless --path . -s res://tests/test_ui.gd

"$GODOT" --headless --path . -s res://tests/test_exploration.gd

"$GODOT" --headless --path . -s res://tests/test_workshop.gd

"$GODOT" --headless --path . -s res://tests/test_character_art.gd

"$GODOT" --headless --path . -s res://tests/test_world_collision.gd

"$GODOT" --headless --path . -s res://tests/test_restoration.gd

"$GODOT" --headless --path . -s res://tests/test_campaign.gd

"$GODOT" --headless --path . -s res://tests/test_field_actions.gd

"$GODOT" --headless --path . -s res://tests/test_water.gd

"$GODOT" --headless --path . -s res://tests/test_audio.gd

"$GODOT" --headless --path . -s res://tests/test_hud.gd

"$GODOT" --headless --path . -s res://tests/test_map.gd

"$GODOT" --headless --path . -s res://tests/test_village_health.gd

"$GODOT" --headless --path . -s res://tests/test_storm.gd
