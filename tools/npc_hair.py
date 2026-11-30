"""Cabelo dos moradores no lugar do boné/capacete (usado por tools/gen_npc_frames.py).

As planilhas base (jogador sem mochila e Lia) têm boné/capacete. Os moradores não usam
chapéu: a região do boné vira cabelo desenhado por regras, em coordenadas da cabeça do
quadro parado de cada direção (os quadros de passagem sobem 1 px, como no gerador).

Por direção (linha da planilha) há:
- CUT: última linha (y) da região do boné que é redesenhada; abaixo dela ficam a franja
  e o cabelo originais, recoloridos pela rampa "hair" do morador;
- BRIM: caixas da aba que sai da silhueta da cabeça nas vistas de lado, apagadas antes.

Estilos (HairStyle.kind):
- "short": cabelo curto penteado, com risca de lado e brilho em arco (Carlos);
- "curly": cachos curtos, textura de bolinhas com brilho (Tiago);
- "buzz": cabelo branco bem curto, rente à cabeça, com a testa à mostra (Seu Bento);
- "pulled": cabelo puxado para trás, rente à cabeça; os rabos baixos da base ficam
  (Dona Cida).
"""
from __future__ import annotations

from dataclasses import dataclass, field

T = (0, 0, 0, 0)
FRONT, SIDE_LEFT, SIDE_RIGHT, BACK = "front", "left", "right", "back"
# Linhas da planilha: baixo, esquerda, direita, cima, baixo-esq., baixo-dir., cima-esq., cima-dir.
VIEW = [FRONT, SIDE_LEFT, SIDE_RIGHT, BACK, FRONT, FRONT, BACK, BACK]
# Lado para onde o rosto aponta (-1 esquerda, 1 direita, 0 frente/costas).
LOOK = [0, -1, 1, 0, -1, 1, -1, 1]

CUT = {
    "player": [10, 10, 10, 11, 10, 10, 11, 11],
    "lia": [9, 9, 9, 15, 9, 9, 15, 15],
}
# Vistas de lado: atrás da linha do rosto (x >= split olhando para a esquerda, x <= split
# olhando para a direita) o boné desce mais e tudo até essa linha (y) é redesenhado.
CUT_BACK = {
    "player": {1: (14, 14), 2: (17, 14)},
    "lia": {1: (13, 13), 2: (18, 13)},
}
# Abaixo de CUT e até DEEP, só pixels de boné/cabelo/contorno interno são redesenhados
# (pele, olhos e o resto do rosto ficam): nuca nas costas e cabelo atrás da orelha de lado.
DEEP = {
    "player": [10, 19, 19, 20, 10, 10, 20, 20],
    "lia": [9, 16, 16, 16, 9, 9, 16, 16],
}
# Abas laterais (x0, y0, x1, y1) a apagar, por linha.
BRIM = {
    "player": {1: [(4, 7, 8, 11)], 2: [(23, 6, 27, 10)]},
    "lia": {1: [(4, 6, 6, 10)], 2: [(25, 6, 27, 10)]},
}


def hexc(value: str) -> tuple:
    value = value.lstrip("#")
    return (int(value[0:2], 16), int(value[2:4], 16), int(value[4:6], 16), 255)


@dataclass
class HairStyle:
    kind: str
    # Rampa do cabelo do escuro ao claro (contorno, sombra, base, claro, brilho).
    ramp: list[str]
    # Pele (testa do raspado): sombra, base, claro, brilho.
    skin: list[str] = field(default_factory=list)
    # Quantas linhas a cúpula desce em relação ao boné (o boné é mais alto que a cabeça).
    lower: int = 1


def _noise(x: int, y: int) -> int:
    """Ruído determinístico 0..6 para espalhar mechas sem listras."""
    return ((x * 73856093) ^ (y * 19349663) ^ (x * y * 83492791)) % 7


def _opaque(out, x, y) -> bool:
    w, h = out.size
    return 0 <= x < w and 0 <= y < h and out.getpixel((x, y))[3] > 0


def apply_hair(out, base: str, row: int, ox: int, oy: int, style: HairStyle, group_at=None, cell_w: int = 32) -> None:
    """Redesenha a região do boné como cabelo no quadro (ox, oy) já recolorido.
    oy já inclui o deslocamento da cabeça (dy) do quadro. group_at(x, y) devolve o grupo
    de cor original do pixel (coordenadas da cabeça) ou None se transparente."""
    view, look = VIEW[row], LOOK[row]
    for x0, y0, x1, y1 in BRIM[base].get(row, []):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                out.putpixel((ox + x, oy + y), T)
    cut = CUT[base][row]
    deep = DEEP[base][row]
    if style.kind == "buzz" and view == FRONT:
        deep = max(deep, 13)  # a franja original vira testa

    def hairlike(x, y) -> bool:
        if group_at is None:
            return False
        group = group_at(x, y)
        if group in ("cap", "hair"):
            return True
        if group == "line":
            # Contorno interno (borda do boné); olhos, boca e contorno do rosto encostam na pele.
            return all(group_at(nx, ny) != "skin" for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)))
        return False

    if style.kind == "buzz" and view == FRONT:
        cut = max(cut, 13)
    split = CUT_BACK[base].get(row)

    def full(x, y) -> bool:
        if y <= cut:
            return True
        if split:
            behind = x >= split[0] if look < 0 else x <= split[0]
            return behind and y <= split[1]
        return False

    zone = {(x, y) for y in range(0, deep + 1) for x in range(cell_w)
            if 0 <= oy + y and _opaque(out, ox + x, oy + y) and (full(x, y) or hairlike(x, y))}
    if not zone:
        return
    # A cúpula desce `lower` linhas: o alto do boné vira transparente, coluna a coluna.
    if style.lower > 0:
        for x in {p[0] for p in zone}:
            column = sorted(y for (px, y) in zone if px == x)
            for y in column[:style.lower]:
                if y < cut - 2:
                    zone.discard((x, y))
                    out.putpixel((ox + x, oy + y), T)
    xs = [p[0] for p in zone]
    ys = [p[1] for p in zone]
    left, right, top, bottom = min(xs), max(xs), min(ys), max(ys)
    cx = (left + right) / 2.0
    width = right - left

    ramp = [hexc(c) for c in style.ramp]  # 0 contorno .. 4 brilho
    skin = [hexc(c) for c in style.skin] if style.skin else []
    outline = ramp[0]

    def is_edge(x, y) -> bool:
        for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1)):
            if (nx, ny) not in zone and not _opaque(out, ox + nx, oy + ny):
                return True
        return False

    def near_edge(x, y) -> bool:
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                if (x + dx, y + dy) not in zone and not _opaque(out, ox + x + dx, oy + y + dy):
                    return True
        return False

    # Brilho em arco, do lado da luz (de cima, um pouco para a frente do rosto).
    shine_x = cx + (look * 2 if look else -1.5)
    shine_y = top + 3.2
    rx, ry = max(width * 0.30, 3.0), 2.2

    def tone(x, y) -> int:
        if is_edge(x, y):
            return 0
        t = 2
        if near_edge(x, y):
            t = 1
        e = ((x - shine_x) / rx) ** 2 + ((y - shine_y) / ry) ** 2
        if 0.55 <= e <= 1.25 and y <= shine_y + 0.5:
            t = 4 if e < 0.9 else 3
        elif e < 0.55:
            t = 3
        n = _noise(x, y)
        # Nuca e base mais escuras nas costas e de lado (o cabelo faz sombra embaixo).
        if view != FRONT and t == 2 and y >= top + (bottom - top) * 0.72:
            t = 1
        if style.kind == "buzz":
            # Cabelo raspado: pontilhado fino e regular, sem mechas nem volume.
            if t == 2 and (x + y) % 2 == 0 and n in (0, 1, 4):
                t = 1
            elif t == 3 and n == 0:
                t = 2
            return t
        if style.kind == "short":
            # Mechas: tracinhos escuros e claros espalhados, sem padrão regular.
            if view in (FRONT, BACK):
                part = cx + (3 if view == FRONT else -3) * (1 if look >= 0 else -1)
                if abs(x - part) < 0.6 and y <= top + 3 and t >= 2:
                    return 1
            if t == 2 and n == 0:
                t = 1
            elif t == 2 and n == 3 and y < (top + bottom) / 2:
                t = 3
        elif style.kind == "curly":
            # Cachos: bolinhas claras e sombra embaixo de cada uma.
            if t >= 1:
                if (x % 3 == 1 and y % 3 == 0) or (x % 3 == 2 and y % 3 == 2 and x > left + 1):
                    t = max(t, 3)
                elif (x % 3 == 1 and y % 3 == 1) or (x % 3 == 2 and y % 3 == 0):
                    t = min(t, 1) if t < 4 else t
        elif style.kind == "pulled":
            # Cabelo puxado para trás: tracinhos que seguem o penteado.
            if t == 2 and view in (FRONT, BACK) and int(abs(x - cx)) % 4 == 2 and y % 2 == 0:
                t = 1
            elif t == 2 and view in (SIDE_LEFT, SIDE_RIGHT) and (x * -look + y) % 4 == 0 and y % 2 == 0:
                t = 1
            elif t == 2 and n == 3 and y < (top + bottom) / 2:
                t = 3
        return t

    def forehead(x, y) -> bool:
        """Raspado de frente: abaixo da linha do cabelo (com entradas nas têmporas) é testa."""
        if style.kind != "buzz" or view == BACK:
            return False
        if view != FRONT:
            # De lado: a testa fica na frente da cabeça, abaixo da linha do cabelo.
            ahead = (x - cx) * look / max(width, 1)  # > 0 na direção do rosto
            return ahead > 0.12 and y > top + 4 + (1 if ahead < 0.3 else 0)
        dx = abs(x - cx)
        if dx > width / 2.0 - 2.5:
            return False  # laterais: cabelo até a orelha
        hairline = top + 4 + (1 if 2.5 <= dx <= 5.5 else 0)
        return y > hairline

    for (x, y) in sorted(zone):
        if forehead(x, y) and not is_edge(x, y):
            out.putpixel((ox + x, oy + y), skin[0] if near_edge(x, y) else skin[2])
            continue
        t = tone(x, y)
        out.putpixel((ox + x, oy + y), outline if t == 0 else ramp[t])
