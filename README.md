# EcoCity — Vila do Ipê e Clareira das Águas

RPG ambiental em Godot 4.5+, com duas missões, exploração, ferramentas e desafios de planejamento. A segunda região mede **2400 × 1600**, tem seis áreas de coleta e quatro canteiros com características diferentes.

## Jogar

Importe `project.godot` e pressione F5. **Jogar** retoma o progresso; depois da primeira missão, continua na clareira. **Rejogar tutorial** começa a primeira missão novamente.

| Tecla | Ação |
| --- | --- |
| WASD / setas | Caminhar |
| Shift | Correr |
| E | Conversar, examinar e usar ferramentas |
| I | Mochila |
| M | Mapa da região |
| J | Diário de campo |
| Esc | Cancelar uma ação, fechar uma tela ou pausar |
| F11 / Alt+Enter | Tela cheia / janela |

Coletar, cavar, plantar, regar e reparar têm animações com ferramentas. O resultado é aplicado no final do gesto. Cancelar antes do fim mantém os objetos e materiais. Movimento e interações repetidas ficam bloqueados durante a ação.

## Missão 1: Um caminho sem cortes

1. Converse com Lia. A entrega da mochila é animada; o equipamento só fica disponível depois do gesto de vestir.
2. Explore a praça, a oficina, a trilha, a associação, o pomar e a margem para recolher **seis conjuntos de madeira**. Cada um fornece duas tábuas.
3. Examine a cabeceira da passagem e o apoio antigo. O diário registra a resistência necessária para o carrinho carregado: **3**.
4. Vá à oficina e recupere as ferramentas, consumindo duas tábuas.
5. No painel junto ao rio, compare custo, resistência e impacto nas árvores. Teste o carrinho antes de construir. Os trechos inferiores têm resistência insuficiente; o atalho pela mata corta árvores.
6. O projeto seguro usa S–N e N–V, por nove tábuas. A construção só gasta materiais depois do teste aprovado.
7. Atravesse a ponte e pegue o kit de mudas no viveiro.
8. No canteiro, use E para **preparar a terra**, novamente para **plantar** e mais uma vez para **regar**.
9. Siga com Lia para a clareira ou continue explorando a vila.

A primeira fase salva mochila, materiais, inspeções, reparo, passagem e etapa do plantio. A pausa permite reiniciar a missão atual.

## Missão 2: Água para a clareira

1. Converse com Lia na entrada e explore a região ampliada. M mostra os locais disponíveis e sua posição; J registra o andamento.
2. Separe os **seis depósitos de resíduos** para recuperar dezenove trechos de mangueira.
3. Repare o filtro da cisterna com duas peças. O tanque, a torneira e a colisão correspondem ao mesmo objeto; a válvula muda de estado após o reparo.
4. Monte uma rede de **7 × 5**, ligando a cisterna a **quatro destinos**. Terreno comum custa uma peça, terreno pedregoso custa duas e raízes não podem ser atravessadas.
5. A pressão atende destinos a até **12 passos** da cisterna. Peças soltas, custo acima de dezessete peças ou ramais longos demais impedem a instalação.
6. Teste o avanço da água antes de instalar. A simulação não consome peças.
7. Prepare cada canteiro, escolha uma muda compatível com seu solo e plante. Depois regue para concluir sua recuperação.
8. O regador comporta **duas regas**. Reabasteça na cisterna ou na margem de água indicada no mapa.
9. Volte à Lia depois dos quatro canteiros para concluir a missão.

| Espécie | Característica do canteiro no jogo |
| --- | --- |
| Ipê-amarelo | Sol e solo seco |
| Ingá | Umidade |
| Embaúba | Área aberta e degradada |
| Aroeira | Terreno pedregoso |

As espécies são uma regra simplificada deste desafio. A escolha incorreta mantém a tela aberta e explica a incompatibilidade, sem gastar a muda. O estado de preparo, plantio, rega, filtro e rede é salvo a cada etapa. Saves da versão anterior preservam os resíduos já recolhidos; a rede ampliada precisa de um novo projeto.

Uma solução de referência para os testes está em `tests/campaign_solution.gd`. Ela compartilha o tronco central e usa dezessete peças, incluindo um quadrado pedregoso.

![Rede de irrigação ampliada](docs/previews/irrigacao.png)

## Arte e animação

As quatro casas ativas estão em `assets/world/house_*.svg`, com fundo transparente e detalhes de telhado, janelas, portas e jardineiras. O retângulo escuro que cobria o terreno atrás das construções foi removido. Os arquivos anteriores continuam preservados em `assets/art/raw/`.

Jogador e Lia usam as spritesheets 96 × 192, com células de 32 × 48 e quatro direções. Os retratos de Lia e Carlos participam das conversas. `field_action.gd` anima tronco e braços separadamente e desenha pá, muda, regador, madeira e ferramenta de reparo, sem comprimir o personagem inteiro.

O catálogo [EcoCity-Sprites.pdf](docs/EcoCity-Sprites.pdf) reúne os personagens, as construções antigas e as quatro casas novas; `docs/sprites-manifest.json` registra dimensões e hashes. A geração fica em `tools/build_sprite_catalog.mjs`.

## Desempenho e testes

Cenário estático e personagens são desenhados separadamente. Árvores e placas mantêm seus comandos no Godot; os personagens só são redesenhados quando mudam pose ou equipamento. O cenário é atualizado por mudanças da missão. A comparação anterior está em [docs/desempenho.md](docs/desempenho.md); os números documentados se referem à versão e à cena indicadas naquele teste.

```sh
GODOT=/caminho/do/Godot tools/run_tests.sh
```

A suíte verifica grafos, colisões, acesso aos objetivos, conservação de recursos, conectividade e pressão da irrigação, espécies, regador, checkpoints, cancelamento de ações e transparência das casas.

Testes em sessão gráfica:

```sh
/caminho/do/Godot --path . -s res://tests/test_display.gd
/caminho/do/Godot --windowed --resolution 1280x720 --path . -s res://tests/test_restoration_display.gd
/caminho/do/Godot --windowed --resolution 1280x720 --path . -s res://tests/test_menu_display.gd
```

`tests/capture_field_actions.gd` captura as poses de trabalho e a seleção de mudas. `tests/capture_exploration.gd`, `tests/capture_restoration.gd` e `tests/capture_handoff.gd` registram as demais cenas sem gravar progresso. A cena anterior de grafos permanece em `scenes/level.tscn`.

Fonte Outfit: licença SIL OFL em `assets/fonts/OFL.txt`.

Equipe: Igor Romero Guerra, João Gabriel Leite Borges, Pedro Maia Araujo Costa e Vinni Lorenzo Gomes.
