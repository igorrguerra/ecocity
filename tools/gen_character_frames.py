"""Gera as spritesheets de caminhada em 8 direções e de ações do jogador e da Lia.

Os quadros novos são montados a partir das spritesheets originais
(assets/art/raw/*_spritesheet_96x192.png), que continuam intactas: cabeça,
rosto, boné e tronco vêm dos pixels desenhados à mão; pernas e braços das
poses de ação são pintados aqui com a mesma paleta e o mesmo contorno escuro.

Uso:  py tools/gen_character_frames.py        (requer Pillow)

Saídas (células 32×48, pé em (16, 47)):
  assets/art/player_walk8.png              5 colunas × 8 linhas
  assets/art/player_walk8_sem_mochila.png  idem, sem a mochila
  assets/art/lia_walk8.png                 idem para a Lia
  assets/art/player_actions.png            28 colunas × 4 linhas
  assets/art/player_actions_sem_mochila.png
  assets/art/player_actions_hands.json     ponto da mão de cada quadro de ação
Layout documentado em docs/animacao-personagens.md.
"""
from __future__ import annotations

import json
import math
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
RAW = ROOT / "assets" / "art" / "raw"
OUT = ROOT / "assets" / "art"
CW, CH = 32, 48
T = (0, 0, 0, 0)

# Linhas das planilhas: as quatro primeiras repetem a ordem da planilha antiga.
DIRS = ["down", "left", "right", "up", "down_left", "down_right", "up_left", "up_right"]
ACTION_COLUMNS = ["pickup_0", "pickup_1", "pickup_2", "pickup_3", "tool_0", "tool_1", "tool_2",
                  "water_0", "water_1", "kneel_0", "kneel_1",
                  "squat_0", "squat_1", "reel_0", "reel_1", "turn_0", "turn_1", "saw_0", "saw_1",
                  "reach_0", "dig_foot",
                  "bench_0", "bench_1", "bench_2", "bench_3", "knock_0", "knock_1", "point_0"]


def hexc(value: str) -> tuple:
    value = value.lstrip("#")
    return (int(value[0:2], 16), int(value[2:4], 16), int(value[4:6], 16), 255)


# Paleta amostrada da planilha original do jogador.
P = {
    "ol": hexc("100705"), "ol2": hexc("121014"),
    "skin": hexc("f2a364"), "skin2": hexc("e89557"), "skin3": hexc("bc7f4d"), "skin4": hexc("a96a3f"),
    "shirt": hexc("6ca2d5"), "shirt2": hexc("6c6c72"), "shirt3": hexc("2d3855"),
    "pants": hexc("2d3855"), "pants2": hexc("272f48"), "pants3": hexc("21212c"),
    "shoe": hexc("70442a"), "shoe2": hexc("4d3020"), "shoe3": hexc("765743"), "sole": hexc("9aa4b2"),
    "hair": hexc("401f19"), "hair2": hexc("381c16"),
}


def blank() -> Image.Image:
    return Image.new("RGBA", (CW, CH), T)


def load_frames(path: Path) -> dict:
    sheet = Image.open(path).convert("RGBA")
    return {(r, c): sheet.crop((c * CW, r * CH, (c + 1) * CW, (r + 1) * CH)) for r in range(4) for c in range(3)}


# ---------------------------------------------------------------- mochila
def remove_pack(img: Image.Image, row: int) -> Image.Image:
    """Mesma regra de CharacterArt._remove_pack_from_frame (pixels fixos por direção)."""
    img = img.copy()
    px = img.load()
    outline, shadow, shirt, light = hexc("172433"), hexc("36576d"), hexc("557e95"), hexc("7099a9")
    if row == 0:
        for y in range(23, 31):
            for x in (11, 12, 19, 20):
                p = px[x, y]
                if p[3] > 0 and p[0] > p[2] and p[0] > p[1]:
                    px[x, y] = light if x < 16 else shadow
    elif row == 3:
        for y in range(24, 36):
            inset = 1 if y >= 33 else 0
            for x in range(10, 22):
                if px[x, y][3] <= 0:
                    continue
                color = shirt
                if x <= 10 + inset or x >= 21 - inset or y >= 34:
                    color = shadow
                elif y == 24 or x == 12:
                    color = light
                px[x, y] = color
    else:
        edge = [20, 20, 20, 20, 20, 20, 20, 20, 20, 19, 19]
        for y in range(23, 34):
            for x in range(edge[y - 23], 28):
                xx = x if row == 1 else 31 - x
                if px[xx, y][3] > 0:
                    px[xx, y] = outline if x == edge[y - 23] else T
            inside = edge[y - 23] - 1 if row == 1 else 32 - edge[y - 23]
            if px[inside, y][3] > 0:
                px[inside, y] = shadow
    return img


# ---------------------------------------------------------------- utilidades
def paste(dst: Image.Image, src: Image.Image, dx: int = 0, dy: int = 0, behind: bool = False) -> None:
    d, s = dst.load(), src.load()
    for y in range(CH):
        for x in range(CW):
            p = s[x, y]
            if p[3] == 0:
                continue
            tx, ty = x + dx, y + dy
            if 0 <= tx < CW and 0 <= ty < CH and (not behind or d[tx, ty][3] == 0):
                d[tx, ty] = p


def crop_rows(img: Image.Image, y0: int, y1: int, x0: int = 0, x1: int = CW) -> Image.Image:
    out = blank()
    s, d = img.load(), out.load()
    for y in range(max(0, y0), min(CH, y1)):
        for x in range(max(0, x0), min(CW, x1)):
            d[x, y] = s[x, y]
    return out


def mirror(img: Image.Image) -> Image.Image:
    return img.transpose(Image.FLIP_LEFT_RIGHT)


def roll_rows(img: Image.Image, y0: int, y1: int, dx: int, margin: int = 2) -> None:
    """Desliza o interior de cada linha (entre os contornos) dx pixels, mantendo a silhueta.
    É o que transforma uma vista frontal em 3/4: rosto e alças andam, a borda fica."""
    px = img.load()
    for y in range(y0, y1):
        xs = [x for x in range(CW) if px[x, y][3] > 0]
        if len(xs) < 6:
            continue
        left, right = xs[0], xs[-1]
        row = [px[x, y] for x in range(CW)]
        for x in range(left + margin, right - margin + 1):
            src = x - dx
            src = min(max(src, left + margin - 1), right - margin + 1)
            px[x, y] = row[src]


def lift_columns(img: Image.Image, x0: int, x1: int, y0: int, amount: int = 1) -> None:
    """Ergue a parte de baixo de uma perna (pé fora do chão) sem deixar buraco."""
    px = img.load()
    for x in range(x0, x1):
        column = [px[x, y] for y in range(CH)]
        for y in range(y0, CH):
            px[x, y] = column[y + amount] if y + amount < CH else T


def raise_upper(img: Image.Image, hip: int, amount: int = 1) -> Image.Image:
    """Sobe o corpo acima do quadril e estica a perna: o 'sobe' de 1 px da passagem."""
    out = blank()
    s, d = img.load(), out.load()
    for y in range(CH):
        for x in range(CW):
            if y < hip - amount:
                d[x, y] = s[x, y + amount]
            elif y < hip:
                d[x, y] = s[x, hip]
            else:
                d[x, y] = s[x, y]
    return out


def clean_orphans(img: Image.Image) -> None:
    """Remove pixels soltos (sem nenhum vizinho opaco)."""
    px = img.load()
    lonely = []
    for y in range(CH):
        for x in range(CW):
            if px[x, y][3] == 0:
                continue
            if not any(0 <= x + dx < CW and 0 <= y + dy < CH and px[x + dx, y + dy][3] > 0
                       for dx in (-1, 0, 1) for dy in (-1, 0, 1) if dx or dy):
                lonely.append((x, y))
    for point in lonely:
        px[point] = T


# Linha onde termina a cabeça (inclusive o queixo) e onde começa a perna, por direção.
HEAD_END = {0: 24, 1: 23, 2: 23, 3: 22}
HIP = {0: 36, 1: 35, 2: 35, 3: 35}


def stabilize_head(frames: dict, row: int, source_col: int) -> None:
    """Usa a mesma cabeça nos três quadros originais de uma direção (sem tremor)."""
    head = crop_rows(frames[row, source_col], 0, HEAD_END[row])
    for col in range(3):
        if col == source_col:
            continue
        body = crop_rows(frames[row, col], HEAD_END[row], CH)
        merged = blank()
        paste(merged, body)
        paste(merged, head)
        frames[row, col] = merged


# ---------------------------------------------------------------- caminhada
def walk_row(frames: dict, row: int) -> list:
    """[ocioso, contato A, passagem, contato B, passagem] para uma direção cardinal."""
    neutral = frames[row, 1]
    contact_a, contact_b = frames[row, 0], frames[row, 2]
    pass_a = raise_upper(neutral, HIP[row])
    pass_b = raise_upper(neutral, HIP[row])
    if row in (0, 3):
        # De frente/costas: o pé que vai para a frente sai do chão na passagem.
        lift_columns(pass_a, 8, 16, 39, 1)
        lift_columns(pass_b, 16, 25, 39, 1)
    else:
        # De perfil: calcanhar de trás sobe (passagem A) / ponta de trás sobe (B).
        lift_columns(pass_a, 0, 15, 41, 1)
        lift_columns(pass_b, 15, CW, 41, 1)
    out = [neutral, contact_a, pass_a, contact_b, pass_b]
    for img in out:
        clean_orphans(img)
    return out


def turn_front(img: Image.Image, row_head: int = 24) -> Image.Image:
    """Vista frontal → 3/4 para baixo-direita."""
    out = img.copy()
    roll_rows(out, 0, 11, 1)                 # aba do boné aponta para o lado
    roll_rows(out, 11, row_head, 2, 3)        # rosto vira 2 px, contorno do cabelo fica
    roll_rows(out, row_head, 34, 1, 3)        # alças e tronco acompanham
    return out


def turn_back(img: Image.Image, skin: tuple, skin_dark: tuple) -> Image.Image:
    """Vista de costas → 3/4 para cima-direita (nuca vira, aparece a bochecha)."""
    out = img.copy()
    roll_rows(out, 0, 22, -1, 3)
    roll_rows(out, 22, 35, -1, 4)        # mochila escorrega para o lado de trás
    px = out.load()
    for y in range(15, 19):              # orelha/bochecha do lado para onde vira
        xs = [x for x in range(CW) if px[x, y][3] > 0]
        if xs:
            px[xs[-1] - 1, y] = skin if y < 18 else skin_dark
    return out


DIAG_CUT = 36


def with_side_legs(upper: Image.Image, side: Image.Image, cut: int = DIAG_CUT) -> Image.Image:
    """Tronco em 3/4 sobre as pernas do perfil: a passada aponta na diagonal."""
    out = blank()
    paste(out, crop_rows(side, cut, CH))
    paste(out, crop_rows(upper, 0, cut))
    clean_orphans(out)
    return out


def angle_feet(img: Image.Image, dx: int = 1, from_row: int = 41) -> Image.Image:
    """Mantém as pernas da própria vista (frente/costas) e só vira os pés para o lado:
    misturar pernas de perfil com tronco de frente fazia o personagem 'andar de lado'."""
    out = crop_rows(img, 0, from_row)
    paste(out, crop_rows(img, from_row, CH), dx, 0, behind=True)
    clean_orphans(out)
    return out


def walk_sheet(frames: dict, skin: tuple, skin_dark: tuple) -> Image.Image:
    rows = [walk_row(frames, r) for r in range(4)]
    # 3/4 de frente para baixo-* e 3/4 de costas para cima-*, com as pernas da mesma vista.
    down_right = [angle_feet(turn_front(img)) for img in rows[0]]
    up_right = [angle_feet(turn_back(img, skin, skin_dark)) for img in rows[3]]
    rows += [[mirror(i) for i in down_right], down_right, [mirror(i) for i in up_right], up_right]
    sheet = Image.new("RGBA", (CW * 5, CH * 8), T)
    for r, row in enumerate(rows):
        for c, img in enumerate(row):
            sheet.paste(img, (c * CW, r * CH))
    return sheet


def build_character(name: str, depack: bool = False) -> tuple:
    frames = load_frames(RAW / f"{name}_spritesheet_96x192.png")
    if depack:
        frames = {k: remove_pack(v, k[0]) for k, v in frames.items()}
    for row in range(4):
        stabilize_head(frames, row, 0 if row == 3 else 1)
    return frames


# ---------------------------------------------------------------- membros pintados
def _seg_dist(px: float, py: float, a: tuple, b: tuple) -> float:
    ax, ay = a
    bx, by = b
    vx, vy = bx - ax, by - ay
    length = vx * vx + vy * vy
    t = 0.0 if length == 0 else max(0.0, min(1.0, ((px - ax) * vx + (py - ay) * vy) / length))
    return math.hypot(px - (ax + vx * t), py - (ay + vy * t))


class Layer:
    """Uma camada de membro: preenchimento com sombra de um lado e contorno de 1 px."""

    def __init__(self) -> None:
        self.img = blank()
        self.mask = [[False] * CW for _ in range(CH)]

    def capsule(self, a: tuple, b: tuple, radius: float, fill: tuple, shade: tuple, shade_side: int = 1) -> None:
        px = self.img.load()
        nx, ny = b[1] - a[1], -(b[0] - a[0])
        norm = math.hypot(nx, ny) or 1.0
        nx, ny = nx / norm * shade_side, ny / norm * shade_side
        for y in range(CH):
            for x in range(CW):
                d = _seg_dist(x, y, a, b)
                if d <= radius:
                    side = (x - a[0]) * nx + (y - a[1]) * ny
                    px[x, y] = shade if side > radius * 0.35 else fill
                    self.mask[y][x] = True

    def blob(self, center: tuple, rx: float, ry: float, fill: tuple, shade: tuple, light: tuple | None = None) -> None:
        px = self.img.load()
        for y in range(CH):
            for x in range(CW):
                dx, dy = (x - center[0]) / rx, (y - center[1]) / ry
                if dx * dx + dy * dy <= 1.0:
                    px[x, y] = shade if dy > 0.45 else (light if light and dy < -0.4 else fill)
                    self.mask[y][x] = True

    def outlined(self, color: tuple) -> Image.Image:
        out = self.img.copy()
        px = out.load()
        for y in range(CH):
            for x in range(CW):
                if self.mask[y][x]:
                    continue
                if any(0 <= x + dx < CW and 0 <= y + dy < CH and self.mask[y + dy][x + dx]
                       for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                    px[x, y] = color
        return out


def arm_layer(shoulder: tuple, elbow: tuple, hand: tuple, pal: dict, side: int = 1) -> Image.Image:
    layer = Layer()
    sleeve_end = (shoulder[0] + (elbow[0] - shoulder[0]) * 0.55, shoulder[1] + (elbow[1] - shoulder[1]) * 0.55)
    layer.capsule(sleeve_end, elbow, 1.25, pal["skin"], pal["skin3"], side)
    layer.capsule(elbow, hand, 1.15, pal["skin"], pal["skin3"], side)
    layer.blob(hand, 1.7, 1.6, pal["skin"], pal["skin3"])
    layer.capsule(shoulder, sleeve_end, 1.75, pal["shirt"], pal["shirt2"], side)
    return layer.outlined(pal["ol"])


def leg_layer(hip: tuple, knee: tuple, ankle: tuple, toe_dir: int, pal: dict, side: int = 1) -> Image.Image:
    layer = Layer()
    layer.capsule(hip, knee, 2.1, pal["pants"], pal["pants3"], side)
    layer.capsule(knee, ankle, 1.8, pal["pants"], pal["pants3"], side)
    layer.blob((ankle[0] + toe_dir, ankle[1]), 2.6 if toe_dir else 2.1, 1.5, pal["shoe"], pal["shoe2"], pal["shoe3"])
    img = layer.outlined(pal["ol"])
    px = img.load()
    for x in range(CW):            # sola clara na última linha do sapato, como nos originais
        y = ankle[1] + 1
        if 0 <= y < CH and layer.mask[y][x]:
            px[x, y] = pal["sole"]
    return img


# ---------------------------------------------------------------- tronco sem braços
def front_torso(neutral: Image.Image) -> Image.Image:
    """Cabeça + tronco da vista frontal sem os braços (eles são pintados por pose)."""
    out = crop_rows(neutral, 0, 24)
    paste(out, crop_rows(neutral, 24, 36, 10, 22))
    px = out.load()
    for y in range(24, 36):
        for x, inner in ((9, 10), (22, 21)):
            if px[inner, y][3] > 0:
                px[x, y] = P["ol"]
    return out


def back_torso(neutral: Image.Image) -> Image.Image:
    out = crop_rows(neutral, 0, 22)
    paste(out, crop_rows(neutral, 22, 36, 9, 23))
    px = out.load()
    for y in range(22, 36):
        for x, inner in ((8, 9), (23, 22)):
            if px[inner, y][3] > 0:
                px[x, y] = P["ol"]
    return out


def side_torso(neutral: Image.Image) -> Image.Image:
    """Perfil para a direita: mantém cabeça e mochila, repinta a frente do tronco sem o braço."""
    out = crop_rows(neutral, 0, 23)
    paste(out, crop_rows(neutral, 23, 36, 0, 13))
    px = out.load()
    for y in range(23, 36):
        for x in range(13, 19):
            if y == 23:
                color = P["ol"] if x == 18 else P["shirt3"]
            elif y <= 32:
                color = P["shirt"] if x < 16 else P["shirt2"]
            else:
                color = P["pants"] if x < 16 else P["pants3"]
            px[x, y] = color
        px[19, y] = P["ol"]
        if y == 35:
            for x in range(12, 20):
                px[x, y] = P["ol"]
    return out


# ---------------------------------------------------------------- poses de ação
# Coordenadas na célula 32×48 com o personagem de perfil para a direita, de frente
# e de costas. "drop" desce o tronco (agachar); "lean" adianta a cabeça (perfil).
# Braço: (ombro, cotovelo, mão). Perna: (quadril, joelho, tornozelo).
SIDE_POSES = {
    "pickup_0": {"bend": 1, "drop": 2, "lean": 1, "arm": ((16, 27), (18, 32), (20, 36)),
                 "legs": [((14, 37), (17, 41), (14, 45)), ((16, 37), (19, 41), (18, 45))]},
    "pickup_1": {"bend": 4, "drop": 6, "lean": 3, "arm": ((18, 31), (21, 37), (23, 43)),
                 "legs": [((14, 41), (14, 44), (10, 45)), ((16, 41), (21, 41), (19, 45))]},
    "pickup_2": {"bend": 4, "drop": 6, "lean": 3, "arm": ((18, 31), (21, 36), (22, 42)),
                 "legs": [((14, 41), (14, 44), (10, 45)), ((16, 41), (21, 41), (19, 45))]},
    "pickup_3": {"bend": 1, "drop": 1, "lean": 1, "arm": ((16, 26), (18, 32), (21, 31)),
                 "legs": [((14, 36), (15, 41), (13, 45)), ((16, 36), (18, 41), (18, 45))]},
    "tool_0": {"drop": 0, "lean": 0, "arm": ((15, 26), (18, 29), (21, 24)),
               "legs": [((14, 36), (12, 41), (11, 45)), ((16, 36), (19, 41), (20, 45))]},
    "tool_1": {"bend": 1, "drop": 1, "lean": 1, "arm": ((16, 27), (20, 28), (23, 29)),
               "legs": [((14, 37), (12, 41), (11, 45)), ((16, 37), (19, 41), (20, 45))]},
    "tool_2": {"bend": 3, "drop": 3, "lean": 2, "arm": ((17, 29), (21, 33), (23, 37)),
               "legs": [((14, 39), (12, 42), (10, 45)), ((16, 39), (21, 41), (21, 45))]},
    "water_0": {"bend": 0, "drop": 0, "lean": 1, "arm": ((16, 26), (19, 30), (22, 29)),
                "legs": [((14, 36), (14, 41), (13, 45)), ((16, 36), (18, 41), (18, 45))]},
    "water_1": {"drop": 1, "lean": 1, "arm": ((16, 27), (19, 31), (23, 31)),
                "legs": [((14, 37), (14, 41), (13, 45)), ((16, 37), (18, 41), (18, 45))]},
    "kneel_0": {"bend": 3, "drop": 7, "lean": 2, "arm": ((17, 32), (21, 37), (24, 42)),
                "legs": [((14, 42), (11, 45), (7, 45)), ((16, 42), (21, 41), (21, 45))]},
    "kneel_1": {"bend": 4, "drop": 8, "lean": 3, "arm": ((18, 33), (22, 39), (25, 44)),
                "legs": [((14, 43), (11, 45), (7, 45)), ((16, 43), (21, 42), (21, 45))]},
    # Agachado com as mãos à altura do peito (prancheta, frasco, regador no chão).
    "squat_0": {"bend": 2, "drop": 6, "lean": 2, "arm": ((17, 31), (19, 37), (22, 34)),
                "legs": [((14, 41), (14, 44), (10, 45)), ((16, 41), (21, 41), (19, 45))]},
    "squat_1": {"bend": 2, "drop": 6, "lean": 2, "arm": ((17, 31), (20, 37), (23, 36)),
                "legs": [((14, 41), (14, 44), (10, 45)), ((16, 41), (21, 41), (19, 45))]},
    # Enrolar mangueira / girar chave: a mão percorre um círculo à frente do joelho.
    "reel_0": {"bend": 3, "drop": 5, "lean": 2, "arm": ((17, 30), (21, 33), (24, 33)),
               "legs": [((14, 40), (15, 43), (11, 45)), ((16, 40), (21, 41), (19, 45))]},
    "reel_1": {"bend": 3, "drop": 5, "lean": 2, "arm": ((17, 30), (19, 36), (22, 39)),
               "legs": [((14, 40), (15, 43), (11, 45)), ((16, 40), (21, 41), (19, 45))]},
    # Girar o volante do registro: mão no alto / embaixo do aro, braços esticados para o
    # personagem ficar ao lado da caixa do registro sem cobri-la.
    "turn_0": {"bend": 1, "drop": 1, "lean": 1, "arm": ((16, 27), (23, 29), (29, 27)),
               "legs": [((14, 37), (12, 41), (11, 45)), ((16, 37), (19, 41), (20, 45))]},
    "turn_1": {"bend": 2, "drop": 2, "lean": 1, "arm": ((16, 28), (23, 32), (29, 33)),
               "legs": [((14, 38), (12, 41), (11, 45)), ((16, 38), (19, 41), (20, 45))]},
    # Serrar na bancada: braço estendido / recolhido.
    "saw_0": {"bend": 2, "drop": 1, "lean": 1, "arm": ((16, 27), (20, 31), (25, 31)),
              "legs": [((14, 37), (12, 41), (11, 45)), ((16, 37), (19, 41), (20, 45))]},
    "saw_1": {"bend": 1, "drop": 1, "lean": 0, "arm": ((16, 27), (16, 32), (20, 32)),
              "legs": [((14, 37), (12, 41), (11, 45)), ((16, 37), (19, 41), (20, 45))]},
    # Ajoelhado, braços estendidos à frente (encaixar a barreira / mergulhar o frasco).
    "reach_0": {"bend": 5, "drop": 8, "lean": 3, "arm": ((18, 33), (23, 37), (28, 40)),
                "legs": [((14, 43), (11, 45), (7, 45)), ((16, 43), (21, 42), (21, 45))]},
    # Pé da frente sobre a lâmina da pá, mãos no cabo.
    "dig_foot": {"drop": 0, "lean": 0, "arm": ((15, 26), (18, 30), (21, 27)),
                 "legs": [((14, 36), (13, 41), (12, 45)), ((16, 36), (20, 38), (22, 41))]},
    # Bancada (perfil, pouco usado: a bancada é trabalhada de costas para a câmera).
    "bench_0": {"drop": 0, "lean": 0, "arm": ((15, 26), (18, 29), (21, 24)),
                "legs": [((14, 36), (12, 41), (11, 45)), ((16, 36), (19, 41), (20, 45))]},
    "bench_1": {"bend": 1, "drop": 1, "lean": 1, "arm": ((16, 27), (20, 28), (23, 29)), "legs": [((14, 37), (12, 41), (11, 45)), ((16, 37), (19, 41), (20, 45))]},
    "bench_2": {"bend": 2, "drop": 1, "lean": 1, "arm": ((16, 27), (20, 30), (25, 29)), "legs": [((14, 37), (12, 41), (11, 45)), ((16, 37), (19, 41), (20, 45))]},
    "bench_3": {"bend": 1, "drop": 1, "lean": 0, "arm": ((16, 27), (17, 31), (21, 30)), "legs": [((14, 37), (12, 41), (11, 45)), ((16, 37), (19, 41), (20, 45))]},
    # Agachado batendo com os nós dos dedos no pilar rachado.
    "knock_0": {"bend": 2, "drop": 6, "lean": 2, "arm": ((17, 31), (21, 31), (23, 27)), "legs": [((14, 41), (14, 44), (10, 45)), ((16, 41), (21, 41), (19, 45))]},
    "knock_1": {"bend": 2, "drop": 6, "lean": 2, "arm": ((17, 31), (21, 30), (25, 29)), "legs": [((14, 41), (14, 44), (10, 45)), ((16, 41), (21, 41), (19, 45))]},
    # Em pé apontando para a ruína com o braço estendido.
    "point_0": {"bend": 1, "drop": 1, "lean": 1, "arm": ((16, 27), (21, 26), (26, 25)), "legs": [((14, 37), (12, 41), (11, 45)), ((16, 37), (19, 41), (20, 45))]},
}
FRONT_POSES = {
    "pickup_0": {"drop": 2, "arms": [((9, 27), (9, 32), (11, 37)), ((22, 27), (22, 32), (20, 37))],
                 "legs": [((13, 38), (12, 41), (12, 45)), ((18, 38), (19, 41), (19, 45))]},
    "pickup_1": {"drop": 6, "arms": [((9, 31), (9, 37), (12, 44)), ((22, 31), (22, 37), (19, 44))],
                 "legs": [((13, 42), (9, 43), (11, 45)), ((18, 42), (22, 43), (20, 45))]},
    "pickup_2": {"drop": 6, "arms": [((9, 31), (10, 37), (14, 43)), ((22, 31), (21, 37), (17, 43))],
                 "legs": [((13, 42), (9, 43), (11, 45)), ((18, 42), (22, 43), (20, 45))]},
    "pickup_3": {"drop": 1, "arms": [((9, 26), (9, 31), (13, 33)), ((22, 26), (22, 31), (18, 33))],
                 "legs": [((13, 37), (13, 41), (12, 45)), ((18, 37), (18, 41), (19, 45))]},
    "tool_0": {"drop": 0, "arms": [((9, 25), (13, 29), (20, 27)), ((22, 25), (24, 28), (23, 25))],
               "legs": [((13, 36), (12, 41), (11, 45)), ((18, 36), (19, 41), (20, 45))]},
    "tool_1": {"drop": 1, "arms": [((9, 26), (10, 31), (15, 33)), ((22, 26), (22, 31), (17, 33))],
               "legs": [((13, 37), (12, 41), (11, 45)), ((18, 37), (19, 41), (20, 45))]},
    "tool_2": {"drop": 3, "arms": [((9, 28), (10, 34), (15, 38)), ((22, 28), (22, 34), (17, 38))],
               "legs": [((13, 39), (11, 42), (11, 45)), ((18, 39), (20, 42), (20, 45))]},
    "water_0": {"drop": 0, "arms": [((9, 25), (9, 30), (13, 32)), ((22, 25), (23, 30), (20, 32))],
                "legs": [((13, 36), (13, 41), (12, 45)), ((18, 36), (18, 41), (19, 45))]},
    "water_1": {"drop": 1, "arms": [((9, 26), (9, 31), (14, 33)), ((22, 26), (23, 31), (21, 33))],
                "legs": [((13, 37), (13, 41), (12, 45)), ((18, 37), (18, 41), (19, 45))]},
    "kneel_0": {"drop": 7, "arms": [((9, 32), (9, 38), (13, 44)), ((22, 32), (22, 38), (18, 44))],
                "legs": [((13, 43), (10, 45), (11, 45)), ((18, 43), (22, 42), (20, 45))]},
    "kneel_1": {"drop": 8, "arms": [((9, 33), (10, 39), (14, 44)), ((22, 33), (21, 39), (17, 44))],
                "legs": [((13, 44), (10, 45), (11, 45)), ((18, 44), (22, 43), (20, 45))]},
    "squat_0": {"drop": 6, "arms": [((9, 31), (9, 37), (13, 36)), ((22, 31), (22, 37), (18, 36))],
                "legs": [((13, 42), (9, 43), (11, 45)), ((18, 42), (22, 43), (20, 45))]},
    "squat_1": {"drop": 6, "arms": [((9, 31), (9, 37), (13, 37)), ((22, 31), (21, 36), (17, 38))],
                "legs": [((13, 42), (9, 43), (11, 45)), ((18, 42), (22, 43), (20, 45))]},
    "reel_0": {"drop": 5, "arms": [((9, 30), (8, 35), (12, 36)), ((22, 30), (23, 36), (19, 40))],
               "legs": [((13, 41), (9, 43), (11, 45)), ((18, 41), (22, 43), (20, 45))]},
    "reel_1": {"drop": 5, "arms": [((9, 30), (8, 36), (12, 40)), ((22, 30), (23, 35), (19, 36))],
               "legs": [((13, 41), (9, 43), (11, 45)), ((18, 41), (22, 43), (20, 45))]},
    "turn_0": {"drop": 1, "arms": [((9, 26), (9, 31), (12, 29)), ((22, 26), (23, 31), (19, 33))],
               "legs": [((13, 37), (12, 41), (11, 45)), ((18, 37), (19, 41), (20, 45))]},
    "turn_1": {"drop": 1, "arms": [((9, 26), (8, 31), (12, 33)), ((22, 26), (23, 30), (19, 29))],
               "legs": [((13, 37), (12, 41), (11, 45)), ((18, 37), (19, 41), (20, 45))]},
    "saw_0": {"drop": 1, "arms": [((9, 26), (10, 31), (15, 35)), ((22, 26), (22, 31), (17, 35))],
              "legs": [((13, 37), (12, 41), (11, 45)), ((18, 37), (19, 41), (20, 45))]},
    "saw_1": {"drop": 1, "arms": [((9, 26), (9, 30), (14, 31)), ((22, 26), (22, 30), (17, 31))],
              "legs": [((13, 37), (12, 41), (11, 45)), ((18, 37), (19, 41), (20, 45))]},
    "reach_0": {"drop": 8, "arms": [((9, 33), (7, 38), (10, 43)), ((22, 33), (24, 38), (21, 43))],
                "legs": [((13, 44), (10, 45), (11, 45)), ((18, 44), (22, 43), (20, 45))]},
    "dig_foot": {"drop": 0, "arms": [((9, 25), (12, 29), (15, 28)), ((22, 25), (21, 29), (17, 27))],
                 "legs": [((13, 36), (12, 41), (12, 45)), ((18, 36), (20, 39), (20, 42))]},
    # Bancada de costas: a mão de trabalho (grip 1) sobe ao lado da cabeça até o tampo;
    # a outra segura a tábua (escondida atrás do corpo).
    "bench_0": {"drop": 0, "grip": 1, "arms": [((9, 25), (12, 22), (16, 19)), ((22, 25), (26, 19), (26, 9))], "legs": [((13, 36), (12, 41), (11, 45)), ((18, 36), (19, 41), (20, 45))]},
    "bench_1": {"drop": 1, "grip": 1, "arms": [((9, 26), (12, 23), (17, 20)), ((22, 26), (26, 21), (25, 15))], "legs": [((13, 37), (12, 41), (11, 45)), ((18, 37), (19, 41), (20, 45))]},
    "bench_2": {"drop": 0, "grip": 1, "arms": [((9, 25), (12, 21), (17, 18)), ((22, 25), (26, 18), (27, 11))], "legs": [((13, 36), (12, 41), (11, 45)), ((18, 36), (19, 41), (20, 45))]},
    "bench_3": {"drop": 1, "grip": 1, "arms": [((9, 26), (12, 23), (17, 20)), ((22, 26), (25, 22), (24, 18))], "legs": [((13, 37), (12, 41), (11, 45)), ((18, 37), (19, 41), (20, 45))]},
    "knock_0": {"drop": 5, "grip": 1, "arms": [((9, 30), (9, 35), (12, 37)), ((22, 30), (26, 27), (26, 22))], "legs": [((13, 41), (9, 43), (11, 45)), ((18, 41), (22, 43), (20, 45))]},
    "knock_1": {"drop": 5, "grip": 1, "arms": [((9, 30), (9, 35), (12, 37)), ((22, 30), (26, 25), (25, 19))], "legs": [((13, 41), (9, 43), (11, 45)), ((18, 41), (22, 43), (20, 45))]},
    "point_0": {"drop": 0, "grip": 1, "arms": [((9, 25), (9, 30), (11, 35)), ((22, 25), (26, 25), (29, 23))], "legs": [((13, 36), (12, 41), (11, 45)), ((18, 36), (19, 41), (20, 45))]},
}


def compose_side(torso: Image.Image, pose: dict, pal: dict) -> tuple:
    out = blank()
    back_pal = {**pal, "pants": pal["pants2"], "shoe": pal["shoe2"]}
    paste(out, leg_layer(*pose["legs"][0], toe_dir=1, pal=back_pal), 0, -1)
    paste(out, leg_layer(*pose["legs"][1], toe_dir=1, pal=pal), 0, -1)
    bend = pose.get("bend", 0)
    for y in range(23, 36):          # tronco inclina: o ombro avança mais que o quadril
        paste(out, crop_rows(torso, y, y + 1), round(bend * (35 - y) / 12), pose["drop"])
    paste(out, crop_rows(torso, 0, 23), bend + pose["lean"] // 2, pose["drop"])
    shoulder, elbow, hand = pose["arm"]
    paste(out, arm_layer(shoulder, elbow, hand, pal))
    clean_orphans(out)
    return out, hand


def compose_front(torso: Image.Image, pose: dict, pal: dict, back: bool) -> tuple:
    out = blank()
    arms = [arm_layer(s, e, h, pal, side=-1 if i == 0 else 1) for i, (s, e, h) in enumerate(pose["arms"])]
    if back:
        for arm in arms:
            paste(out, arm)
    for i, leg in enumerate(pose["legs"]):
        paste(out, leg_layer(*leg, toe_dir=0, pal=pal, side=-1 if i == 0 else 1), 0, -1)
    paste(out, torso, 0, pose["drop"])
    if not back:
        for arm in arms:
            paste(out, arm)
    clean_orphans(out)
    if "grip" in pose:
        # Quadros de uma mão só: o ponto de ferramenta é a mão que trabalha.
        return out, pose["arms"][pose["grip"]][2]
    (ax, ay), (bx, by) = pose["arms"][0][2], pose["arms"][1][2]
    return out, (round((ax + bx) / 2), round((ay + by) / 2))


def action_sheet(frames: dict) -> tuple:
    """Planilha 28 colunas × 4 linhas (baixo, esquerda, direita, cima) e pontos de mão."""
    front = front_torso(frames[0, 1])
    back = back_torso(frames[3, 1])
    side = side_torso(frames[2, 1])
    sheet = Image.new("RGBA", (CW * len(ACTION_COLUMNS), CH * 4), T)
    hands: dict = {d: [] for d in ("down", "left", "right", "up")}
    for c, name in enumerate(ACTION_COLUMNS):
        down, hand_down = compose_front(front, FRONT_POSES[name], P, back=False)
        up, hand_up = compose_front(back, FRONT_POSES[name], P, back=True)
        right, hand_right = compose_side(side, SIDE_POSES[name], P)
        left, hand_left = mirror(right), (CW - 1 - hand_right[0], hand_right[1])
        for r, (img, hand, key) in enumerate(((down, hand_down, "down"), (left, hand_left, "left"),
                                              (right, hand_right, "right"), (up, hand_up, "up"))):
            sheet.paste(img, (c * CW, r * CH))
            hands[key].append([hand[0] - 16, hand[1] - 47])
    return sheet, hands


def main() -> None:
    player = build_character("jogador")
    bare = build_character("jogador", depack=True)
    lia = build_character("lia")
    walk_sheet(player, P["skin2"], P["skin3"]).save(OUT / "player_walk8.png")
    walk_sheet(bare, P["skin2"], P["skin3"]).save(OUT / "player_walk8_sem_mochila.png")
    walk_sheet(lia, hexc("ef9e52"), hexc("d58732")).save(OUT / "lia_walk8.png")
    sheet, hands = action_sheet(player)
    sheet.save(OUT / "player_actions.png")
    action_sheet(bare)[0].save(OUT / "player_actions_sem_mochila.png")
    (OUT / "player_actions_hands.json").write_text(
        json.dumps({"columns": ACTION_COLUMNS, "hands": hands}, indent=1) + "\n", encoding="utf-8", newline="\n")


if __name__ == "__main__":
    main()
