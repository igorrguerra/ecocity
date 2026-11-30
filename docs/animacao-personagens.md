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

`assets/art/player_actions.png` e `assets/art/player_actions_sem_mochila.png` — 896 × 192 px,
28 colunas × 4 linhas (baixo, esquerda, direita, cima). Diagonais usam o eixo dominante
(`CharacterArt.cardinal`). As colunas 0–10 são as mesmas, pixel a pixel, da versão anterior.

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
| 10 | `kneel_1` | ajoelhado, mãos no chão |
| 11 | `squat_0` | agachado, mãos à altura do peito (prancheta, frasco, regador no chão) |
| 12 | `squat_1` | agachado, mão da frente desce (anotar, abrir tampa) |
| 13 | `reel_0` | agachado, mão no alto do círculo (enrolar mangueira, girar chave) |
| 14 | `reel_1` | agachado, mão embaixo do círculo |
| 15 | `turn_0` | em pé, mãos no volante: uma em cima, outra embaixo |
| 16 | `turn_1` | idem, mãos trocadas e corpo 1 px abaixo (girando) |
| 17 | `saw_0` | serrote empurrado, braço estendido |
| 18 | `saw_1` | serrote puxado, braço recolhido |
| 19 | `reach_0` | ajoelhado na margem, braços estendidos à frente (barreira, frasco) |
| 20 | `dig_foot` | pé da frente sobre a lâmina da pá, mãos no cabo |
| 21–22 | `bench_0`, `bench_1` | de costas na bancada: mão de trabalho erguida / batendo sobre o tampo |
| 23–24 | `bench_2`, `bench_3` | de costas na bancada: serrote empurrado / puxado |
| 25–26 | `knock_0`, `knock_1` | agachado, batendo com os nós dos dedos no pilar |
| 27 | `point_0` | em pé, braço estendido apontando para a ruína |

`CharacterArt.ACTION_HANDS[linha][coluna]` guarda o ponto da mão de cada quadro, relativo ao pé
(o gerador também grava `assets/art/player_actions_hands.json`; de frente/costas é o ponto médio
das duas mãos). `FieldAction` desenha os itens (`WorldProps`) presos a esse ponto; de costas o item
e os efeitos são desenhados atrás do corpo, nas demais direções na frente.

## Ações no jogo (`scripts/exploration/field_action.gd`)

Cada kind tem a própria sequência de quadros (`frame()`), o item na mão em cada fase
(`held_item()`) e efeitos no chão/água. O resultado é aplicado só no fim; Esc cancela sem gastar nada.

| Kind | Onde | Duração | O que mostra |
|---|---|---|---|
| `pickup` | tábuas (M1) | 1,1 s | `pickup_0 → 1 → 2 → 3`; as tábuas saem do chão em `GRAB_AT` (45 %) e vão junto ao corpo |
| `salvage` | depósitos de resíduos (M2) | 1,7 s | para na borda do monte; recolhe lata, garrafa PET e saco um a um para a sacola de coleta (`pickup_2 → squat_0` 3×), amarra a sacola e só no fim puxa a mangueira (o monte some em 76 %) e a enrola no braço e no ombro |
| `barrier` | estacas do córrego (M2) | 1,5 s | vai até a beira d'água (alvo = margem, `restoration.gd _bank_point`), ajoelha virado para o córrego e carrega um feixe de tábuas, ajoelha e encaixa as pranchas atravessando o córrego de margem a margem (`BARRIER_SPAN`), com respingo e ondas; no fim crava as estacas nas margens (no mundo, `WorldProps.draw_plank_barrier` desenha a barreira instalada com o óleo represado a montante) |
| `inspect` | apoios da ponte (M1) | 1,5 s | olha para a ruína (alvo lido do callback): na **cabeceira** agacha junto ao pilar rachado e bate nele (`knock_0/1`, ondinhas e pó), depois anota; no **apoio** do rio aponta da margem (linha de visada), inclina-se e anota, e aponta de novo; no fim surge o selo de análise (lupa, medidas e "!") sobre a ruína |
| `repair` | bancada da oficina (M1) | 2,2 s | sempre de frente para a bancada (de costas para a câmera, `FieldAction.FACING`), colado ao tampo; tábua presa no grampo sobre o tampo; três marteladas no prego (faíscas e poeira), três passadas de serrote (corte crescendo, serragem caindo pela borda) e dois apertos de chave no grampo |
| `valve` | registro do cano (M2) | 2,0 s | alvo = ponto do cano; para em terra à esquerda da caixa do registro (pé em cano − (20, 0), braços esticados em `turn_0/1`), com as mãos no volante fixo `cano + WorldProps.PIPE_WHEEL` (= `RestorationWorld.VALVE_WHEEL`); gira, os raios giram sobre o volante do mundo e o corpo acompanha |
| `filter` | filtro da cisterna (M2) | 2,2 s | abre a tampa, ergue o refil sujo e o deixa ao lado, encaixa o refil limpo e aperta com a chave (`reel_0/1`) |
| `dig` | preparar solo | 1,8 s | ergue a pá, pisa na lâmina (`dig_foot`) e alavanca (`tool_2`) 3×; terra voando e cova crescendo |
| `plant` | plantar | 2,0 s | ajoelha, cava a cova com a mão (terra espirrando), segura a muda da espécie escolhida (`WorldProps.draw_seedling`, lida do callback; ipê no tutorial), põe na cova e aperta a terra |
| `water` | regar canteiros | 1,6 s | regador inclina aos poucos e balança, fio de gotas, respingos e terra escurecendo |
| `fill` | torneira da cisterna (M2) | 1,6 s | agacha com o regador sob a torneira, a água sobe dentro dele, segura pela alça e levanta pesado (corpo desce 1 px, pingos) |
| `sample` | estacas de coleta (M2) | 1,4 s | vai até a beira d'água ao lado da estaca, ajoelha virado para o córrego, mergulha o frasco na superfície (anel na água), ergue e observa; a pose fica mantida (`hold`) enquanto o minijogo está aberto |

Antes do gesto o jogador dá alguns passos (até 0,45 s, com colisão) para o alvo ficar ao alcance
das mãos. A barra de progresso é discreta, acima da cabeça (22 × 3 px), para não cobrir mãos,
itens nem o chão à frente.

### Manter a pose enquanto uma janela está aberta (`hold` / `release`)

```gdscript
# restoration.gd: o gesto "sample" termina em _open_sampler, que abre o minijogo de coleta
# e chama _hold_sample_pose(true); fechar/cancelar/terminar chama _hold_sample_pose(false).
field_action.hold("sample")   # ou hold() para repetir o último kind; hold(kind, ponto) troca o alvo
# ... minigame aberto: o jogador continua ajoelhado com o frasco à frente ...
field_action.release()        # ao fechar a janela
```

`hold()` deixa a ação ativa sem prazo nem callback, congelada em `FieldAction.HOLD_AT[kind]`
(amostra: 80 %, frasco cheio erguido) com um balanço leve; a barra some. Como `active` fica
verdadeiro, o jogador não anda nem interage, e Esc no mundo chama `cancel()`, que também solta a
pose. `holding` informa se a pose está mantida.

## Moradores

`tools/gen_npc_frames.py` gera `assets/art/npc_{carlos,bento,tiago,cida}_walk8.png`, no mesmo layout da caminhada (5 × 8, células 32 × 48, pé em (16, 47)), desenhados com `CharacterArt.draw_npc`.

```sh
py tools/gen_npc_frames.py   # regrava as planilhas dos moradores
```

Cada morador parte de uma planilha de caminhada existente: Carlos, Seu Bento e Tiago da do jogador sem mochila; Dona Cida da da Lia. Todas as cores das planilhas base estão classificadas em grupos (boné, cabelo, pele, camisa, calça, sapato, contorno). O gerador troca cada grupo por uma rampa nova na mesma ordem de luminância, preservando contorno e sombreamento. Cores compartilhadas são decididas pela posição na célula: sombra da pele e sapato do jogador, realces do rosto e da camisa da Lia, botas e cabelo da Lia.

Edições de forma, em coordenadas da cabeça (iguais em todos os quadros de uma direção, com o deslocamento de 1 px dos quadros de passagem):

- **Carlos:** igual ao retrato do diálogo: cabelo escuro penteado com as têmporas grisalhas, bigode escuro e terno azul-marinho com lapelas; no decote em V, camisa azul-clara e gravata verde com nó, broche de folha na lapela, bolsinho e botões (de costas, gola da camisa e fenda do paletó). A alça da mochila que sobra na base vira paletó.
- **Seu Bento:** cabelo branco bem curto (raspado), rente à cabeça, com a testa à mostra; bigode branco, camisa xadrez e calça cáqui.
- **Tiago:** cabelo preto cacheado, camiseta amarela e pele morena.
- **Dona Cida:** cabelo grisalho puxado para trás, rente à cabeça, com os rabos baixos; avental lilás e saia marrom.

Só a Lia (capacete) e o jogador (boné) usam chapéu. Nos moradores, `tools/npc_hair.py` redesenha a região do boné/capacete da planilha base como cabelo, por direção: apaga a aba que sai da cabeça nas vistas de lado, baixa a cúpula (o boné é mais alto que a cabeça) e pinta o cabelo por regras (contorno, sombra na borda e na nuca, brilho em arco e textura do estilo: mechas, cachos, raspado ou puxado para trás). Abaixo da linha do boné, só pixels de cabelo/boné/contorno interno são redesenhados, então olhos, orelhas e rosto ficam intactos. Os reflexos em tom de pele do cabelo da Lia, fora do rosto, viram cabelo na Dona Cida.

Os retratos dos diálogos (`assets/art/portraits/{bento_feliz,bento_preocupado,tiago_feliz,cida_feliz}.png`) estão registrados em `assets/GENERATION.md`.

## Prévias

`docs/previews/animacao/` — tiras ampliadas 4× (nearest) e GIFs, antes e depois.

Interações (`interacoes-<nome>-antes.png`, `-depois.png`, `-antes-depois.png` e `interacoes-<nome>.gif`)
para `pickup`, `salvage`, `barrier`, `inspect`, `repair-bancada`, `valve`, `filter`, `dig`, `plant`,
`water`, `fill` e `sample`. "Depois" tem as linhas direita, esquerda, baixo e cima; "antes" e
"antes-depois" mostram direita e baixo, com 10 instantes do gesto. O "antes" usa
`tests/preview_previous_action.gd` (cópia do desenho anterior) com o kind que era usado
(`repair` para registro e filtro, `water` para encher o regador, `inspect` para a amostra).
Situações no cenário real (`bancada-*`, `inspecao-cabeceira-*`, `inspecao-apoio-*`, `m2-amostra-*`,
`m2-registro-*`, `m2-barreira-*`, `m2-residuos-*`, com `-antes`, `-depois` e `-antes-depois`):
`tests/capture_bench_inspect.gd`, recortando a tela em volta do jogador. O "antes" é o mesmo script
rodado numa cópia do commit anterior com sufixo `antes`. O projeto abre em tela cheia: use sempre
`--windowed` junto com a posição fora da tela.

```sh
Godot --path . --windowed --position -10000,-10000 --audio-driver Dummy --resolution 1280x720 -s res://tests/capture_bench_inspect.gd
```

Regerar fora da tela (não abre janela visível) e montar os GIFs:

```sh
Godot --path . --windowed --position -10000,-10000 --audio-driver Dummy --resolution 1280x720 -s res://tests/capture_interactions.gd
py tests/make_interaction_gifs.py
```

Versão anterior: `pegar-do-chao`, `cavar`, `regar`, `plantar`, `reparar`, `barreira`, `recolher-residuo`
(linhas: direita, baixo, cima) e `andar-8-direcoes-jogador` / `-lia` (linhas na ordem da planilha: baixo, esquerda, direita, cima, baixo-esquerda, baixo-direita, cima-esquerda, cima-direita; colunas parado + 4 passos), com `tests/capture_animation_strips.gd` e `tests/preview_legacy_action.gd`.
