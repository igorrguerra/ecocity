"""Monta docs/previews/animacao/interacoes-<nome>.gif a partir das tiras de 24 quadros
que tests/capture_interactions.gd grava em user://gif-src/ (requer Pillow).

Uso:  py tests/make_interaction_gifs.py [pasta-gif-src]
"""
from __future__ import annotations

import os
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "docs" / "previews" / "animacao"
FRAMES = 24
FRAME_MS = 70


def default_source() -> Path:
    appdata = os.environ.get("APPDATA")
    if appdata:
        return Path(appdata) / "Godot" / "app_userdata" / "EcoCity" / "gif-src"
    return Path.home() / ".local" / "share" / "godot" / "app_userdata" / "EcoCity" / "gif-src"


def main() -> None:
    source = Path(sys.argv[1]) if len(sys.argv) > 1 else default_source()
    for strip in sorted(source.glob("*.png")):
        sheet = Image.open(strip).convert("RGB")
        width = sheet.width // FRAMES
        frames = [sheet.crop((i * width, 0, (i + 1) * width, sheet.height)).resize((width // 2, sheet.height // 2), Image.NEAREST) for i in range(FRAMES)]
        frames += [frames[-1]] * 6
        target = OUT / f"interacoes-{strip.stem}.gif"
        frames[0].save(target, save_all=True, append_images=frames[1:], duration=FRAME_MS, loop=0, optimize=True)
        print("salvo", target.name)


if __name__ == "__main__":
    main()
