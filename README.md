# EcoCity — Vila do Ipê

Começo jogável de uma aventura ambiental em **Godot 4.5+**: explorar uma vila em pixel art, conversar com a Lia, ganhar equipamentos e construir/testar um caminho que preserve a mata. Esta entrega contém somente a introdução e a primeira tarefa.

## Jogar

Importe `project.godot` no Godot e pressione **F5**. No menu, escolha **Explorar a vila**. O projeto inicia em **tela cheia**; **F11** alterna entre tela cheia e janela. **Alt+Enter** também está disponível.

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

## Personagens e Higgsfield

A Lia usa o retrato original em `assets/art/raw/lia_feliz.png`. Os personagens do mapa são desenhos originais em pixels feitos pelo Godot. **A nova geração da Lia no Higgsfield está pendente da conexão da conta**; nenhuma arte foi gerada no serviço nesta entrega. A referência e os prompts estão em `assets/characters/lia-higgsfield-prompt.md`.

## Testes

```sh
GODOT=/caminho/do/Godot tools/run_tests.sh
```

A suíte cobre grafos, a fase anterior de coleta, leitura de saves, interface, itens, progressão da exploração, caminhos alcançáveis, colisões, conservação de materiais, construção e plantio. O teste de acessibilidade percorre o mapa para verificar que os objetivos podem ser alcançados.

Para validar em uma sessão gráfica, incluindo tela cheia, F11, movimentação, cliques e animação do carrinho:

```sh
/caminho/do/Godot --path . -s res://tests/test_display.gd
```

`tests/capture_exploration.gd` gera prévias da exploração sem alterar o save. A cena anterior de grafos foi preservada em `scenes/level.tscn` e pode ser executada separadamente no editor.

## Assets e documentação

- [Catálogo de assets em PDF](docs/EcoCity-Catalogo-de-Assets.pdf): acervo anterior, com 10 imagens e a fonte Outfit. Os novos mapas e sprites são desenhados em código e não substituem os originais.
- `docs/assets-manifest.json`: inventário dos arquivos do catálogo.
- `docs/previews/`: prévias do jogo.
- `docs/GDD.pdf`, `docs/Narrativa.pdf`, `docs/Storyboard.pdf`: documentos originais.
- `scripts/exploration/`: mundo, personagens, missões e planejador.
- `assets/fonts/OFL.txt`: licença da fonte local Outfit.

Equipe: Igor Romero Guerra, João Gabriel Leite Borges, Pedro Maia Araujo Costa e Vinni Lorenzo Gomes.
