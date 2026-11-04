# EcoCity — fase 1

Tutorial 2D de educação ambiental, em português, jogável no navegador. Esta entrega contém apenas a primeira fase.

## Jogar localmente

Requer Python 3 para servir os arquivos:

```sh
npm start
```

Abra http://localhost:8080. Também é possível executar `python3 -m http.server 8080` sem Node. Abrir o HTML diretamente por `file://` não carrega os módulos JavaScript.

## Tutorial

1. Converse com a Lia.
2. Recolha os três resíduos pela praça.
3. Separe papel na lixeira azul, plástico na vermelha e metal na amarela.
4. Plante o ipê no canteiro e conclua a fase.

Use **WASD ou setas** para andar e **E** para interagir. No celular, toque no chão para caminhar e use **Interagir** quando estiver perto de um objeto. O som é opcional. Recomeçar limpa a partida; o progresso não é persistido.

## Verificação

Com Node 18 ou superior:

```sh
npm test
```

Os testes verificam a ordem das missões, inventário, ações repetidas, separação e reinício. O jogo não possui dependências de execução nem etapa de build. As fontes do Google são opcionais e possuem fontes locais de reserva.

## Organização

- `index.html` e `style.css`: interface e controles.
- `game.js`: renderização Canvas, movimentação, toque, interação e som sintetizado.
- `model.js`: regras e progressão do tutorial.
- `assets/`: imagens utilizadas e registro dos prompts de geração.
- `tests/`: testes das regras.

O cenário e o personagem são assets gerados com a ferramenta integrada de geração de imagens. Objetos interativos, Lia, resíduos, lixeiras e árvore são desenhados pelo Canvas. Consulte `assets/GENERATION.md` para os prompts.

O repositório inicial estava vazio. A temática e a sequência do tutorial foram definidas a partir do nome EcoCity; não havia GDD ou roteiro prévio disponível.
