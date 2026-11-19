# Animação dos personagens

As planilhas abaixo são geradas por `tools/gen_character_frames.py` (Python + Pillow) a partir das
spritesheets originais `assets/art/raw/jogador_spritesheet_96x192.png` e
`assets/art/raw/lia_spritesheet_96x192.png`, que continuam intactas. Cabeça, rosto, boné, cabelo,
tronco e mochila são os pixels desenhados à mão; braços e pernas das poses de ação são pintados
pelo gerador com a mesma paleta (camiseta azul, calça escura, sapatos marrons, pele) e contorno
escuro de 1 px.

```sh
py tools/gen_character_frames.py   # regrava os PNGs de assets/art/
```

Todas as células têm **32 × 48 px**, pé na linha y = 46 e âncora `CharacterArt.FOOT = (16, 47)`.

## Caminhada em 8 direções

`assets/art/player_walk8.png`, `assets/art/player_walk8_sem_mochila.png`, `assets/art/lia_walk8.png`
— 160 × 384 px, 5 colunas × 8 linhas.

| Coluna | Quadro |
|---|---|
| 0 | parado (ocioso) |
| 1 | contato (passo A) |
| 2 | passagem — corpo 1 px acima, pé da frente fora do chão |
| 3 | contato oposto (passo B) |
| 4 | passagem — corpo 1 px acima, o outro pé fora do chão |

| Linha | Direção (`CharacterArt.DIRECTION_ROWS`) |
|---|---|
| 0 | baixo `(0, 1)` |
| 1 | esquerda `(-1, 0)` |
| 2 | direita `(1, 0)` |
| 3 | cima `(0, -1)` |
| 4 | baixo-esquerda `(-1, 1)` |
| 5 | baixo-direita `(1, 1)` |
| 6 | cima-esquerda `(-1, -1)` |
| 7 | cima-direita `(1, -1)` |

As quatro primeiras linhas mantêm a ordem da planilha antiga. A mesma cabeça é usada em todos os
quadros de uma direção (sem tremor) e pixels soltos são removidos. As diagonais usam a vista em 3/4
da mesma direção vertical: baixo-* parte da vista de frente (rosto e alças deslocados para o lado,
aba do boné virada) e cima-* da vista de costas (a mochila escorrega e aparece a bochecha), sempre
com as pernas da própria vista e os pés virados 1 px para o lado. (A primeira versão punha pernas de
perfil sob o tronco de frente, o que fazia o personagem parecer andar de lado.)

Ao andar, soltar uma das teclas da diagonal até 0,08 s antes da outra mantém a diagonal
(`DIAGONAL_GRACE` em `exploration.gd`); cada nova direção começa em pixel inteiro, e a Lia só troca de
setor com 12° de folga (`CharacterArt.facing8_sticky`). `tests/capture_diagonal_walk.gd` reproduz
W+D, S+A, W+A e S+D em cena real e grava `docs/previews/animacao/diagonal-fix-*.png`. A versão sem
mochila aplica a mesma regra de `CharacterArt._remove_pack_from_frame` antes de montar os quadros.

`CharacterArt.frame_region(direção, passo)` escolhe a linha por setores de 45° (`facing8`) e a
coluna `0` (passo < 0) ou `1 + passo % 4`. Correr (Shift) usa o mesmo ciclo mais rápido.

## Ações do jogador

`assets/art/player_actions.png` e `assets/art/player_actions_sem_mochila.png` — 352 × 192 px,
11 colunas × 4 linhas (baixo, esquerda, direita, cima). Diagonais usam o eixo dominante
(`CharacterArt.cardinal`).

| Coluna | Nome | Pose |
|---|---|---|
| 0 | `pickup_0` | dobra os joelhos, braços começam a descer |
| 1 | `pickup_1` | agachado, tronco inclinado, mãos no chão |
| 2 | `pickup_2` | agachado, mãos fecham sobre o item |
| 3 | `pickup_3` | levanta segurando o item junto ao corpo |
| 4 | `tool_0` | ferramenta erguida (preparação do golpe) |
| 5 | `tool_1` | meio do golpe, braços à frente |
| 6 | `tool_2` | golpe no chão, tronco abaixado |
| 7 | `water_0` | segura o regador à frente |
| 8 | `water_1` | regador inclinado, despejando |
| 9 | `kneel_0` | ajoelhado, mãos à frente |
| 10 | `kneel_1` | ajoelhado, mãos no chão (plantar/colocar barreira) |

`CharacterArt.ACTION_HANDS[linha][coluna]` guarda o ponto da mão de cada quadro, relativo ao pé
(o gerador também grava `assets/art/player_actions_hands.json`). `FieldAction` desenha pá, martelo,
regador, muda, barreira, prancheta, tábuas e mangueira (`WorldProps`) presos a esse ponto; de
costas o item é desenhado atrás do corpo, nas demais direções na frente.

## Ações no jogo (`scripts/exploration/field_action.gd`)

| Ação | Quadros |
|---|---|
| pegar tábuas / recolher resíduo | `pickup_0 → 1 → 2 → 3`; o item sai do chão em `GRAB_AT` (45 % do gesto) |
| cavar / reparar | `tool_0 → 1 → 2` repetido 3× (cavar) ou 4× (reparar) |
| inspecionar | `tool_1` com a prancheta |
| regar | `water_0`, `water_1` despejando, `water_0` |
| plantar / barreira | `pickup_0 → kneel_0 → kneel_1` |

Antes do gesto o jogador dá alguns passos (até 0,45 s, com colisão) para o alvo ficar ao alcance
das mãos. O resultado continua sendo aplicado só no fim; Esc cancela em qualquer momento sem gastar
nem recolher nada, e a barra de progresso é a mesma.

## Prévias

`docs/previews/animacao/` — tiras ampliadas 4× (nearest) e GIFs, antes e depois:
`pegar-do-chao`, `cavar`, `regar`, `plantar`, `reparar`, `barreira`, `recolher-residuo`
(linhas: direita, baixo, cima) e `andar-8-direcoes-jogador` / `-lia` (linhas na ordem da planilha: baixo, esquerda, direita, cima, baixo-esquerda, baixo-direita, cima-esquerda, cima-direita; colunas parado + 4 passos). Regerar com sessão gráfica:

```sh
Godot --path . -s res://tests/capture_animation_strips.gd
```

O "antes" usa `tests/preview_legacy_action.gd`, cópia do desenho anterior de `field_action.gd`.
