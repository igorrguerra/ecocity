# EcoCity — Vila do Ipê

Começo jogável de uma aventura ambiental em **Godot 4.5+**: explorar uma vila em pixel art, conversar com a Lia, ganhar equipamentos e construir/testar um caminho que preserve a mata. Esta entrega contém somente a introdução e a primeira tarefa.

## Jogar

Importe `project.godot` no Godot e pressione **F5**. No menu, escolha **Começar aventura**. O projeto inicia em **tela cheia**; **F11** alterna entre tela cheia e janela. **Alt+Enter** também está disponível.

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

A conclusão é salva; a vila continua disponível para explorar. A mochila e o estado intermediário da tarefa pertencem à sessão: começar outra exploração reinicia esse trecho.

A solução econômica do tutorial usa os dois trechos do desvio superior: **S–N (2) e N–V (3)**. O custo total é cinco tábuas, com nenhuma árvore cortada. O desafio usa grafos e Dijkstra para testar o trajeto do carrinho; esta fatia não simula física estrutural.

## Personagens e assets integrados

Os retratos fornecidos de **Lia e Carlos**, com expressões feliz, preocupada e pensativa, estão integrados aos diálogos e ao planejador. A abertura apresenta Carlos preocupado, a Lia explica o problema e entrega o equipamento. No teste da passagem, Carlos fica pensativo durante o planejamento, preocupado quando o projeto é reprovado e feliz quando funciona.

A Lia do mapa usa `assets/art/raw/lia_spritesheet_96x192.png`, com células de **32×48**, três quadros por direção e quatro direções (baixo, esquerda, direita, cima). Ela se vira para o jogador quando ele se aproxima. A spritesheet original maior está preservada em `lia_spritesheet_raw.png`. O jogador usa `assets/art/raw/jogador_spritesheet_96x192.png`, gerada e validada com o Claude no mesmo estilo da Lia. Ambos têm os pés alinhados em y=46; o jogo ancora os quadros em (16,47). A caminhada do jogador alterna os quadros da folha, com filtro nearest. A seleção dos retratos e o recorte da folha ficam em `scripts/exploration/character_art.gd`.

As placas, bancos, lixeiras, painel, armário, canteiros e cerca possuem colisão. Objetos e personagens são desenhados pela posição dos pés: o personagem passa atrás da copa de uma árvore quando está atrás dela. A placa do viveiro foi afastada do armário para evitar sobreposição. Pressione E perto de uma placa para ler.

O menu usa os mesmos sprites da exploração, ações em um painel com layout automático e foco de teclado visível. Os testes gráficos conferem os cliques em ajuda, história e início da aventura.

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
