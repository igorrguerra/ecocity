# Medição de renderização

Comparação local em 11/11/2026: Apple M2, macOS, Godot 4.7.2, OpenGL Compatibility, janela lógica de 1280×720, VSync desligado e FPS sem limite durante o benchmark. O teste percorre a mesma oscilação horizontal na vila, aquece cada cena, descarta os 31 quadros iniciais e mede 209 quadros após o desenho.

| Versão | Tempo médio de quadro | Percentil 95 |
| --- | ---: | ---: |
| Antes, commit `d52833f` | 4,09 ms | 4,91 ms |
| Cenário estático e personagens separados | 2,33 ms | 3,32 ms |

Nessa execução, a média caiu aproximadamente **43%**. Uma execução anterior mediu 5,17 → 2,10 ms. A variação entre execuções é esperada; o teste mede esta cena nesta máquina, sem representar todos os dispositivos nem todas as situações do jogo. O benchmark não fornece uma meta universal de FPS.

## Água animada (18/11/2026)

Rio da vila, córrego, brejo, lago e cisterna passaram a ser desenhados por `WaterSurface` (`scripts/exploration/water_surface.gd`): um `ColorRect` por área de água com shader `canvas_item` (`assets/shaders/river_flow.gdshader` e `still_water.gdshader`). A cada quadro só muda o parâmetro `flow_time` do material; o cenário estático continua em cache e a ponte, as boias, o cano e as folhas do lago ficam em `WaterOverlay`, redesenhado apenas junto com o cenário. O teste `tests/test_water.gd` confirma que 120 quadros com o jogador andando junto ao rio não provocam nenhum redesenho do cenário nem da ponte, e que uma mudança da missão provoca exatamente um.

Medição local: Windows 11, AMD Radeon RX 6600, Godot 4.7.2, OpenGL Compatibility, 1280×720, VSync desligado, mesmo percurso de `tests/benchmark_rendering.gd` (209 quadros medidos). Além da posição original (x = 440, o rio fica fora da tela), a mesma oscilação foi medida em x = 920, com o rio e a ponte visíveis. Três execuções em cada caso; a tabela mostra a faixa das médias e dos percentis 95.

| Cena | Antes (`d4faa42`, rio estático) | Depois (água animada) |
| --- | ---: | ---: |
| Vila, x = 440 — média | 0,70–0,80 ms | 0,78–0,92 ms |
| Vila, x = 440 — p95 | 0,94–2,24 ms | 2,28–2,85 ms |
| Vila, x = 920 (rio na tela) — média | 0,72–0,85 ms | 0,91–1,00 ms |
| Vila, x = 920 (rio na tela) — p95 | 1,12–2,80 ms | 2,74–4,39 ms |

A água acrescenta cerca de 0,1–0,15 ms por quadro em média nesta máquina, sobretudo pelo preenchimento do shader na área visível. O quadro continua bem abaixo de 1,1 ms. O p95 varia bastante entre execuções nesta máquina; a coluna "baseline" do script (`d52833f`) não serve de comparação aqui, porque ela também usa as classes de mundo atuais.

## Água com contorno orgânico (19/11/2026)

Rio, córrego, brejo e lago passaram a ter margens irregulares em degraus de 8–16 px, com areia, barranco e profundidade. Cada corpo d'água é descrito por um `WaterShape` (`scripts/exploration/water_shape.gd`): uma faixa por linha de 8 px. A mesma forma define a colisão, as margens desenhadas no cenário estático e uma máscara RGBA8 (água, distância à margem e correnteza, 1 texel a cada 2 px) que recorta o shader `assets/shaders/water_body.gdshader`. A máscara é calculada uma vez por forma e guardada em cache estático: 32 ms para o rio da vila, 30 ms para córrego e brejo e 8 ms para o lago, na carga da cena; as chamadas seguintes levam menos de 0,01 ms. Vegetação, deques, pedras, tronco submerso e lixo flutuante ficam em `WaterOverlay`, redesenhado só quando a missão muda. O teste `tests/test_water.gd` confirma que nem o cenário nem o overlay redesenham por quadro, na vila (120 quadros) e na clareira (60 quadros).

Medição local: Windows 11, AMD Radeon RX 6600, Godot 4.7.2, OpenGL Compatibility, 1280×720, VSync desligado, 209 quadros medidos após aquecimento. A oscilação é a de `tests/benchmark_rendering.gd`, feita junto à água: na vila em x = 920 (rio e ponte na tela) e na clareira em x = 2140, y = 900 (brejo e córrego poluídos na tela). Três execuções em cada caso.

| Cena | Antes (`a829617`, água retangular) | Depois (contorno orgânico) |
| --- | ---: | ---: |
| Vila — média | 0,55–0,62 ms | 0,79–0,98 ms |
| Vila — p95 | 0,76–0,81 ms | 1,04–1,34 ms |
| Clareira poluída — média | 0,71–0,92 ms | 1,19–1,38 ms |
| Clareira poluída — p95 | 1,05–1,19 ms | 1,61–1,90 ms |

O custo extra é de cerca de 0,25 ms na vila e 0,5 ms na clareira poluída, por causa das leituras da máscara (sombra do barranco e profundidade) e dos efeitos de óleo, escuma e bolhas no trecho contaminado. Todo esse custo está no shader da área visível; não há redesenho do cenário. O quadro continua abaixo de 1,4 ms em média nesta máquina.

## O que mudou

- Antes, o movimento redesenhava árvores, placas, bancos e personagens em um único `Node2D`, reordenando toda a lista a cada quadro.
- Agora, cada objeto estático mantém seus comandos de desenho no Godot; a profundidade usa a posição dos pés em `z_index`.
- O jogador altera a transformação ao andar e redesenha apenas ao trocar quadro, direção ou equipamento.
- As opções de interação são reconstruídas somente quando a missão muda.
- Marcadores são atualizados por mudanças de estado. O teste automático verifica que 600 quadros parado não provocam novos redesenhos do personagem.
- Os efeitos de coleta, a entrega e a simulação da água têm duração limitada. Não há redraw contínuo do cenário para animá-los.
- A água animada roda no shader de nós próprios (`WaterSurface`); só o relógio do material muda por quadro.

## Repetir

Requer uma sessão gráfica e o histórico Git com o commit anterior:

```sh
GODOT=/caminho/do/Godot tools/benchmark_rendering.sh
```

O comando cria um script temporário com a versão anterior, executa a comparação e remove esse script. O resultado em JSON fica em `/tmp/ecocity-render-benchmark.json`. As duas cenas da comparação usam `persist_progress = false`.

Os testes de lógica e de acesso aos objetivos rodam com:

```sh
GODOT=/caminho/do/Godot tools/run_tests.sh
```
