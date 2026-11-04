# EcoCity — Fase 1: Coleta de Lixo

Jogo educacional de estratégia em **Godot 4**, baseado nos documentos de narrativa e GDD de `docs/`. O jogador recupera VerdeVale planejando rotas de coleta entre quatro bairros e o centro de reciclagem. Esta entrega implementa **somente a Fase 1, que é o tutorial**.

Equipe: Igor Romero Guerra, João Gabriel Leite Borges, Pedro Maia Araujo Costa e Vinni Lorenzo Gomes.

## Jogar

1. Abra o Godot **4.5 ou superior**, edição padrão.
2. Importe `project.godot` e pressione **F5**.
3. Escolha **Jogar o tutorial** e siga a Lia.

Clique no Bairro A, depois no C. O painel mostra o custo **antes** de gastar recursos; confirme a ligação. Depois, conecte os quatro bairros ao centro **R**, respeitando o orçamento de 14, e use **Verificar solução**.

- **Mouse esquerdo:** selecionar bairros e planejar ligações.
- **Enter:** confirmar uma ligação pendente ou verificar a solução.
- **Ctrl+Z / Cmd+Z:** desfazer e recuperar os recursos.
- **Mouse direito em uma rua construída:** remover e recuperar o custo.
- **Esc:** abrir a pausa.
- **Dica da Lia:** ajuda contextual; sem limite de tempo.

Após duas ligações, um evento aumenta a produção de lixo no Bairro C, dobrando o peso da rota desse bairro na avaliação. O evento só acontece uma vez por partida. A conclusão limpa os bairros, mostra de uma a três estrelas e salva o melhor resultado localmente. É possível repetir o tutorial. Nenhuma outra fase é aberta nesta versão.

## Pontuação

Dijkstra calcula os menores caminhos de todos os bairros até R. As estrelas consideram tanto o custo das ruas construídas quanto a soma ponderada dos trajetos até a reciclagem. Apenas conectar os bairros não garante três estrelas.

Uma solução de três estrelas: **A–C (2), C–D (3), D–R (2), B–R (3)**. Construção total: **10**. Soma dos trajetos: **17**, ou **22** após o evento de C.

## Arte

O cenário gerado está em `assets/praca-tutorial.png` e é usado no menu e na fase. `assets/jardineiro.png` é um personagem adicional gerado, reservado como arte de apoio. Os prompts completos e a ferramenta estão registrados em `assets/GENERATION.md`. O retrato da Lia preexistente em `assets/art/raw/lia_feliz.png` foi integrado à interface; os bairros e as ruas são desenhados pelo Godot.

## Testes

```sh
GODOT=/caminho/do/Godot tools/run_tests.sh
```

Os testes cobrem grafos, menores caminhos, pontuação e o fluxo da fase: tutorial, confirmação de preço, orçamento, evento, remoção, desfazer e conclusão. O projeto não exige dependências ou plugins.

## Estrutura

- `scenes/`, `scripts/`: jogo Godot, interface e lógica.
- `data/levels/fase1.json`: mapa do tutorial.
- `assets/`: arte gerada e assets originais preservados.
- `docs/`: GDD, narrativa e storyboard originais.
- `tests/`: verificações headless.

## Exportar

Crie um preset Windows no Godot e inclua `data/levels/*.json` no filtro de arquivos não-recursos. O executável não está incluído; é necessário instalar os templates de exportação correspondentes à sua versão do Godot.
