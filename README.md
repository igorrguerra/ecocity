# EcoCity — Vila do Ipê

RPG ambiental em Godot 4.5+ com três capítulos, exploração, ferramentas, cutscenes animadas e desafios de planejamento. O Capítulo 3, *A Grande Chuva*, encerra a campanha. No Capítulo 2, *Águas Turvas*, o jogador investiga a poluição de um córrego em uma região de **2400 × 1600**.

## Jogar

Importe `project.godot` e pressione F5. O jogo abre na **tela de título**: o logo "EcoCity" grande no centro, com uma flor de ipê no "i", e a placa de madeira "Vila do Ipê" logo abaixo. Ao fundo, a própria vila (rio, ponte, casas, Lia e o jogador, sem placas) com pan lento da câmera, luz dourada de manhã e flores de ipê caindo. Pressione Enter ou clique para abrir o menu de madeira centralizado sob o logo:

- **Continuar** aparece quando há progresso salvo e retoma o capítulo atual.
- **Novo jogo** começa do Capítulo 1 e pede confirmação antes de apagar o progresso.
- **Capítulos** é uma tela informativa que exibe o progresso da campanha. A progressão é linear, sendo iniciada ou continuada pelo menu principal através de "Novo jogo" ou "Continuar".
- **Opções** (música, volume, efeitos sonoros e tela cheia), **Como jogar**, **Créditos** e **Sair**.

O menu funciona por teclado (setas, Enter, Esc) e mouse.

O menu funciona por teclado (setas e Tab circulam pelos itens, Enter confirma, Esc leva o foco a "Sair") e mouse. Com save, o capítulo atual aparece numa linha pequena logo abaixo de Continuar. As capturas da tela de título estão em `docs/previews/menu-principal/titulo-*.png` e saem de `tests/capture_title.gd`.
| --- | --- |
| WASD / setas | Caminhar |
| Shift | Correr |
| E | Conversar, examinar e usar ferramentas |
| I | Mochila |
| M | Mapa da região |
| J | Diário de campo |
| Esc | Cancelar uma ação, fechar uma tela, pausar ou pular uma cutscene |
| F11 / Alt+Enter | Tela cheia / janela |

Cada interação tem animação própria, coerente com o gesto: pegar tábuas, separar resíduos e enrolar a mangueira, estender a barreira na água, anotar na prancheta, martelar e serrar na bancada, girar o volante do registro, trocar o filtro da cisterna, encher o regador na torneira e mergulhar o frasco de amostra (detalhes em [docs/animacao-personagens.md](docs/animacao-personagens.md)). O resultado é aplicado no final do gesto. Cancelar antes do fim mantém os objetos e materiais. Movimento e interações repetidas ficam bloqueados durante a ação.

## Missão 1: Um caminho sem cortes

1. Converse com Lia. A entrega da mochila é animada; o equipamento só fica disponível depois do gesto de vestir.
2. Explore a praça, a oficina, a trilha, a associação, o pomar e a margem para recolher **seis conjuntos de madeira**. Cada um fornece duas tábuas.
3. Examine as ruínas da ponte caída: a **cabeceira quebrada** (pilar rachado na margem oeste, ao lado da passagem) e o **apoio antigo** de pedra no rio, logo ao sul dela, olhando da areia da margem. O diário registra a resistência necessária para o carrinho carregado: **3**.
4. Entre na Oficina comunitária pelo portão (E) e, na bancada, recupere as ferramentas, consumindo duas tábuas. Saia pelo capacho da porta.
5. No painel junto ao rio, compare custo, resistência e impacto nas árvores. Teste o carrinho antes de construir. Os trechos inferiores têm resistência insuficiente; o atalho pela mata corta árvores.
6. O projeto seguro usa S–N e N–V, por nove tábuas. A construção só gasta materiais depois do teste aprovado.
7. Atravesse a ponte e pegue o kit de mudas no viveiro.
8. No canteiro, um E abre o **minijogo de plantio**: cavar a cova, plantar a muda e regar, tudo de uma vez (veja "Minijogo de plantio" abaixo).
9. Siga com Lia para a clareira ou continue explorando a vila.

A primeira fase salva mochila, materiais, inspeções, reparo, passagem e etapa do plantio. A pausa permite reiniciar a missão atual.

### Minijogo de plantio

Um E no canteiro abre uma janela de madeira (`scripts/ui/planting_minigame.gd`) com a terra vista de perto em pixel-art. Os passos aparecem numa fileira no topo (✓ quando prontos) e cada um leva poucos segundos (~10–15 s ao todo). Ninguém perde por errar:

1. **Cavar:** a pá aparece. Aperte E ou clique várias vezes (ou segure) e a cova vai afundando, com terra voando para o monte ao lado, até a marca dourada "fundura certa". Cavar além da marca só faz a terra voltar um pouco para o lugar.
2. **Plantar:** a muda (com torrão e raízes) balança devagar sobre a terra. Aperte E ou clique quando ela estiver em cima da cova (a guia e a moldura da cova ficam douradas), ou arraste com o mouse e solte sobre a cova. Fora do lugar, o jogo só pede para esperar. Depois, dois apertos cobrem e apertam a terra em volta.
3. **Aguar:** segure E ou o clique. O regador inclina, a terra escurece e a barra **umidade** sobe. Soltar na faixa verde conclui. Se passar da faixa, a água escorre e a umidade baixa sozinha até a faixa.

- **Missão 1:** o ipê do tutorial, com regador ilimitado. Ao concluir, acontece o mesmo de antes: `FirstTask.plant()`, a árvore no canteiro, "Primeiro ipê plantado" na Saúde de VerdeVale, as falas de Carlos e Lia e o save.
- **Missão 2:** o passo 0 é a **escolha da muda**, na própria janela (botões com a arte da espécie). Escolha errada pinta o botão de vermelho, faz a janela tremer e mostra a explicação em vermelho, sem gastar muda. A muda desenhada é a da espécie escolhida (`WorldProps.seedling_texture`). Os passos usam as regras de antes: `recovery.prepare` ao cavar, `sow` ao plantar e `plant` ao regar (gasta 1 rega; estrelas e Saúde inalteradas). Com o **regador vazio**, o passo de aguar avisa e a janela fecha, deixando a muda plantada e não regada. A seta aponta a cisterna e, ao voltar com água, o minijogo abre direto no passo de aguar.
- **Esc** fecha sem desfazer nada: o passo atingido fica salvo (Missão 1: `tutorial_plot` cavado/plantado; Missão 2: canteiro preparado/semeado) e o minijogo recomeça dali. Teclado (E/Espaço seguram, Enter aciona o botão em foco, Tab circula, Esc sai) e mouse funcionam, com foco preso na janela, em 1280×720 e 960×540.
- **No mundo:** com a janela aberta, o personagem chega à beira do canteiro e fica ajoelhado, parado, virado para ele (`field_action.hold("plant")`, sem barra de progresso). A animação antiga em três gestos saiu. O canteiro do tutorial ganhou um desenho próprio (camada `TutorialPlot` em `exploration.gd`): terra fofa com um anel de pedrinhas onde cavar, depois a cova aberta, a muda plantada e, ao regar, terra escura com o ipê. A cruz marrom e bege que ficava no meio da terra sumiu.

Testes: `tests/test_exploration.gd` (`planting_minigame_checks`) e `tests/test_restoration.gd` (escolha com erro, Esc depois de cavar, regador vazio e retomada). `tests/campaign_solution.gd` tem `solve_planting`, que resolve o minijogo pela API. As capturas antes/depois ficam em `docs/previews/plantio/` e saem de `tests/capture_plantio.gd` (rodar com `--position -10000,-10000 --audio-driver Dummy`, em 1280×720 e 960×540).

### Ruínas da ponte antiga

A ponte caída deixou ruínas no mesmo trecho onde a nova é construída (`VillageWorld`, desenhadas por `WorldProps` na camada sobre a água):

- **Cabeceira oeste:** pilar de pedra rachado com musgo, poste lascado e corda partida (`HEAD_PILLAR_FOOT`, com colisão); a mureta onde o tabuleiro se apoiava (`HEAD_LEDGE`), com tocos de tábuas e tábuas soltas penduradas na correnteza; e o toco do pé sul, entre pedras caídas. Na margem leste sobra um toco de poste.
- **Apoio antigo:** pilar de pedra no rio (`OLD_SUPPORT`), logo ao sul da linha da ponte, com faixa de lodo, enrocamento, vigas de tronco quebradas e espuma da correnteza (a água animada também forma esteira abaixo dele).
- **Inspeção:** "Inspecionar cabeceira da ponte" fica no pilar rachado (`HEAD_INSPECT_POINT`, 970×512) e "Inspecionar apoio antigo" sobre o pilar no rio (`SUPPORT_INSPECT_POINT`, 1020×594), examinado da areia da margem oeste a cerca de 45 px, com o jogador virado para a água. Os dois ficam a mais de 75 px do painel da passagem e a mais de 90 px um do outro, então a interação mais próxima é sempre a certa. Mapa (M), marcadores e seta de objetivo usam as mesmas posições.
- **Ponte construída:** o tabuleiro novo cobre a mureta e o topo do apoio antigo, que vira a pilastra oeste (com um calço novo); o pilar da cabeceira ganha corda nova. A mureta só bloqueia a beira do rio enquanto não há ponte.

Capturas em `docs/previews/apoios/`, geradas por `tests/capture_apoios.gd` (sufixo `-antes` = pontos e postes antigos).

### Painel do rio: a maquete da passagem

O desafio do painel (`scripts/exploration/route_planner.gd`) é uma maquete em pixel art sobre uma base de madeira: grama com textura, clareiras de terra batida nos apoios, rio com margem orgânica, areia, seixos, juncos e vitórias-régias, e árvores no mesmo desenho das árvores da vila. A partida é uma placa com bandeirinha, o viveiro é uma placa com uma mudinha, e os apoios intermediários (N, T, B, C) são estacas com a letra.

- **Trecho vazio:** trilha de terra pisada, linha de giz tracejada e estacas com corda.
- **Trecho escolhido:** passarela de tábuas transversais com pregos, vigas e sombra. Cada tábua tem um tom de madeira levemente diferente. Sobre o rio, a passarela vira ponte, com pilares e corrimão.
- **Selo do trecho:** a pilha de tábuas com o número mostra o custo, e o escudo verde (R3) ou vermelho (R1) mostra a resistência. As árvores que o atalho derrubaria aparecem com um X vermelho discreto, que fica mais forte quando o trecho está escolhido ou sob o mouse. O trecho sob o mouse ganha um destaque dourado.
- **Teste animado:** ao clicar em **Testar carrinho**, o jogador sai da partida e monta cada trecho do caminho tábua por tábua. Ele anda (com a próxima tábua debaixo do braço), ajoelha (`kneel_0 → kneel_1`), a tábua aparece com um pouco de poeira e ele martela (`tool_0 → tool_2`, com martelo na mão de `ACTION_HANDS`). Com o trecho montado, ele sai da passarela e a Lia empurra o carrinho de mudas (madeira, dois caixotes de mudas e rodas que giram) até o fim do trecho. Depois o jogador monta o próximo.
  - **Resistência insuficiente:** no meio do primeiro trecho fraco, a tábua range, racha e cede. O carrinho afunda e balança, voam lascas e o ponto fica marcado com um anel vermelho e a placa "Cedeu! R1 < 3". O jogador não monta nada depois desse ponto. Se o trecho fraco estiver fora do caminho mais barato, o teste vai até ele.
  - **Caminho aprovado:** o carrinho chega ao viveiro com uma chuva de folhinhas, e o jogador comemora.
  - O teste leva cerca de 6 s no ritmo normal. O botão **Ritmo do teste** alterna para "rápido" (2×), e Esc, Enter ou um clique pulam a animação. Fora do teste, Esc continua voltando à vila.
- **Regras e mensagens:** não mudaram. Continuam em `FirstTask.evaluate` (rotas, custos, resistência mínima 3, árvores e limite de tábuas), e as mensagens de Carlos são as mesmas. O atalho que corta árvores, o caminho desconectado e o excesso de tábuas são reprovados na hora, sem animação. Só a reprovação por resistência é animada, e a mensagem dela aparece ao final (ou ao pular). Testar continua sem gastar tábuas.
- **Desempenho:** o terreno é pintado uma única vez numa textura em meia resolução, desenhada em 2× e compartilhada entre aberturas. O fundo fica numa camada própria que nunca é redesenhada. As passarelas, selos e placas só são redesenhados quando o projeto muda ou quando uma tábua entra. A cada quadro, apenas os personagens, o carrinho e as partículas são redesenhados, e a animação para quando termina.

Os testes ficam em `tests/test_exploration.gd` (`planner_animation_checks`): ordem das tábuas, carrinho esperando o trecho ficar pronto, trecho fraco correto, pular com o mesmo resultado, regras e mensagens inalteradas e fundo pintado uma vez. As capturas ficam em `docs/previews/minigame-ponte/` (antes e depois, em 1280×720 e 960×540) e são geradas por `tests/capture_minigame_ponte.gd`.

### Interior da Oficina comunitária

O portão da oficina (`VillageWorld.HOUSES[1]`) tem a interação **Entrar na oficina** em qualquer etapa. Um fade curto leva a um cômodo único em 3/4 (`scripts/exploration/workshop_interior.gd`): parede alta de tábuas, piso de madeira com entrada de tijolos, janela com feixe de luz, lampião, bancada com morsa e serragem, painel de ferramentas com silhuetas pintadas, prateleiras com latas e potes, armário, barril, balde, caixotes, cavalete com tábua e serrote, rolo de corda, vassoura, sacos de areia, tapete de entrada e capacho. Toda a arte é original, desenhada por código.

- O cômodo fica na mesma cena da vila, numa área fora dos limites do mapa (`WorkshopInterior.ORIGIN`). Missão, HUD, mochila (I), diário (J), mapa (M, que mostra o jogador no portão), dicas e pausa continuam funcionando. Lia fica do lado de fora.
- Dentro, `can_stand` delega para as colisões dos móveis do interior e a câmera fica fixa no centro do cômodo (zoom 2), com fundo escuro ao redor. Sair: andar pela porta embaixo ou E no capacho; o jogador volta à frente do portão, olhando para baixo.
- Na etapa de reparo, a bancada oferece **Recuperar ferramentas (2 tábuas)**: mesma ação `repair`, mesma animação, mesmo efeito e a mesma regra de `FirstTask.repair_tools()`. Antes dela, a bancada só explica o que falta, sem gastar nada. Martelo, serrote, trena, pá e regador aparecem quebrados e espalhados antes do reparo, e organizados e brilhando no painel depois.
- O cenário do interior e os móveis são desenhados uma vez (cache). Só o estado das ferramentas é redesenhado, e apenas no reparo; luz e brilhos animam por `modulate`.
- O save não guarda a posição do jogador, então a vila sempre carrega do lado de fora; o reparo continua salvo no checkpoint.
- A placa da oficina passou para o lado do portão, que antes ela bloqueava. Os marcadores de objetivo e o balão "E" agora desviam de placas (`_clear_of_signs`).

Capturas em `docs/previews/oficina/` (1280×720 e 960×540), geradas por `tests/capture_workshop.gd`. `frente-inspecionar-antes` mostra o rótulo sobreposto à placa, `frente-inspecionar` mostra a correção, e há ainda `frente-portao`, `interior-antes`, `interior-reparando`, `interior-depois`, `interior-porta` e `frente-saida`.

## Capítulo 2: Águas Turvas

Os pescadores encontraram peixes mortos no córrego da clareira, e a água desce para o rio da vila. O capítulo combina investigação, contenção e recuperação. É mais difícil que o primeiro e termina com uma nota de uma a três estrelas.

**Abertura (cutscene).** Uma cartela de título aparece e a câmera desce pelo córrego poluído enquanto Carlos chama pelo rádio. Depois, Lia e o protagonista chegam à clareira. Durante as cutscenes surgem barras de cinema e o HUD sai de cena; Esc pula a cena sem perder o progresso.

1. **Investigar.** Há seis estacas numeradas na margem do córrego e três suspeitos: tambores da oficina fechada, um cano de drenagem e uma pilha de pneus. O jogador tem **três tiras de teste**. Acima da fonte a água chega limpa; abaixo dela, contaminada. Com uma leitura no meio e outra acima, a fonte fica cercada, como numa busca binária. O diário (J) mostra o laudo do córrego.
   - **Seta em ordem.** Logo depois da conversa com a Lia, a seta de objetivo aponta a estaca 1 e, depois, a próxima estaca não coletada em ordem numérica (não a mais próxima). Coletar fora de ordem continua permitido; sem tiras, a seta aponta o abrigo.
   - **Minijogo de coleta** (`scripts/ui/sample_minigame.gd`). E na estaca abre uma janela de madeira com o corte do córrego. (a) O frasco sobe e desce: aperte E/clique com ele na faixa de **meia água**, longe da espuma e do óleo da superfície e do lodo do fundo. Errar só pede outra tentativa e não gasta tira. (b) A tira de teste é mergulhada (gasta 1 tira) e muda de cor aos poucos, do verde (limpa) ao laranja/marrom (contaminada), ao lado da escala com a marca de 20%. (c) Resultado: "Amostra N: X%". Esc cancela sem gastar nada até a tira ser mergulhada. A leitura e a regra de limpo/contaminado são as mesmas de `RestorationTask`.
   - **Estacas de medição.** Tronco de madeira com régua de nível d'água, placa numerada pintada e fita sinalizadora: amarela antes da coleta, verde com selo ✓ quando limpa, laranja com selo ! quando contaminada. A leitura fica numa plaquinha pendurada na própria estaca. As placas da vila e da clareira são tábuas de madeira com veios, moldura, pregos, postes com sombra e setas entalhadas. Capturas antes/depois em [docs/previews/amostras/](docs/previews/amostras/) (`tests/capture_amostras.gd`).
2. **Registrar a fonte.** A ficha de cada suspeito informa se já há provas: uma amostra limpa acima e uma contaminada abaixo, sem outro suspeito no meio. Registrar o suspeito certo sem provas não conclui a etapa; registrar o errado conta como erro. Sem tiras, o abrigo de campo repõe duas, o que também pesa na nota.
3. **Descoberta (cutscene).** O cano vem da antiga oficina de motores, onde tambores de óleo usado foram enterrados. Carlos avisa que um temporal chega ao entardecer.
4. **Conter.** O jogador fecha o registro do cano e instala **duas barreiras de tábuas de madeira** atravessando o córrego, que represam o óleo. A água clareia em parte.
   O cano de drenagem é um tubo de concreto velho que sai de um monte de terra com capim. Tem juntas, ferrugem e lodo, e a boca com aro fica sobre a água. O **registro** está sempre no mundo: uma caixa de concreto sobre o cano, com volante vermelho e a plaquinha "REGISTRO". Aberto, mostra um indicador vermelho com seta e um fio de água oleosa cai da boca, com mancha iridescente e espuma. Fechado, o volante fica meia-volta girado, o indicador fica verde, aparece a etiqueta "FECHADO" e a boca só pinga de vez em quando. O centro do volante é `RestorationWorld.VALVE_WHEEL` (2175, 623), onde as mãos da animação `valve` fecham a partir do ponto de interação do cano. A descarga tem camada própria (`PipeDischarge`, 8 quadros/s) e não redesenha o cenário. Capturas antes/depois em [docs/previews/cano/](docs/previews/cano/).
5. **Limpar.** Separar os seis depósitos de resíduos rende **31 trechos** de mangueira.
6. **Reparar.** O filtro da cisterna consome dois trechos, sobrando 29.
7. **Projetar a irrigação.** A rede tem **8 × 6** células e precisa alimentar quatro canteiros. Raízes e **solo contaminado** bloqueiam a passagem, pedras custam dois trechos e a pressão alcança **11 passos**. A rota mais barata (22 trechos) liga tudo, mas falha por pressão. A solução exige **dois troncos** e custa no mínimo **28**, o que deixa uma peça de folga. Depois de cada teste, os canteiros mostram a distância em passos.
8. **Plantar.** Em cada canteiro, um E abre o minijogo de plantio: escolher a espécie certa para o solo, cavar, plantar e regar. O regador comporta duas regas e é reabastecido na cisterna; vazio, o minijogo para antes de regar. Um trovão anuncia a tempestade.
9. **Temporal (cutscene).** O céu escurece, a chuva cai, as barreiras seguram o óleo, o córrego volta a correr limpo e os canteiros florescem. Carlos anuncia a retirada dos tambores e um ecoponto na vila.

| Espécie | Característica do canteiro no jogo |
| --- | --- |
| Ipê-amarelo | Sol e solo seco |
| Ingá | Umidade |
| Embaúba | Área aberta e degradada |
| Aroeira | Terreno pedregoso |

**Nota:** três estrelas exigem nenhuma tira extra, nenhum registro errado e no máximo três testes da rede. Cada falha tira uma estrela, com mínimo de uma.

O progresso é salvo a cada etapa (versão 3) e reconstruído repetindo as ações, então valores adulterados não liberam etapas. Saves do capítulo 2 anterior recomeçam o capítulo novo; o Capítulo 1 não é afetado.

`tests/campaign_solution.gd` guarda a solução de 28 trechos, a rota armadilha de 22 e as duas amostras da busca binária. O mínimo foi verificado por um solver exato (Dreyfus–Wagner com busca de pressão).

## Capítulo 3: A Grande Chuva (encerramento)

Dias depois da clareira, o rádio do Carlos avisa: um temporal vai fazer o rio transbordar. A Vila do Ipê aparece debaixo de chuva (`scenes/storm.tscn`, `scripts/exploration/storm_chapter.gd`, mundo `StormWorld`, que herda o `VillageWorld` e acrescenta rio cheio, água rasa nas margens e a maré do ecoponto). A chuva engrossa a cada desafio e vira tempestade com trovões no clímax. Cada desafio reaproveita algo dos capítulos anteriores:

1. **Alerta e abrigo**: no mural da Associação, trace rotas seguras no mapa (grafo com tempo em minutos) para Seu Bento, Dona Cida (sem escadas) e Tiago (passando na oficina). A cada rodada mais trilhas alagam.
2. **Ecoponto em perigo**: leve os tambores de óleo do Cap. 2 à plataforma elevada empurrando o carrinho de mão (cabem dois; pose de empurrar com as mãos nos cabos, roda que gira, tambores dentro da caçamba). Cada descarga é uma maré; o de tampa branca está vazio.
3. **Drenagem com a natureza**: no painel do rio, desvie duas enxurradas das casas com valas, sacos de areia e um jardim de chuva (grade 8 × 6, com pedras e raízes). Testar a água não gasta nada.
4. **Encosta e raízes**: em quatro covas, cada uma já com a muda certa para o seu solo, o minijogo de plantio dos outros capítulos (cavar, plantar e regar, sem o passo de escolha).
5. **Ponte**: a cheia chega à passagem do Cap. 1, que aguenta. A mata não cortada segura o barranco. Depois, quatro marteladas no tempo certo prendem as tábuas soltas.

**Encerramento**: a chuva passa, surge o arco-íris e a vila faz festa na praça com todos os personagens. A Lia retoma as escolhas da campanha, aparecem o **resumo da jornada** (estrelas dos três capítulos e a Saúde final), o **epílogo** (três cartelas), os **créditos rolando** e "FIM — Obrigado por jogar". Depois o jogador volta à vila em exploração livre, com céu limpo e pássaros. Se a Saúde não estiver em 100%, o epílogo diz quais moradores ainda podem ser ajudados.

O progresso é salvo a cada passo (`GameState.storm_progress`, reconstruído repetindo as ações em `StormTask.restore`), e saves antigos continuam válidos. A conclusão do Cap. 2 ganhou o botão **Seguir para o Capítulo 3**, Continuar leva ao Cap. 3 e a janela Capítulos mostra três cartões com prévias compactas. Design completo, regras e soluções de referência: [docs/capitulo3.md](docs/capitulo3.md). Testes: `tests/test_storm.gd` (campanha inteira pela API, com a solução em `tests/storm_solution.gd`).

### Cutscenes

`scripts/exploration/cutscene.gd` executa um roteiro de passos: movimento de câmera, caminhada de Lia ou do jogador, diálogo, cartela de título, luz do mundo, chuva, tremor, som e animação de qualquer valor do cenário. Passos podem rodar em paralelo (`"wait": false`) e ser sincronizados (`sync`). Pular aplica o estado final de cada passo.

**Câmera de cinema.** Cada passo `cam` é uma curva de Hermite cúbica: parte com a velocidade herdada e chega parada, ou, com `"through": true`, passa pelo ponto e segue direto para o próximo `cam` (tangente Catmull-Rom), sem parar no meio. O zoom anda em escala logarítmica junto com a posição. Os pontos são interpolados dentro da faixa de centros válidos para o zoom do momento, então a câmera nunca bate no limite do mapa no meio do trajeto. A posição final é arredondada no pixel da **tela** (`cine_snap`), não no do mundo, o que elimina os degraus de 1,6 px com zoom fracionário. O tremor (`shake`) é ruído suave com queda quadrática.

**Chuva** (`scripts/exploration/rain_layer.gd`). Ela fica numa CanvasLayer própria: três planos de gotas (longe, meio e perto), cada um com velocidade, comprimento, transparência e paralaxe diferentes. As gotas são traços de 1–2 px presos ao pixel e desenhados com um `draw_multiline` por plano. A inclinação do vento muda devagar, há névoa leve, escurecimento e relâmpagos: o passo `flash` gera um clarão duplo aditivo, sincronizado com o trovão do passo `sfx`, e relâmpagos mais fracos aparecem de vez em quando. A chuva entra e sai em fade. No mundo, que recebe a luz da cena, poças surgem aos poucos nas trilhas e na borda dos canteiros, e respingos nascem só dentro da área visível. Durante a chuva, a clareira (`set_rain_intensity`) balança as mudas em degraus pixel-art, numa camada própria (`SeedlingLayer`), e acelera o relógio do córrego e do lago sem saltar o desenho. O cenário estático não é redesenhado por quadro: a limpeza do córrego atualiza o shader a cada quadro e o barranco só a cada 5%. Esc zera chuva, poças, clarão, tremor e som na hora (`cinema_settle`).

A rede de irrigação instalada é uma mangueira semienterrada que segue as trilhas, da cisterna até um gotejador em cada canteiro. Antes, eram retas de 5 px saindo de x = 930 até cada canteiro, e duas delas cruzavam a tela inteira na cena do temporal. Os quadros antes/depois ficam em [docs/previews/cutscene-chuva](docs/previews/cutscene-chuva). Para gerá-los fora da tela: `godot --path . --position -10000,-10000 --resolution 1280x720 -s res://tests/capture_storm_cutscene.gd -- --out=docs/previews/cutscene-chuva --prefix=depois`.

### Card de conversa

O diálogo (`_begin_dialogue` em `exploration.gd`, herdado por `restoration.gd` e usado pelas cutscenes) é um card de papel com cantos arredondados, borda dupla e sombra. Uma plaquinha na cor do personagem fica sobre a borda superior, com o nome em destaque e o cargo menor (`CharacterArt.PROFILES`: Lia verde, Carlos azul). O retrato tem fundo suave na cor do personagem e o busto sai acima do card.

O texto aparece em máquina de escrever, a cerca de 50 caracteres por segundo. E, Enter, Espaço ou clique no card completam a fala e, no aperto seguinte, avançam. No canto, um indicador discreto mostra a página (`2/4`), "Continuar" ou "Fechar", a tecla E e uma seta que balança. O card entra e sai com deslize curto. `_advance_dialogue()` avança na hora, ignorando a digitação, e é o que os testes e as capturas usam. As capturas antes/depois estão em `docs/previews/dialogo/` e saem de `tests/capture_dialogue.gd`.

### Menu de pausa e modais

Esc abre o menu de pausa (`scripts/ui/pause_menu.gd`). Ele fica numa moldura de madeira em pixel-art, com veios, rebites de latão e interior de pergaminho, e uma placa de madeira com o título sobre o topo. Tudo é desenhado por código (`EcoTheme.wood_panel`, `plaque`, `wood_button`, `tab_button`, `keycap`). O menu tem três abas com ícones desenhados em blocos:

- **Jogo:** capítulo, objetivo atual (o mesmo do HUD) e um resumo do progresso. Botões Continuar, Recomeçar exploração (nas mesmas etapas de antes) e Voltar ao menu, que pede confirmação.
- **Controles:** tabela de teclas em tampas desenhadas.
- **Opções:** o mesmo painel das Opções do menu principal (veja abaixo).

Q/E, Tab/Shift+Tab ou ←/→ trocam de aba, Enter ativa o botão em foco (contorno dourado) e Esc volta ou fecha. Todos os modais de `_show_modal`, como diário, mapa, dicas, conclusões, ficha de suspeito e escolha de muda, além da mochila, usam a mesma moldura e abrem e fecham com escala e fade de cerca de 0,15 s. As capturas antes/depois estão em `docs/previews/pausa/` e saem de `tests/capture_pause.gd`.

### Janelas do menu principal e Opções

Todas as janelas do menu principal usam a mesma moldura da pausa (`EcoTheme.wood_window` / `close_window`): Opções, Capítulos, Começar do zero?, Como jogar, Créditos e A história. A janela se ajusta ao conteúdo, os botões ficam numa fileira centralizada, o foco vai para o primeiro controle e Esc fecha. A abertura e o fechamento usam a mesma animação da pausa.

**Opções** é um único componente (`scripts/ui/options_panel.gd`), usado tanto na janela do menu quanto na aba Opções da pausa. Ele tem duas seções:

- **Áudio:** interruptor de madeira **Música**; sliders **Volume da música** e **Volume do ambiente** (trilho entalhado, preenchimento verde-folha, pino de latão, valor em %, ←/→ de 5 em 5); interruptor **Efeitos sonoros**. Este último controla `GameState.sound_enabled`, que liga e desliga os sons de interface, de interação e de ambiente; não é um mudo geral.
- **Tela:** interruptor **Tela cheia**, que acompanha o estado real da janela, inclusive quando F11 ou Alt+Enter mudam o modo.

**Como jogar** reutiliza a tabela de teclas da aba Controles (`PauseMenu.controls_table`). **Créditos** se divide nas seções Jogo, Arte e Fonte, com a música num cartão em destaque. As capturas antes/depois estão em `docs/previews/menu-principal/` e saem de `tests/capture_main_menu.gd`.

### Prévias dos capítulos

A janela **Capítulos** mostra uma miniatura real de cada mapa (`scripts/ui/chapter_preview.gd`). O próprio mundo (`VillageWorld` ou `RestorationWorld`, com água, props, Lia e o jogador, sem placas) é desenhado uma única vez num `SubViewport`. A imagem vai para um cache estático e o viewport é liberado; depois disso, abrir e fechar a janela não redesenha mais o mundo.

- **Capítulo 1:** a oficina, o rio com contorno orgânico, a ponte e o viveiro. Concluído, aparece o ipê plantado.
- **Capítulo 2:** a cisterna, um canteiro, a oficina fechada e o córrego, poluído até o capítulo terminar e limpo depois, com as mudas crescidas.

Cada prévia reflete o estado do capítulo:

- **Bloqueado:** miniatura dessaturada e escurecida por shader, com vinheta, cadeado de latão e a faixa "Conclua o capítulo anterior".
- **Em andamento:** realce dourado e o objetivo atual do save numa faixa de pergaminho.
- **Concluído:** selo de latão; no Capítulo 2, as estrelas da avaliação.

A moldura é de madeira, com rebites, e a textura é exibida 1:1 com filtro nearest. As capturas estão em `docs/previews/capitulos/` e saem de `tests/capture_chapters.gd`.

### Mapa (M) e nitidez das fontes

O mapa (`Exploration.map_layout` e `_draw_map`, herdados pela Clareira) troca as bolinhas por ícones pixel-art de `HudIcons`, os mesmos da seta de objetivo: lixeira ♻, tábuas, lupa, martelo e chave, pontezinha, muda, tubo de ensaio, tiras, volante, boia, caixa d'água, gota, regador, porta e balão da Lia. Cada ícone tem contorno claro de 1 px (`HudIcons.draw_outlined`) e cai num pixel inteiro, com filtro nearest. O objetivo atual pulsa num disco dourado com anel. O jogador é um rosto que olha para onde está virado, com uma seta à frente. A legenda mostra Você, Lia, Objetivo e Ponto de interesse. Os nomes vão em etiquetas de papel com sombra de 1 px e fonte de 14 px. Lugares são posicionados primeiro, depois objetivos e por último os demais pontos. Cada etiqueta tenta ficar acima, abaixo, à direita ou à esquerda do ícone, sem cobrir outra etiqueta.

A Outfit é rasterizada com hinting leve, glifos em pixel inteiro (sem subpixel), antialiasing em tons de cinza, sem mipmaps nem MSDF, e oversampling automático do viewport (`EcoTheme.sharpen`). Rótulos desenhados no mundo, como os marcadores de objetivo e o texto flutuante de coleta, passam pelo zoom da câmera. Para não saírem borrados, são desenhados com a escala do nó desfeita, em tamanho de fonte compensado (16 × zoom, inteiro) e num pixel inteiro da tela (`_draw_marker_label`, `draw_world_text`). `tests/test_map.gd` cobre ícone por tipo de alvo, rótulos sem sobreposição, posições inteiras e as flags da fonte.

## Objetivo maior: Saúde de VerdeVale

A campanha tem um objetivo que liga os capítulos: devolver a saúde à vila. São quatro indicadores, **Água, Mata, Resíduos e Comunidade**, cada um valendo até 25%. O selo **Vila X%** fica na HUD, abaixo dos botões, e **V** abre o painel com a vista da vila (fica verde conforme o progresso), as barras e a lista de conquistas.

| Conquista | Quando | Pontos |
| --- | --- | --- |
| Madeira da vila reaproveitada | Cap. 1, seis conjuntos de tábuas | +5 Resíduos |
| Passagem reaberta sem cortar árvores | Cap. 1, ponte construída | +5 Mata, +5 Comunidade |
| Primeiro ipê plantado | Cap. 1, plantio no viveiro | +5 Mata |
| Fonte da poluição descoberta | Cap. 2, registro do cano | +5 Água |
| Vazamento de óleo contido | Cap. 2, registro e barreiras | +5 Água |
| Resíduos da clareira separados | Cap. 2, seis depósitos | +10 Resíduos |
| Clareira irrigada e replantada | Cap. 2, conclusão | +5 Mata, +5 Água |
| Moradores em segurança | Cap. 3, abrigo | +5 Comunidade |
| Ecoponto protegido | Cap. 3, tambores na plataforma | +5 Resíduos |
| Enxurrada desviada | Cap. 3, drenagem | +5 Água |
| Encosta firme | Cap. 3, mudas na encosta | +5 Mata |
| Latas levadas à reciclagem | Tarefa do Tiago | +5 Resíduos, +5 Comunidade |
| Muda na horta comunitária | Tarefa da Dona Cida | +5 Mata, +5 Comunidade |
| Peixes de volta ao rio | Tarefa do Seu Bento | +5 Água, +5 Comunidade |

A história principal leva a vila a **70%** (Cap. 1: 20, Cap. 2: 30, Cap. 3: 20); os **100%** exigem ajudar os três moradores. Os valores dos Caps. 1 e 2 foram rebalanceados quando o Capítulo 3 entrou, para a soma continuar em 100%. A vila passa por cinco faixas: *Vila em alerta* (0%), *em recuperação* (25%), *em equilíbrio* (50%), *sustentável* (75%) e *VerdeVale modelo* (100%, com cartela de celebração). Cada ganho aparece numa faixa de pergaminho sob o selo; ganhos durante cutscenes, diálogos ou janelas esperam a tela ficar livre. As telas de fim de capítulo e o menu (item **VerdeVale** e linha do Continuar) também mostram a porcentagem. Saves anteriores recebem as conquistas que a história já garante.

### Moradores

| Morador | Onde | Tarefa |
| --- | --- | --- |
| **Tiago**, catador de recicláveis | Praça | Depois da mochila, pede ajuda com três latas: perto da oficina, atrás da associação e além do rio. |
| **Dona Cida**, horta comunitária | Sul, junto à trilha | Com o kit do viveiro, o jogador planta uma muda na horta dela. |
| **Seu Bento**, pescador | Píer do rio; no Cap. 2, píer do lago da clareira | Na investigação dá uma pista sobre onde os peixes ainda nadam; depois do Cap. 2 comemora os peixes de volta. |
| **Carlos**, prefeito | Praça, depois do Cap. 1 | Resume a saúde da vila, sugere o próximo morador a ajudar e abre o painel. |

Um **!** sobre o morador indica algo novo a dizer ou pedir; **✓** indica tarefa pronta para entregar. Os moradores viram para o jogador quando ele se aproxima e têm colisão. As falas mudam conforme o capítulo e o progresso. O estado das tarefas fica em `GameState.villager_progress`.

As falas seguem a fase da campanha (`Villagers.story_phase()`), sem mudar tarefas nem regras:

- **Cap. 2 pendente:** Carlos aponta a Clareira das Águas, e Seu Bento comenta o cheiro de óleo no córrego.
- **Cap. 2 concluído, Cap. 3 pendente:** Carlos avisa do temporal que a Defesa Civil anunciou e convida para o **Capítulo 3 · A Grande Chuva** (o gancho da abertura do capítulo). Tiago, Dona Cida e Seu Bento comentam o céu fechando e a chuva forte que vem.
- **Cap. 3 concluído:** Carlos comemora a festa depois da Grande Chuva e sugere os moradores que faltam. Os outros lembram do ecoponto que aguentou a cheia, da horta inteira e da mata da margem que segurou o barranco.

Durante o Capítulo 3, as falas do abrigo e do ecoponto ficam em `storm_villagers.gd`.

Código: `scripts/core/village_health.gd` (regras), `scripts/exploration/villagers.gd` (moradores e tarefas), `scripts/ui/health_badge.gd` e `scripts/ui/health_view.gd` (interface). Testes: `tests/test_village_health.gd`.

### Vila viva: caminhos, vegetação, placas e pássaros

O cenário da vila (`VillageWorld`) é desenhado por código em `scripts/exploration/village_decor.gd`, e a fauna anima numa camada própria, `scripts/exploration/wildlife_layer.gd`.

- **Caminhos.** Terra batida com borda irregular: grama entrando, beiradas de terra, seixos na margem, faixa central mais clara, grãos e pedrinhas, sulcos de carrinho nos trechos longos e pegadas nos estreitos. As junções têm cantos arredondados. A praça é calçada com paralelepípedos, tem meio-fio e um mosaico de flor de ipê no centro. As portas das quatro casas ganharam lajotas, e pisantes levam da Associação até a trilha. Os retângulos de `TRAILS` continuam sendo o traçado de referência (som dos passos em `surface_at`, poças, mapa) e a arte não passa de 5 px deles. A clareira usa a mesma função de caminhos.
- **Vegetação.** As árvores têm três espécies, escolhidas pela posição: copa arredondada com volume e luz, copa média (com pitangas a partir de 50%) e ipê-amarelo com flores caídas em volta. Todas têm raízes e sombra de contato. A vila também ganhou arbustos claros e escuros (alguns florescem conforme a saúde), canteiros junto às casas, duas hortas com cerca baixa, caixotes, vasos, capim alto, pedras e cogumelos. Só os arbustos grandes, as cercas e os caixotes têm colisão, e nada fica sobre caminhos, interações ou moradores.
- **Bancos.** Todos os bancos (vila, clareira e Cap. 3) usam `WorldProps.draw_bench(canvas, point, variant, wet, extra)`. São bancos de praça em 3/4: ripas de madeira separadas no assento e no encosto, veios, pregos, pés de ferro fundido com travessa, desgaste, contorno escuro, luz do alto à esquerda e sombra de contato. O banco do norte da praça tem encosto e o do sul não tem. O detalhe acompanha a saúde: folhas caídas no banco do sul até 25%, um vaso com muda ao lado do banco do norte a partir de 50% e um gatinho cochilando no banco do sul aos 100%. Na Grande Chuva (Cap. 3) o banco aparece molhado, com reflexos, gotas e poça embaixo. Posições e colisões não mudaram.
- **Placas.** Todas ficam na grama, ao lado dos caminhos: nenhuma invade trilha, porta, ruína, casa, copa ou ponto de interação, e as setas apontam para o viveiro. A colisão de cada placa tem o tamanho da tabuleta desenhada (`VillageWorld.sign_rect`). O letreiro (vila e clareira) usa uma fonte própria do mundo, `VillageWorld.sign_font()`: a mesma Outfit 600 em MSDF, sem hinting e sem subpixel, para não borrar com o zoom da câmera. Ele é desenhado em pixel inteiro, com sombra de 1 px e contorno escuro fino. As fontes da interface não mudaram.
- **Painel do rio.** Agora é um quadro de projeto num cavalete de madeira, com moldura, tábua no topo, a planta da passagem (margens, rio, trecho de terra S–N e ponte de tábuas N–V, nós com letras de pixel), régua, bilhete com alfinete e pregos de latão. Ele fica na grama ao norte da rua, antes da cabeceira (`BOARD_POSITION` 896×466), e é lido da rua. Marcador, seta e balão usam a nova posição.
- **Saúde de VerdeVale no cenário.** `VillageWorld.set_health(percent)` usa as faixas de `VillageHealth.RANKS`. De 0% a 100%, o gramado fica mais verde, os canteiros abrem, aparecem mais flores no chão e mais arbustos florescem. Aos 100%, bandeirinhas são estendidas sobre a praça. O cenário estático é redesenhado uma vez por mudança de faixa; ganhos durante o jogo (`GameState.health_gained`) atualizam a vila na hora.
- **Pássaros e borboletas.** São quatro espécies de pássaro (sabiá, bem-te-vi, sanhaço e tico-tico). Eles pousam em copas, cumeeiras, cercas, bancos e no painel, bicam e viram a cabeça. Quando o jogador chega perto, levantam voo e pousam longe dali. Bandos em V cruzam o mapa com sombra no chão, e borboletas rondam canteiros e arbustos. A quantidade cresce com a saúde: 2 pássaros pousados aos 0% e 10 aos 100%; bandos de 2 a 6, cada vez mais frequentes; de 0 a 10 borboletas. A camada é um único `Node2D` com `_process` leve e não redesenha o cenário. O fundo da tela de título usa o mesmo mundo, então também tem pássaros; lá a camada fica no z do mundo, abaixo do logo, do menu e das janelas (no jogo ela fica acima de props e personagens e abaixo da HUD).
- **Canto dos pássaros.** Para o áudio de ambiente acompanhar a vila, `VillageWorld.birdsong_level()` devolve de 0,35 a 1,0 conforme a faixa, e o sinal `life_changed(band)` avisa quando ela muda. O áudio de ambiente usa esse nível para a frequência, a variedade e o volume dos cantos (veja **Pássaros, passos e água próxima**).

Os testes ficam em `tests/test_world_collision.gd` (`scenery_checks`). Eles verificam placas fora de caminhos, portas, ruínas, casas, copas e interações; o painel fora da rua, alcançável e sem disputar com as inspeções; vegetação que não bloqueia caminhos nem interações; tudo alcançável a pé; fauna que escala com a saúde e pássaros que fogem do jogador; e o cenário sem redesenho por quadro. As capturas antes/depois ficam em `docs/previews/vila-viva/` e saem de `tests/capture_vila_viva.gd` (veja o comando no cabeçalho do script). Elas foram feitas antes da fonte nítida das placas, que por isso não aparece nelas (já mostram o canteiro sem a cruz e a cerca nova). Nas capturas de saúde, o selo da HUD continua mostrando 0% porque a HUD não é atualizada pelo script.

## Arte e animação

As quatro casas ativas estão em `assets/world/house_*.svg` (224 × 208, fundo transparente, `crispEdges`). Todas têm volume (fachada iluminada e lateral em sombra), telhado com fileiras de telhas, cumeeira e beiral, sombra de contato no chão e janelas com moldura, vidro e brilho. Cada uma tem identidade própria:

- **Casa da praça** (`house_plaza.svg`): telhas terracota com água-furtada, toldo listrado sobre a porta, relógio, venezianas, lampião e dois bancos.
- **Oficina comunitária** (`house_workshop.svg`): chapa ondulada com claraboia e chaminé fumegante, paredes de tábuas, portão largo de duas folhas, engrenagem, painel de ferramentas, cavalete, caixotes e calha.
- **Associação** (`house_association.svg`): telhas ocre, frontão com óculo, varanda com colunas, guarda-corpo e deque, placa com três pessoas, mural de avisos, porta dupla verde e bandeirinhas.
- **Viveiro** (`house_nursery.svg`): casinha de telhas verdes com trepadeira e porta em arco, estufa de vidro com prateleiras de mudas, vasos e regador. O mesmo desenho aparece no abrigo de campo da clareira.

A base das construções continua na parte inferior do retângulo, então colisão e profundidade não mudaram. As capturas antes/depois ficam em `docs/previews/casas-antes-depois/`. O retângulo escuro que cobria o terreno atrás das construções foi removido. Os arquivos anteriores continuam preservados em `assets/art/raw/`.

Jogador e Lia andam em oito direções (`assets/art/player_walk8.png`, `player_walk8_sem_mochila.png` e `lia_walk8.png`): células de 32 × 48, quadro parado e ciclo de quatro quadros (contato, passagem, contato oposto, passagem) com sobe-desce de 1 px. Na diagonal a velocidade é a mesma das direções retas. As ações do jogador usam quadros desenhados em `assets/art/player_actions.png` (21 poses em quatro direções: agachar e pegar, golpe de ferramenta, regar, ajoelhar, anotar, enrolar, girar o volante, serrar, estender os braços na margem e pisar na pá); ferramentas e itens ficam presos ao ponto da mão de cada quadro. Tudo é gerado por `tools/gen_character_frames.py` a partir das spritesheets originais de 96 × 192, preservadas em `assets/art/raw/`. Layout e prévias antes/depois: [docs/animacao-personagens.md](docs/animacao-personagens.md) e `docs/previews/animacao/`. Os retratos de Lia e Carlos participam das conversas.

A água é animada por shaders em pixel art, compatíveis com GL Compatibility. No rio da vila, ondinhas e brilhos descem com a correnteza, as margens vão e voltam, e há espuma junto aos apoios antigos ou às pilastras sob a ponte construída. Na clareira, o córrego segue a mesma regra de poluição de `water_color()`, o brejo abre anéis junto ao ponto de reabastecimento e a cisterna fica parada e turva até ser reparada; depois do conserto, a água ondula e a torneira corre. No teste da irrigação, a água avança célula a célula pelos canos, com a frente clara e brilhos correndo, mantendo os 0,12 s por célula. Ao regar, as gotas espirram e molham a terra. Capturas em [docs/previews/agua/](docs/previews/agua/).

Rio, córrego, brejo e lago têm contorno orgânico em degraus, com faixa de areia, seixos, barranco escuro com sombra sobre a água e tons mais fundos no centro. Há também vitórias-régias, juncos, capim, florzinhas, pedras, um tronco submerso e deques de madeira com estacas (no rio, perto da coleta da margem, e no lago); os deques podem ser pisados. A forma de cada corpo d'água (`WaterShape`) define ao mesmo tempo a colisão, as margens e a máscara do shader. O córrego poluído fica turvo, esverdeado e marrom, com manchas de óleo de reflexo iridescente, escuma amarelada nas margens, lixo flutuante e bolhas. A sujeira é mais densa junto ao cano e dilui rio abaixo. As barreiras seguram a mancha do lado de montante, e a água clareia conforme a missão avança. Capturas antes/depois em [docs/previews/agua-v2/](docs/previews/agua-v2/).

Os seis depósitos de resíduos da clareira são pixel-art gerada por código em `WorldProps.debris_texture(id)`, com 1 texel por pixel do mundo, montada uma vez e guardada em cache. Cada objeto tem contorno escuro próprio e luz vinda do alto-esquerda, e o monte inteiro fica sobre uma sombra de contato suave. Cada depósito tem silhueta, tamanho e paleta próprios, para que nenhum pareça repetido à distância. A mangueira reaproveitável aparece em todos, mas discreta e de um jeito diferente em cada um:

- **lata** (vermelho, amarelo e prata, compacto): tambor pequeno enferrujado e amassado com faixa amarela, pirâmide de latas com rótulos coloridos e latas amassadas no chão. A ponta da mangueira sai de baixo do tambor.
- **bobina** (madeira e borracha, alto): carretel de madeira de pé com a mangueira enrolada no miolo e a ponta caindo no chão, pneu velho deitado e tábuas soltas.
- **tubos** (branco, cinza e laranja, comprido e baixo): canos de PVC cruzados, calha galvanizada, joelho laranja e balde amarelo quebrado. A mangueira está amarrada no cruzamento dos canos.
- **deposito** (preto, azul e papelão, o mais alto): sacos de lixo pretos e azul empilhados, caixa de papelão rasgada e sacola branca. Um laço de mangueira escapa por baixo dos sacos.
- **encosta** (terra e terracota, largo): barranco com tijolos e telhas meio enterrados e garrafas de vidro âmbar e transparente. A mangueira brota da terra.
- **trilha** (colorido, a fileira mais longa): caixinha de leite, sacolas branca e rosa, garrafa PET, embalagem de salgadinho, bandeja de isopor, garrafa âmbar e uma rede de pesca embolada com boias laranja, com a mangueira enroscada nela.

`WorldProps.debris_items(id)` devolve a lista de itens visíveis de cada depósito (por exemplo `["lata", "tambor", "tampinha", "mangueira"]`), para que a animação de coleta mostre o personagem pegando objetos coerentes com o monte.

Mosquinhas animadas (`DebrisFlies`, que redesenha só o próprio nó) indicam que o monte é interagível. A mangueira carregada no gesto de "Separar resíduos" é um rolo verde em espiral desenhado em vetor (`draw_hose`). Posições, colisão e profundidade não mudaram. As capturas antes/depois ficam em [docs/previews/residuos/](docs/previews/residuos/) e são geradas com `godot --path . -s res://tests/capture_debris.gd -- <prefixo>`; as da variedade são `variedade-*.png` (a folha lado a lado sai de `tests/capture_debris_lineup.gd`).

As mudas dos quatro canteiros também são pixel-art gerada por código (`WorldProps.draw_seedling(canvas, espécie, estágio, crescimento, variante)`, com texturas em cache), cada uma com contorno escuro, luz do alto-esquerda e sombra de contato. Há dois estágios: a muda recém-plantada (`sown`) e a planta firmada (`recovered`), que cresce e floresce com o `bloom` da tempestade final.

- **Ipê-amarelo**: caule fino marrom e folhas compostas miúdas. Recuperado, abre uma copinha de flores amarelas.
- **Ingá**: folhas largas verde-escuras em pares. Recuperado, carrega vagens verdes compridas.
- **Embaúba**: haste reta e clara, folhas palmadas grandes com o verso prateado à mostra. Recuperada, fica bem mais alta e ganha um segundo andar de folhas.
- **Aroeira**: folhagem miúda e densa. Recuperada, mostra cachinhos de frutinhas vermelhas.

As seis covas de um canteiro usam variantes determinísticas da espécie (altura, espelhamento, inclinação e número de folhas), por isso não há cópias idênticas. O modal "Escolha da muda" mostra o mesmo desenho ao lado de cada espécie. Se a espécie estiver errada, o botão fica vermelho com um X por cerca de 1 s, o card treme na horizontal por 0,35 s e volta à posição original, a explicação aparece em vermelho-escuro e a muda não é gasta. Se a espécie estiver certa, o botão fica verde enquanto o modal fecha e o plantio começa. As capturas ficam em [docs/previews/mudas/](docs/previews/mudas/), em 1280×720 e 960×540. Elas são geradas com `godot --path . -s res://tests/capture_mudas.gd -- [960x540]`, e a folha com todas as variantes sai de `tests/capture_seedlings.gd`.

O catálogo [EcoCity-Sprites.pdf](docs/EcoCity-Sprites.pdf) reúne os personagens, as construções antigas e as quatro casas novas; `docs/sprites-manifest.json` registra dimensões e hashes. A geração fica em `tools/build_sprite_catalog.mjs`.

## Desempenho e testes

Cenário estático e personagens são desenhados separadamente. A água anima em nós próprios (`WaterSurface`, shader), sem tirar o cenário do cache. Árvores e placas mantêm seus comandos no Godot; os personagens só são redesenhados quando mudam pose ou equipamento. O cenário é atualizado por mudanças da missão. A comparação anterior está em [docs/desempenho.md](docs/desempenho.md); os números documentados se referem à versão e à cena indicadas naquele teste.

```sh
GODOT=/caminho/do/Godot tools/run_tests.sh
```

A suíte verifica grafos, colisões, acesso aos objetivos, conservação de recursos, a investigação (amostras, provas, tiras e erros), contenção, conectividade e pressão da irrigação, a nota, espécies, regador, checkpoints, cancelamento de ações, o interior da oficina (porta, câmera, colisões, reparo e cache), transparência das casas e a camada de água animada (sem redesenhar o cenário). Uma partida completa do Capítulo 2 roda as três cutscenes quadro a quadro, e o menu é testado sem gravar o save do jogador.

Testes em sessão gráfica:

```sh
/caminho/do/Godot --path . -s res://tests/test_display.gd
/caminho/do/Godot --windowed --resolution 1280x720 --path . -s res://tests/test_restoration_display.gd
/caminho/do/Godot --windowed --resolution 1280x720 --path . -s res://tests/test_menu_display.gd
```

`tests/capture_field_actions.gd` captura as poses de trabalho e a seleção de mudas; `tests/capture_animation_strips.gd` gera as tiras antes/depois das animações. `tests/capture_exploration.gd`, `tests/capture_restoration.gd` e `tests/capture_handoff.gd` registram as demais cenas sem gravar progresso. A cena anterior de grafos permanece em `scenes/level.tscn`.

Fonte Outfit: licença SIL OFL em `assets/fonts/OFL.txt`.

Equipe: Igor Romero Guerra, João Gabriel Leite Borges, Pedro Maia Araujo Costa e Vinni Lorenzo Gomes.

## Áudio

Os testes e as capturas executados por scripts em `tests/` isolam as preferências antes de iniciar os autoloads. Cada processo usa arquivos temporários exclusivos (`test_settings_<pid>_<ticks>.cfg` e `test_save_<pid>_<ticks>.json`), removidos ao encerrar; não leem nem gravam as configurações e o save reais do jogador. O runner também exporta `ECOCITY_TEST_MODE=1`. Isso permite executar suítes de worktrees diferentes em paralelo mesmo quando compartilham o diretório `user://`.

O menu, a Vila do Ipê e a Clareira das Águas têm trilhas em loop com transições suaves. Em Opções, use o interruptor **Música** e o slider **Volume da música**; as preferências são salvas separadamente do progresso. Na vila, diálogos e modais usam um arranjo sem melodia; na clareira, a música fica mais baixa durante os diálogos.

**Transições, sem cortes secos.** O `AudioManager` mantém três players no autoload, então a música continua ao trocar de cena (menu, vila, clareira, Capítulo 3, pausa → menu, recomeçar, carregar save). Faixas diferentes trocam com crossfade equal-power de 2,5 s; a abertura entra do silêncio em 2 s; o arranjo calmo da vila (diálogos, modais, pausa e chuva) entra em 1,5 s, sincronizado; na clareira, o diálogo reduz 6 dB em 1 s. Pausar não para a música. A chuva abafa a música em rampa mesmo quando o clima muda na hora, e volume/liga-desliga nas Opções usam rampa de 0,3 s. A festa e os créditos do Capítulo 3 também trocam com crossfade. `AudioManager.stop_music()` sai em fade de 2 s.

**Faixa do Capítulo 3.** Durante o temporal, `storm.tscn` pede `storm_rain`. Enquanto `assets/audio/music/storm_rain.ogg` não existir, toca a vila (com o arranjo calmo da chuva). Para usar a faixa nova, basta adicionar o arquivo (importado com `loop=true`); o mapeamento fica em `AudioManager.OPTIONAL_TRACKS`.

- Cozy Farm Music by Bramble & Byte (itch.io: aquumgifts) — demo gratuita
- Pelican Breeze — An Evening at the Bar, por Agavius (CC0)

Licenças, durações, preparação do loop do menu e validação: [créditos musicais](docs/CREDITOS.md). Testes adicionais: `godot --headless --path . -s res://tests/test_audio.gd`.

### Clima e ambiência (também para a Fase 3)

A chuva é sintetizada continuamente pelo jogo, sem gravações ou downloads: ruído colorido estéreo, respingos e pingos graves, com variação lenta aleatória. Não há um loop curto que se repete. **Volume do ambiente** no OptionsPanel compartilhado ajusta o bus Ambience e fica salvo em `user://settings.cfg`; o interruptor **Efeitos sonoros** também silencia a ambiência. Música e ambiente têm volumes independentes.

Uma cena futura pode manter chuva durante a fase inteira:

```gdscript
func _ready() -> void:
    AudioManager.play_music("clareira_firefly_night")
    # clima, intensidade, fade em segundos, cutoff em Hz, redução em dB, trovões
    AudioManager.set_weather("rain", 0.7, 2.0, 4000.0, -3.0, false)
    tree_exiting.connect(AudioManager.set_weather.bind("clear"))
```

`set_weather(kind, intensity=-1, fade_s=1.25, cutoff_hz=3600, music_db=-4, thunder=false)` aceita `clear`, `drizzle`, `rain` e `storm`. Sem intensidade explícita, os três presets chuvosos usam 0,3 / 0,65 / 1; um valor explícito entre 0 e 1 substitui o preset. Cutoff e redução são os valores na intensidade máxima e entram gradualmente com a chuva. Para chuva longa, prefira cutoff entre 3600–6000 Hz e redução entre −2 e −4 dB; a vila usa o arranjo calmo preservando sua posição. Trovões são opcionais, baixos, com envelope de seis segundos e intervalos aleatórios de 35–95 segundos.

`set_weather("clear")` encerra suavemente e desliga o player/gerador; a limpeza deve acontecer ao sair de qualquer cena que ativar clima. A exploração já conecta essa limpeza, e subclasses podem ativar o clima depois de `super._ready()`. Trocar apenas a música não cancela o clima. Para a cutscene atual, `set_rain(true/false)` usa intensidade máxima (fade de áudio de ~1,25 s), cutoff de 1200 Hz e redução de 8 dB; pular a cena desliga o som da chuva na hora.

[Amostra original de oito segundos](docs/previews/audio/chuva-amostra.wav). Para regenerar: `godot --headless --path . -s res://tests/test_audio.gd -- --rain-sample-only`. O runner `tools/run_tests.sh` inclui os testes de clima no grupo ÁUDIO.

### Pássaros, passos e água próxima

A Vila e a Clareira têm quatro padrões de canto procedural, com glissandos, trinados, timbre e posição estéreo variáveis. Um pool de doze cantos é preparado um por quadro durante a espera inicial e reutilizado entre cenas, com pan e altura sorteados ao tocar. A densidade acompanha a vida do lugar: `environment_audio.gd` lê `birdsong_level()` do mundo atual a cada 0,25 s (só um índice de array, sem custo por quadro). Com a vila em alerta (nível 0,35) há poucos cantos espaçados, de 11 a 30 s, de uma ou duas espécies. Com a VerdeVale modelo (1,0) os cantos vêm a cada 2,5–7 s, com as quatro espécies e um pouco mais de volume. A `StormWorld` zera o nível durante a chuva, então não há canto nenhum. Na Clareira, o nível acompanha a recuperação (etapa da missão, de 0,15 a 1,0) e nunca fica abaixo do que a Saúde da vila daria. Os pássaros ficam abaixo da música e silenciam na chuva, no interior da oficina, no menu e quando a iluminação indica noite. Para cenas futuras com ciclo de dia/noite, `AudioManager.environment.daytime = false` também os desliga.

Os passos seguem os contatos dos quadros 0 e 2 do ciclo de caminhada, usando o mesmo `walk_time` da animação; correr aumenta naturalmente a frequência. Grama, terra, madeira, areia e água rasa têm timbres próprios. **Chão molhado:** enquanto chove (`AudioManager.rain_target`/`rain_amount` acima de zero ou a `RainLayer` da cena ativa), grama, terra e areia viram `wet_grass`, `mud` e `wet_sand`: mais graves e com um chapinhado leve. Pisar numa poça visível da chuva (`RainLayer.puddle_spots` já cheia) toca `puddle`, um splash curto. Madeira e água rasa não mudam, e sem chuva nada muda. As variantes usam o mesmo cache dos passos secos (quatro por superfície, nove superfícies no máximo), sem síntese por passo. Pontes/deques e o interior usam madeira; trilhas e margens são consultadas diretamente nas constantes e nos contornos do mundo. Não há passos durante diálogo, ação, cutscene, transição de porta ou pausa. A água rasa está prevista para futuros locais caminháveis; os rios atuais continuam respeitando suas colisões.

O som depende do tipo de água. Cada linha da `WaterShape` tem um valor `flow` (1 = correnteza, 0 = água parada), o mesmo usado pelo shader. O ambiente usa a média desse valor nas linhas próximas, ponderada pela distância, e trechos mistos interpolam as duas camadas:

- **Água corrente** (rio da vila, córrego): murmúrio limpo de ruído passa-baixa (~750–1300 Hz), com ondulação lenta e gotejos raros, sem chiado largo nem rumor grave. Começa a 200 px do contorno e chega ao máximo a 24 px. O teto do player é 0,18 (−14,9 dB), cerca de −34,6 dBFS RMS antes do bus Ambience. Isso fica 12 dB abaixo da versão anterior e uns 20 dB abaixo da música, que tem −14,3 dBFS RMS. Com o volume de ambiente padrão (0,7, −3,1 dB), dá uns −37,7 dBFS. A Clareira toca 35% mais baixo; a poluição abafa o som e acentua as borbulhas.
- **Água parada** (lago da Clareira com o píer, brejo, poças): só uma marolinha lenta batendo na margem, a cada 2,2–4,2 s, mais uma bolha rara a cada 3,5–9 s. Começa a 120 px e chega ao máximo a 8 px. O teto é 0,14 (−17,1 dB), cerca de −47 dBFS RMS. Junto ao lago, a correnteza fica em zero.

Camadas abaixo de 1% são zeradas: o gerador correspondente fica parado e não sintetiza nada. A troca entre rio e lago (por exemplo, do córrego para o brejo) usa a mesma rampa de 0,8/s. Ao afastar-se, entrar na oficina ou sair da cena, o som desaparece suavemente e o gerador para (na oficina, em até oito quadros a 60 Hz). O volume de ambiente controla pássaros e água; passos são efeitos sonoros independentes desse volume. **Efeitos sonoros** desliga os três.

A integração fica em `AudioManager.follow_environment(self)`, chamado uma vez no `_ready` da exploração e herdado pela Clareira. Não altera o movimento nem os arquivos dos cenários. As amostras originais de oito segundos estão em [pássaros](docs/previews/audio/passaros.wav), [passos: grama, terra e madeira](docs/previews/audio/passos-grama-terra-madeira.wav), [rio: aproximação e afastamento](docs/previews/audio/rio-aproximando.wav) e [rio × lago](docs/previews/audio/agua-rio-vs-lago.wav) (4 s na margem do rio e 4 s junto ao lago, nos ganhos reais do jogo). Regenerar sem abrir janela/player: `godot --headless --path . -s res://tests/test_audio.gd -- --nature-samples-only`.

O temporal da Missão 2 usa trovão procedural original sincronizado 0,3 s após o clarão; o aviso distante tem atraso de 0,6 s. `AudioManager.play_thunder(intensity, distance)` aceita valores de 0 a 1 e usa o volume do ambiente/Som geral. O cache de três variações próximas/distantes é preparado em uma thread, com duas vozes limitadas e sem síntese no disparo; Esc cancela pendências e aplica fade de 150 ms. A descoberta do cano mantém seu efeito de vazamento. Para regenerar somente a amostra de trovão durante os testes de áudio: `godot --headless --path . -s res://tests/test_audio.gd -- --thunder-sample` (com `ECOCITY_TEST_MODE=1`).
