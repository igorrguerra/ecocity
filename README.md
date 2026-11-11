# EcoCity — Vila do Ipê

Começo jogável de uma aventura ambiental em **Godot 4.5+**: explorar uma vila em pixel art, conversar com a Lia, ganhar equipamentos e construir/testar um caminho que preserve a mata. Esta versão contém duas missões ligadas por progressão: a passagem do viveiro e a recuperação da Clareira das Águas.

## Jogar

Importe `project.godot` no Godot e pressione **F5**. No menu, escolha **Jogar**. O projeto inicia em **tela cheia**; **F11** alterna entre tela cheia e janela. **Alt+Enter** também está disponível.

- **WASD / setas:** andar.
- **Shift:** correr.
- **E:** conversar e interagir perto de pessoas, materiais, placas e canteiros.
- **E / Enter / espaço:** avançar os diálogos.
- **I:** abrir e fechar a mochila.
- **Esc:** pausa; fecha mochila ou planejador sem gastar materiais.

## Primeira tarefa: Um caminho sem cortes

O viveiro ficou isolado depois que a passagem sobre o rio caiu. Uma rota direta cortaria a mata. Lia propõe reaproveitar materiais da vila e encontrar outro caminho.

1. Encontre a Lia na praça. Ela entrega a **Mochila de coleta** e explica os controles.
2. Recolha os três montinhos de tábuas: praça, sul da oficina e trilha ao sul.
3. Interaja com o painel perto do rio. Clique nos trechos do projeto para colocar ou retirar tábuas.
4. **Teste o carrinho**. Um caminho desconectado, caro demais ou que corte árvores é reprovado. Testar não consome materiais.
5. Após um teste aprovado, construa a passagem e atravesse até o viveiro.
6. Pegue o **Kit de mudas** no armário e plante um ipê no canteiro ao sul.

Ao concluir a primeira missão, escolha **Seguir para a clareira**. O botão Jogar retoma a segunda fase depois que ela é liberada. **Rejogar tutorial** permite rever a introdução e a entrega animada da mochila. Na primeira fase, o estado intermediário pertence à sessão; na segunda, coleta, rede instalada e plantios são salvos a cada etapa.

A solução econômica do tutorial usa os dois trechos do desvio superior: **S–N (2) e N–V (3)**. O custo total é cinco tábuas, com nenhuma árvore cortada. O desafio usa grafos e Dijkstra para testar o trajeto do carrinho; esta fatia não simula física estrutural.

## Segunda missão: Água para a clareira

A clareira ficou degradada após ser usada como depósito. Lia ajuda o protagonista a separar resíduos, reaproveitar mangueiras e recuperar três canteiros sem cortar as raízes existentes.

1. Converse com Lia na entrada da clareira.
2. Separe os três montes de resíduos para obter dez trechos de mangueira.
3. Interaja com a cisterna, ao norte. Monte uma rede entre a cisterna azul e os três canteiros numerados.
4. Clique para colocar ou remover peças; também é possível usar setas e espaço. Cada quadrado, inclusive um destino, custa uma peça. As conexões acontecem pelos lados.
5. Teste a água. A simulação mostra o avanço pela rede; raízes, peças soltas, falta de material ou destinos desconectados impedem a instalação.
6. Instale a rede e use E perto dos três canteiros. O plantio tem uma animação curta e o terreno muda com a recuperação.
7. Volte à Lia para concluir a missão e receber o kit de irrigação.

Uma solução de nove peças contorna a área protegida por baixo, a partir da cisterna em (0,1): **(0,2), (0,3), (1,3), (2,3), (3,3), (4,3), (4,2), (4,1), (4,0)**. A avaliação usa busca em largura para verificar todos os destinos e rejeitar componentes desconectados.

O progresso da fase 2 pode ser retomado pelo menu. A placa na entrada permite voltar à vila com a ponte e o ipê preservados. Recomeçar a exploração na pausa reinicia apenas a missão atual.

![Planejamento de irrigação](docs/previews/irrigacao.png)

## Entrega da mochila e acabamento

A mochila só é liberada depois da conversa inicial: o protagonista se aproxima, Lia estende a bolsa, ele a recebe, vira de costas e a veste. A câmera acompanha a entrega por cerca de três segundos; movimento e inventário ficam bloqueados até a conclusão. A sequência usa os sprites existentes e desenho vetorial em tempo de execução, sem vídeo ou novos assets raster.

Coletas mostram o material recebido sobre o personagem. O plantio da segunda fase tem gesto, feedback e canteiros que ficam verdes. O HUD fica oculto durante a entrega.

![Entrega da mochila](docs/previews/entrega-mochila.png)

## Personagens e assets integrados

Os retratos fornecidos de **Lia e Carlos**, com expressões feliz, preocupada e pensativa, estão integrados aos diálogos e ao planejador. A abertura apresenta Carlos preocupado, a Lia explica o problema e entrega o equipamento. No teste da passagem, Carlos fica pensativo durante o planejamento, preocupado quando o projeto é reprovado e feliz quando funciona.

A Lia do mapa usa `assets/art/raw/lia_spritesheet_96x192.png`, com células de **32×48**, três quadros por direção e quatro direções (baixo, esquerda, direita, cima). Ela se vira para o jogador quando ele se aproxima. A spritesheet original maior está preservada em `lia_spritesheet_raw.png`. O jogador usa `assets/art/raw/jogador_spritesheet_96x192.png`, gerada e validada com o Claude no mesmo estilo da Lia. Ambos têm os pés alinhados em y=46; o jogo ancora os quadros em (16,47). A caminhada do jogador alterna os quadros da folha, com filtro nearest. A seleção dos retratos e o recorte da folha ficam em `scripts/exploration/character_art.gd`.

As placas, bancos, lixeiras, painel, armário, canteiros e cerca possuem colisão. Objetos e personagens são desenhados pela posição dos pés: o personagem passa atrás da copa de uma árvore quando está atrás dela. A placa do viveiro foi afastada do armário para evitar sobreposição. Pressione E perto de uma placa para ler.

O menu usa os mesmos sprites da exploração, ações em um painel com layout automático e foco de teclado visível. Os testes gráficos conferem os cliques em ajuda, história e início da aventura.

## Desempenho

Árvores, placas e objetos estáticos mantêm os comandos de desenho em nós separados, ordenados por profundidade. O jogador só é redesenhado ao trocar pose, direção ou equipamento; a posição atualiza apenas sua transformação. A busca de interações reutiliza os candidatos até uma mudança da missão.

A comparação local e o comando para repetir a medição estão em [docs/desempenho.md](docs/desempenho.md). O jogo continua usando o renderizador Compatibility.

## Testes

```sh
GODOT=/caminho/do/Godot tools/run_tests.sh
```

A suíte cobre grafos, a fase anterior de coleta, leitura de saves, interface, itens, progressão da exploração, caminhos alcançáveis, colisões, conservação de materiais, construção e plantio. Também validam as expressões nos diálogos e a grade da spritesheet. O teste de acessibilidade percorre o mapa para verificar que os objetivos podem ser alcançados.

Para validar em uma sessão gráfica, incluindo tela cheia, F11, movimentação, cliques e animação do carrinho:

```sh
/caminho/do/Godot --path . -s res://tests/test_display.gd
```

`tests/test_menu_display.gd` testa os cliques do menu em uma sessão gráfica. `tests/test_world_collision.gd` reproduz a caminhada contra a placa e verifica obstáculos e profundidade.

`tests/test_campaign.gd` confere a transição da primeira para a segunda fase e o retorno com a ponte e o ipê preservados. `tests/test_restoration.gd` cobre a segunda missão, orçamento, conectividade, saves adulterados, retomada e acesso aos objetivos. `tests/test_restoration_display.gd` valida os cliques reais da irrigação. `tests/capture_handoff.gd` e `tests/capture_restoration.gd` registram as novas cenas.

`tests/capture_exploration.gd` gera prévias da exploração sem alterar o save. A cena anterior de grafos foi preservada em `scenes/level.tscn` e pode ser executada separadamente no editor.

## Assets e documentação

- [Sprites corretas e personagens em PDF](docs/EcoCity-Sprites.pdf): 20 páginas reunindo sprites, retratos, casas, prédios, reciclagem, usina, parque, cenário, ícone e fonte. As construções aparecem no guia da página 8 e em páginas próprias de 9 a 14. Reproduzível por `tools/build_sprite_catalog.mjs`; hashes em `docs/sprites-manifest.json`.
- [Catálogo de assets em PDF](docs/EcoCity-Catalogo-de-Assets.pdf): acervo anterior, com 10 imagens e a fonte Outfit. O catálogo anterior fica como registro do acervo; os personagens em uso estão no PDF de sprites.
- `docs/assets-manifest.json`: inventário dos arquivos do catálogo.
- `docs/previews/`: prévias do jogo.
- `docs/GDD.pdf`, `docs/Narrativa.pdf`, `docs/Storyboard.pdf`: documentos originais.
- `scripts/exploration/`: mundo, personagens, missões e planejador.
- `assets/fonts/OFL.txt`: licença da fonte local Outfit.

Equipe: Igor Romero Guerra, João Gabriel Leite Borges, Pedro Maia Araujo Costa e Vinni Lorenzo Gomes.
