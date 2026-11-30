"""Gera as planilhas de caminhada dos moradores de VerdeVale.

Cada morador é derivado das planilhas de 8 direções do jogador e da Lia
(assets/art/player_walk8_sem_mochila.png e assets/art/lia_walk8.png), que por sua vez
vêm dos sprites desenhados à mão. O gerador troca as rampas de cor por grupo
(boné, cabelo, pele, camisa, calça, sapato) mantendo a ordem de luminância, o
contorno escuro e os pixels de sombreamento originais. Os moradores não usam chapéu:
o boné/capacete da base vira cabelo (tools/npc_hair.py). Edições de forma (bigode,
gravata) são feitas em coordenadas da cabeça, que é a mesma em todos os quadros de
uma direção.

Uso:  py tools/gen_npc_frames.py        (requer Pillow)

Saídas (mesmo layout da caminhada: 5 colunas × 8 linhas, células 32×48, pé em (16, 47)):
  assets/art/npc_carlos_walk8.png   prefeito Carlos
  assets/art/npc_bento_walk8.png    Seu Bento, pescador
  assets/art/npc_tiago_walk8.png    Tiago, catador de recicláveis
  assets/art/npc_cida_walk8.png     Dona Cida, horta comunitária
Documentação: docs/animacao-personagens.md (seção Moradores).
"""
from __future__ import annotations

from pathlib import Path

from PIL import Image

from npc_hair import HairStyle, apply_hair

ROOT = Path(__file__).resolve().parent.parent
ART = ROOT / "assets" / "art"
CW, CH = 32, 48
COLUMNS, ROWS = 5, 8
T = (0, 0, 0, 0)

# Grupos de cor das planilhas base (todas as cores das planilhas estão classificadas).
PLAYER_GROUPS = {
    "cap": "da292b bb2022 da2b2c c72426 d42729 9f1b1d 601614 af382c",
    "hair": "381c16 401f19 22110d 1d0706",
    "skin": "f2a364 e89557 bc7f4d a96a3f",
    "shirt": "6ca2d5 7099a9 557e95 36576d 172433 6c6c72",
    "pants": "2d3855 272f48 21212c",
    "shoe": "70442a 4d3020 765743 593e2e 9aa4b2",
    "line": "100705 080505 121014 030000 000000 221819",
}
LIA_GROUPS = {
    "cap": "fec722 efad1e e29c21 fdc521 fac021",
    "hair": "482915 3c2113 331d0f 28160c 422414 583015",
    "skin": "ef9e52 d58732 98632e 78451c",
    "vest": "2d5a2a 1e441e 306b30 232b25 1e211e",
    "shirt": "e3c379 be9d54 a57c3b",
    "pants": "333437 191816",
    "shoe": "533e23 382b1e",
    "line": "0d0907 180c06 1e110a 010000",
}


def hexc(value: str) -> tuple:
    value = value.lstrip("#")
    return (int(value[0:2], 16), int(value[2:4], 16), int(value[4:6], 16), 255)


def lum(color: tuple) -> float:
    return 0.299 * color[0] + 0.587 * color[1] + 0.114 * color[2]


def classify(groups: dict) -> dict:
    table = {}
    for name, colors in groups.items():
        for color in colors.split():
            table[hexc(color)[:3]] = name
    return table


def ramp_map(groups: dict, group: str, target: list[str]) -> dict:
    """Associa as cores do grupo à rampa nova pela posição de luminância."""
    base = sorted((hexc(c) for c in groups[group].split()), key=lum)
    ramp = sorted((hexc(c) for c in target), key=lum)
    mapping = {}
    for i, color in enumerate(base):
        k = 0 if len(base) == 1 else round(i * (len(ramp) - 1) / (len(base) - 1))
        mapping[color[:3]] = ramp[k]
    return mapping


# Faixa do rosto (x) da Lia por direção; fora dela, entre a testa e o queixo, os tons de
# pele e de creme são reflexos do cabelo (no castanho da Lia ficam bem; no cabelo
# grisalho da Dona Cida virariam manchas). Costas (None): não há rosto.
LIA_FACE = [(10, 22), (5, 12), (19, 26), None, (9, 19), (12, 22), None, None]


def region(base: str, x: int, y: int, group: str, row: int = -1) -> str:
    """Cores compartilhadas entre grupos são decididas pela posição na célula."""
    if base == "lia" and row >= 0 and group in ("skin", "shirt") and 9 <= y <= 17:
        face = LIA_FACE[row]
        if face is None or not face[0] <= x <= face[1]:
            return "hair"
    if base == "player" and group == "shoe" and y < 40:
        return "skin"  # sombra da pele usa os mesmos tons do sapato
    if base == "lia" and group == "shirt" and y < 21:
        return "face"  # o rosto da Lia usa o creme da camisa nos realces
    if base == "lia" and group == "shirt" and y >= 38:
        return "shoe_light"  # brilho das botas
    if base == "lia" and group in ("hair", "skin") and y >= 40:
        return "boot"  # as botas da Lia usam os marrons do cabelo e da pele
    return group


def head_offset(cell: Image.Image, table: dict) -> int:
    """Primeira linha do boné/capacete: a cabeça sobe 1 px nos quadros de passagem."""
    for y in range(CH):
        for x in range(CW):
            p = cell.getpixel((x, y))
            if p[3] and table.get(p[:3]) == "cap":
                return y
    return 0


def recolor(sheet: Image.Image, base: str, spec: dict) -> Image.Image:
    groups = PLAYER_GROUPS if base == "player" else LIA_GROUPS
    table = classify(groups)
    source = {"skin_shadow": "shoe", "face": "shirt", "shoe_light": "shirt"}
    maps = {g: ramp_map(groups, source.get(g, g), colors) for g, colors in spec["ramps"].items()}
    out = sheet.copy()
    for row in range(ROWS):
        reference = head_offset(sheet.crop((0, row * CH, CW, row * CH + CH)), table)
        for column in range(COLUMNS):
            ox, oy = column * CW, row * CH
            cell = sheet.crop((ox, oy, ox + CW, oy + CH))
            dy = head_offset(cell, table) - reference
            for y in range(CH):
                for x in range(CW):
                    p = cell.getpixel((x, y))
                    if not p[3]:
                        continue
                    group = region(base, x, y, table[p[:3]], row if "hair" in spec else -1)
                    mapping = maps.get(group)
                    if group == "skin" and base == "player" and table[p[:3]] == "shoe":
                        mapping = maps.get("skin_shadow", maps.get("skin"))
                    if mapping and p[:3] not in mapping and group == "hair":
                        # Reflexo reclassificado como cabelo: tom do cabelo de luminância mais próxima.
                        nearest = min(mapping, key=lambda c: abs(lum(c) - lum(p)))
                        mapping = {p[:3]: mapping[nearest]}
                    if mapping and p[:3] in mapping:
                        color = mapping[p[:3]]
                        pattern = spec.get("patterns", {}).get(group)
                        if pattern:
                            color = pattern(x, y, color)
                        out.putpixel((ox + x, oy + y), color)
            for edit in spec.get("edits", {}).get(row, []):
                edit(out, ox, oy + dy)
            if "hair" in spec:
                def group_at(x, y, cell=cell, dy=dy):
                    if not (0 <= x < CW and 0 <= y + dy < CH):
                        return None
                    p = cell.getpixel((x, y + dy))
                    return region(base, x, y + dy, table[p[:3]], row) if p[3] else None
                apply_hair(out, base, row, ox, oy + dy, spec["hair"], group_at)
    return out


# --- Edições de forma (coordenadas da cabeça no quadro parado de cada direção) -------

def paint(points: list[tuple[int, int]], color: str):
    def apply(out, ox, oy):
        for x, y in points:
            out.putpixel((ox + x, oy + y), hexc(color))
    return apply


def erase_box(x0: int, y0: int, x1: int, y1: int):
    """Apaga a aba do boné (pixels e contorno) que sai da silhueta da cabeça."""
    def apply(out, ox, oy):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                out.putpixel((ox + x, oy + y), T)
    return apply


def outline_box(points: list[tuple[int, int]], color: str = "141113"):
    return paint(points, color)


# Terno do Carlos (igual ao retrato): paletó azul-marinho com lapelas, camisa azul-clara
# no decote em V, gravata verde com nó, broche de folha e botões escuros.
SUIT = {
    "L": "cfe0ee",  # camisa azul-clara
    "S": "a9c4dc",  # camisa na sombra
    "K": "4caa63",  # nó da gravata
    "G": "2f8a4a",  # gravata
    "D": "1f5a33",  # ponta da gravata
    "E": "4a66a0",  # borda clara da lapela / bolso
    "B": "0f172b",  # botões e fechamento do paletó
    "F": "9ee07a",  # broche de folha
}


def suit_front(c: int, near: int = 0):
    """Decote em V de frente, centrado em x = c. near > 0 alarga o lado direito
    (vistas de três quartos), near < 0 o esquerdo."""
    left, right = (1 if near < 0 else 0), (1 if near > 0 else 0)
    rows = {
        23: {c - 2: "L", c - 1: "L", c: "K", c + 1: "L", c + 2: "L"},
        24: {c - 3 - left: "E", c - 2: "L", c - 1: "L", c: "K", c + 1: "L", c + 2: "L", c + 3 + right: "E"},
        25: {c - 2 - left: "E", c - 1: "S", c: "G", c + 1: "S", c + 2 + right: "E"},
        26: {c - 2 - left: "E", c - 1: "S", c: "G", c + 1: "S", c + 2 + right: "E", c + 4 + right: "F"},
        27: {c - 1: "E", c: "G", c + 1: "E"},
        28: {c - 1: "E", c: "G", c + 1: "E", c + 3 + right: "E", c + 4 + right: "E"},
        29: {c: "D"},
        30: {c: "B"},
        32: {c: "B"},
    }
    points = [(x, y, SUIT[k]) for y, line in rows.items() for x, k in line.items()]

    def apply(out, ox, oy):
        for x, y, color in points:
            if out.getpixel((ox + x, oy + y))[3]:
                out.putpixel((ox + x, oy + y), hexc(color))
    return apply


def clean_strap():
    """A base (jogador sem mochila) ainda tem a alça marrom da mochila no peito, que
    aparece nos quadros de passagem: vira paletó. A mão (pele clara ao lado) fica."""
    def light_skin(p):
        return p[3] and p[0] > p[2] + 25 and lum(p) >= 150

    def apply(out, ox, oy):
        for y in range(23, 30):
            for x in range(11, 21):
                p = out.getpixel((ox + x, oy + y))
                if not (p[3] and p[0] > p[2] + 25 and lum(p) < 150):
                    continue
                around = [out.getpixel((ox + nx, oy + ny)) for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1))]
                if not any(light_skin(q) for q in around):
                    out.putpixel((ox + x, oy + y), hexc("22355f"))
    return apply


def suit_back(c: int):
    """Costas: gola da camisa sobre a do paletó e a fenda no meio."""
    points = [(c - 1, 23, "S"), (c, 23, "L"), (c + 1, 23, "L"), (c + 2, 23, "S")]
    points += [(x, 24, "E") for x in range(c - 2, c + 4)]
    points += [(c, y, "B") for y in (30, 31, 32, 33)]

    def apply(out, ox, oy):
        for x, y, k in points:
            if out.getpixel((ox + x, oy + y))[3]:
                out.putpixel((ox + x, oy + y), hexc(SUIT[k]))
    return apply


def suit_side(look: int):
    """De lado (look -1 = esquerda): gola, nó e gravata na frente do peito, lapela
    atrás dela; a alça marrom da mochila da base vira paletó."""
    base = [(13, 23, "L"), (14, 23, "S"), (13, 24, "K"), (14, 24, "L"), (15, 24, "E"),
            (13, 25, "G"), (14, 25, "S"), (15, 25, "E"), (13, 26, "G"), (14, 26, "E"),
            (12, 27, "G"), (13, 27, "E"), (12, 28, "D"), (13, 28, "E")]
    if look > 0:
        base = [(31 - x, y, k) for x, y, k in base]

    def apply(out, ox, oy):
        # Alça da mochila (marrom) no peito vira paletó.
        for y in range(23, 30):
            for x in range(10, 22):
                p = out.getpixel((ox + x, oy + y))
                if p[3] and p[0] > p[2] + 25 and y < 29:
                    out.putpixel((ox + x, oy + y), hexc("263b63"))
        for x, y, k in base:
            if out.getpixel((ox + x, oy + y))[3]:
                out.putpixel((ox + x, oy + y), hexc(SUIT[k]))
    return apply


def plaid(dark: str, light: str):
    def apply(x: int, y: int, color: tuple) -> tuple:
        if (x // 2 + y // 2) % 2 == 0 and lum(color) > 60:
            return hexc(dark) if lum(color) < 120 else hexc(light)
        return color
    return apply


def dots(dot: str):
    def apply(x: int, y: int, color: tuple) -> tuple:
        if (x * 3 + y * 5) % 7 == 0 and lum(color) > 80:
            return hexc(dot)
        return color
    return apply


MUSTACHE = {
    0: [(13, 20), (14, 20), (15, 20), (16, 20), (17, 20), (18, 20), (14, 21), (17, 21)],
    4: [(10, 20), (11, 20), (12, 20), (13, 20), (14, 20), (15, 20), (11, 21), (14, 21)],
    5: [(15, 20), (16, 20), (17, 20), (18, 20), (19, 20), (20, 20), (16, 21), (19, 21)],
    1: [(9, 20), (10, 20), (11, 20), (12, 20), (10, 21)],
    2: [(20, 20), (21, 20), (22, 20), (23, 20), (22, 21)],
}


def mustache(color: str) -> dict:
    return {row: [paint(points, color)] for row, points in MUSTACHE.items()}


def merge(*edit_sets: dict) -> dict:
    merged: dict = {}
    for edits in edit_sets:
        for row, items in edits.items():
            merged.setdefault(row, []).extend(items)
    return merged


GRAY_HAIR = ["2c2b30", "45444a", "5e5d63", "77767c", "8e8d92", "a2a1a5", "b4b3b6", "c4c3c5"]


NPCS = {
    "carlos": {
        "base": "player",
        "ramps": {
            "cap": ["141316", "2c2b31", "3d3c43", "57565e", "3d3c43", "2c2b31", "1f1e22", "6a696f"],
            "hair": ["2b2a2e", "6a696f", "9a999d", "b4b3b6"],
            "skin": ["f0b07a", "dc9a63", "b67a4c", "9a633c"],
            "skin_shadow": ["9a633c", "7f5232", "b67a4c", "c98b5a", "dfe3ea"],
            "shirt": ["3a5487", "2c4475", "22355f", "1a2a4d", "111b33", "263b63"],
            "pants": ["22355f", "1a2a4d", "111b33"],
            "shoe": ["2e2523", "1d1716", "3d302c", "2a201d", "6b6266"],
        },
        # Cabelo escuro penteado, com as têmporas grisalhas (retrato do Carlos).
        "hair": HairStyle("short", ["111013", "2c2b31", "3e3d45", "5d5c65", "8a8992"], lower=2),
        "edits": merge(mustache("4a494f"), {
            0: [clean_strap(), suit_front(15)], 4: [clean_strap(), suit_front(14, -1)],
            5: [clean_strap(), suit_front(17, 1)],
            3: [suit_back(15)], 6: [suit_back(15)], 7: [suit_back(15)],
            1: [suit_side(-1)], 2: [suit_side(1)],
        }),
    },
    "bento": {
        "base": "player",
        "ramps": {
            "cap": ["3a393e", "a9a8ac", "b4b3b6", "c4c3c6", "d6d5d8", "e8e7e9", "d6d5d8", "c4c3c6"],
            "hair": ["3a393e", "a9a8ac", "d6d5d8", "e8e7e9"],
            "skin": ["c98455", "b06f43", "8f5734", "744528"],
            "skin_shadow": ["744528", "5c3620", "8f5734", "a5683f", "c2c6cb"],
            "shirt": ["7fae6a", "5f9150", "4a7a3e", "355c2d", "1f3a1b", "4f5a4a"],
            "pants": ["8d7a55", "776545", "564831"],
            "shoe": ["5b4330", "3f2e21", "6e5440", "4a372a", "a8a39a"],
        },
        "patterns": {"shirt": plaid("2f5a2c", "a9cf8b")},
        "hair": HairStyle("buzz", ["3a393e", "aeadb2", "cdcccf", "e2e1e3", "f2f2f3"],
                          skin=["8f5734", "b06f43", "c98455", "d39062"], lower=3),
        "edits": mustache("dcdbdd"),
    },
    "tiago": {
        "base": "player",
        "ramps": {
            "cap": ["0a0707", "1a1312", "2a1f1c", "352723", "2a1f1c", "1a1312", "0f0b0b", "45362f"],
            "hair": ["0f0b0b", "1a1312", "2a1f1c", "352723"],
            "skin": ["b8774b", "a3653c", "7d4b2b", "6a3d22"],
            "skin_shadow": ["6a3d22", "53301b", "7d4b2b", "93593a", "9aa4b2"],
            "shirt": ["f6cf4f", "e8b53a", "d39a2a", "a3741e", "5a3f10", "b39a5a"],
            "pants": ["4b6fa8", "3c5c8f", "2b4370"],
        },
        "hair": HairStyle("curly", ["0a0707", "1a1312", "2a1f1c", "45362f", "5e4a40"]),
    },
    "cida": {
        "base": "lia",
        "ramps": {
            "cap": ["7a797e", "9a999d", "b5b4b8", "c4c3c6", "cfced0"],
            "hair": ["6a696e", "85848a", "9a999d", "aeadb1", "c0bfc2", "cfced0"],
            "skin": ["a8693f", "8d5432", "6c3e23", "55301b"],
            "vest": ["8a6aa8", "6f5390", "a283bf", "5a4476", "463660"],
            "shirt": ["f1e3d0", "d9c7ae", "bba78c"],
            "pants": ["6e4a32", "4f3423"],
            "shoe": ["3b2c22", "2a1f18"],
            "face": ["8d5432", "a8693f", "c98a5a"],
            "shoe_light": ["6b5040", "5a4334", "4a372b"],
        },
        "patterns": {"vest": dots("c9b1de")},
        "hair": HairStyle("pulled", ["2f2e33", "85848a", "9a999d", "b5b4b8", "d4d3d5"], lower=3),
    },
}


def build(name: str, spec: dict) -> Path:
    source = ART / ("player_walk8_sem_mochila.png" if spec["base"] == "player" else "lia_walk8.png")
    sheet = Image.open(source).convert("RGBA")
    out = recolor(sheet, spec["base"], spec)
    path = ART / f"npc_{name}_walk8.png"
    out.save(path)
    return path


if __name__ == "__main__":
    for npc, spec in NPCS.items():
        print("gerado", build(npc, spec).relative_to(ROOT))
