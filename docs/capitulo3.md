# Capítulo 3 · A Grande Chuva (encerramento)

Documento de design do último capítulo de EcoCity. Ele fecha a campanha: o jogador defende VerdeVale de um temporal usando o que aprendeu nos Capítulos 1 e 2. Depois da tempestade vêm a festa, o resumo da jornada, o epílogo e os créditos.

## História

Alguns dias depois da recuperação da clareira, o rádio do prefeito Carlos chama a Lia: a Defesa Civil avisou que um temporal vai fazer o rio da vila transbordar ainda hoje. O que o jogador construiu está em risco:

- a **passagem** sobre o rio (Cap. 1);
- o **ecoponto**, onde ficaram os tambores de óleo retirados da clareira (Cap. 2). Se a água alcançar os tambores, o óleo volta ao rio;
- as **casas** e a **encosta** do morro, por onde desce a enxurrada;
- os **moradores**: Tiago, Dona Cida e Seu Bento.

A Lia coordena a defesa. Cada desafio repete uma habilidade que o jogador já usou, com um pouco mais de dificuldade, e conversa com uma escolha anterior.

| Desafio | Habilidade reaproveitada | Ligação com os capítulos anteriores |
| --- | --- | --- |
| 1. Alerta e abrigo | Planejar caminhos num grafo (painel da passagem) | Os caminhos da vila do Cap. 1 |
| 2. Ecoponto em perigo | Recolher e levar materiais (mochila, resíduos) | Os tambores de óleo do Cap. 2 |
| 3. Drenagem com a natureza | Montar rede numa grade e testar a água (irrigação) | A irrigação do Cap. 2, ao contrário: agora a água precisa ir embora |
| 4. Encosta e raízes | Plantar (cavar, plantar, regar) | As espécies da clareira, cada uma na cova do seu solo |
| 5. Clímax na ponte | Martelar tábuas (oficina) | A passagem resistente sem cortar a mata |

## Cenário

A cena é nova (`scenes/storm.tscn`, `scripts/exploration/storm_chapter.gd`, que herda de `exploration.gd` como `restoration.gd`). O mundo (`scripts/exploration/storm_world.gd`) **herda de `VillageWorld`**: casas, ruas, árvores, rio orgânico, ruínas e ponte vêm da vila de sempre, inclusive as melhorias que outros trabalhos fizerem nela. A chuva fica por cima:

- céu escuro com luz fria (`set_world_tint`), chuva da `RainLayer` com poças nas trilhas;
- rio cheio e agitado: correnteza mais rápida e uma faixa de água rasa nas margens que sobe em etapas (`flood_level` 0 → 1). Ela é só visual e nunca bloqueia caminhos;
- elementos do capítulo, desenhados por código no estilo do jogo, com sombra de contato: tambores e plataforma do ecoponto, sacos de areia, covas na encosta, bandeirinhas da festa e arco-íris.

A intensidade da chuva cresce a cada desafio (imagem e som: `AudioManager.set_weather("rain"/"storm", intensidade)`). Na ponte vira tempestade com trovões e, no final, `clear` com luz dourada. Os trovões usam `AudioManager.play_thunder(intensidade, distância)` quando existir; senão, `set_weather(..., thunder = true)`. A música da vila toca no arranjo calmo e abafado durante a chuva. Na festa entra a música do menu (Pelican Breeze), e os pássaros voltam só quando a chuva acaba.

## Fluxo

```
Abertura (cutscene) → 1 Abrigo → 2 Ecoponto → 3 Drenagem → 4 Encosta → 5 Ponte (cutscene + reparo)
→ Final (cutscene: arco-íris e festa) → Discurso da Lia → Resumo da jornada → Epílogo → Créditos → FIM
→ exploração livre com a vila no estado final
```

O progresso é salvo a cada passo (`GameState.storm_progress`), como no Cap. 2. Ao carregar, as ações são repetidas pela lógica (`StormTask.restore`), então valores adulterados não liberam etapas. Esc pula qualquer cena sem perder o progresso, e a pausa funciona o tempo todo. Nenhum desafio trava: errar só pede outra tentativa e pesa na nota.

### Abertura

Cartela "Capítulo 3 · A Grande Chuva". A câmera passa pela vila enquanto o céu escurece e a chuva começa. Carlos avisa pelo rádio, e a Lia divide o trabalho: "Primeiro as pessoas, depois o óleo, depois a água e a terra."

### Desafio 1 · Alerta e abrigo (grafo)

No mural da Associação, que vira o abrigo, o jogador abre o **Mapa das rotas seguras**. É um mapa de pergaminho com oito pontos da vila ligados por trilhas, cada uma com o tempo de caminhada em minutos. A cada rodada o rio sobe e mais trilhas alagam (azuis, com ondinhas). O jogador clica nas trilhas para traçar o caminho do morador até o abrigo e aperta **Guiar**. Um marcador anda pelo caminho e mostra onde ele falha.

Regras: o caminho precisa ser contínuo do morador até o abrigo, não pode usar trilha alagada e precisa caber no tempo antes da água. Cada morador tem uma condição:

| Rodada | Morador | Tempo | Condição | Solução de referência |
| --- | --- | --- | --- | --- |
| 1 | Seu Bento, no píer (o mais perto do rio vai primeiro) | 7 min | — | Píer → Margem → Trilha → Escadaria → Abrigo (7) |
| 2 | Dona Cida, na horta | 8 min | Não sobe escadas (joelho) | Horta → Trilha → Praça → Abrigo (8) |
| 3 | Tiago, na praça | 8 min | Passa na oficina para buscar os sacos de areia no carrinho | Praça → Oficina → Trilha → Escadaria → Abrigo (8) |

Armadilhas: na rodada 2, o caminho mais curto usa a escadaria; na 3, o mais curto não passa pela oficina. As trilhas alagadas só aumentam (a água não baixa entre rodadas).

### Desafio 2 · Ecoponto em perigo (transporte)

O desafio acontece no mundo, na margem perto do ecoponto. Há **sete tambores** em três faixas de distância do rio. Seis têm tampa vermelha (óleo usado) e um tem tampa branca (vazio e lavado). O jogador recolhe tambores (gesto de pegar) no **carrinho de mão**, que leva **dois**, empurra o carrinho até a **plataforma elevada** e descarrega. Cada viagem descarregada é uma **maré**: depois da viagem 1 a água cobre a faixa 1, depois da 2 a faixa 2 e depois da 3 a faixa 3. O tempo só passa com as viagens, sem cronômetro.

**Carrinho e pose de empurrar** (`scripts/exploration/push_cart.gd`): o carrinho de mão é pixel-art por código, com caçamba de metal, borda dobrada, amassado, ferrugem e brilho da chuva, armação e dois cabos de madeira, pés de apoio e roda com pneu, aro e raios que giram com a distância percorrida. Tem três vistas (perfil espelhado para direita/esquerda e diagonais, frente e costas) e sempre vai à frente do jogador; subindo, fica atrás dele na tela. Os tambores carregados aparecem deitados na caçamba (o de tampa branca diferente), que se inclina um pouco com o peso, e a roda espirra água nas poças. Enquanto está com o carrinho, o jogador usa a pose de EMPURRAR: o tronco de um quadro com os braços à frente (`bench_2` de perfil, `pickup_0` de frente/costas) sobre as pernas do ciclo de caminhada, 1 px inclinado para a frente e com passos mais curtos e lentos. As mãos ficam nos cabos (ponto `ACTION_HANDS` do quadro). Parado, o carrinho descansa nos pés. Para carregar ou descarregar, ele solta os cabos e faz o gesto de pegar com o carrinho estacionado, depois volta a segurá-los.

Solução: em cada viagem levar os dois tambores de óleo **mais perto da água** e deixar o vazio para trás (faixa 1, depois 2, depois 3). Tambor de óleo alcançado pela água é puxado pelo Carlos com uma corda (sem travar), mas conta como erro na nota. Levar o tambor vazio ocupa uma vaga do carrinho e faz outro tambor ficar para trás.

### Desafio 3 · Drenagem com a natureza (grade)

No painel do rio, o mesmo do Cap. 1, a Lia abre o **mapa da enxurrada**: uma grade de 8 × 6 do morro até a rua das casas, com o brejo à direita. A água entra por duas nascentes no alto. Regras:

- a enxurrada **desce** uma casa por passo;
- **saco de areia** e **pedra** seguram a água, que escorre para o lado do brejo (→). Se esse lado estiver fechado, ela vai para o outro;
- uma **vala** leva a água pelo caminho cavado (prefere descer, depois ir para o brejo). Onde a vala acaba, a água volta a descer;
- **jardim de chuva** e **brejo** bebem a água;
- **raízes** (árvores) não deixam cavar nem ocupar a casa: a mata fica. A água passa por elas;
- a água que chega a uma **casa** ou à **rua** (borda de baixo) reprova o teste.

Peças: 3 valas, 2 sacos de areia, 1 jardim de chuva. **Testar água** anima as duas enxurradas e não gasta nada; **Instalar** só fica liberado depois de um teste aprovado. **Dica** realça a solução de referência.

```
y0  .  S  .  .  S  .  .  .        S nascente   P pedra   R raízes
y1  .  .  .  R  .  .  .  .        C casa       L brejo
y2  .  P  .  .  .  R  .  .
y3  .  .  .  P  .  P  .  L
y4  R  .  .  .  .  R  .  L
y5  .  C  C  .  C  C  .  L
```

Solução de referência: jardim de chuva em (2,3), saco de areia em (4,3) e vala em (6,3). A nascente da esquerda bate na pedra, escorre para a direita e cai no jardim. A da direita bate no saco, escorre por cima das raízes, bate na pedra, desce em (6,2) e a vala a leva ao brejo. Há outras redes válidas: qualquer combinação que leve as duas enxurradas a um jardim ou ao brejo é aprovada. A de referência usa uma peça de cada tipo e é a que o botão Dica mostra.

### Desafio 4 · Encosta e raízes (plantio)

A encosta do morro, entre a Casa da praça e a oficina, está rachando. Há **quatro covas** marcadas. Cada cova já vem com a muda certa para o seu solo, mostrada no topo da janela com a arte da espécie e uma frase curta (ex.: "Muda de embaúba — pioneira, cobre a terra nua depressa"). O minijogo de plantio dos Caps. 1 e 2 (`planting_minigame.gd`) começa direto em 1 Cavar → 2 Plantar → 3 Aguar, sem o passo de escolher a planta. Na Missão 2 a escolha continua existindo. Esc guarda o que já foi feito.

| Cova | Descrição | Espécie |
| --- | --- | --- |
| 1 | Pé do barranco, onde a água empoça | Ingá (raízes fortes, gosta de umidade) |
| 2 | Topo seco, no sol forte | Ipê-amarelo (raiz funda, aguenta seca) |
| 3 | Pedras soltas no meio do barranco | Aroeira (raízes que agarram as pedras) |
| 4 | Cicatriz de terra nua, onde já desmoronou | Embaúba (pioneira, cobre o chão depressa) |

A encosta não tem erro de espécie nem penalidade na nota; saves antigos que guardavam escolhas continuam válidos. Depois das quatro covas, uma cena curta mostra as raízes das mudas descendo pela terra e as rachaduras fechando.

### Desafio 5 · Clímax na ponte

Cena: a tempestade chega ao máximo, com trovões, e a cheia sobe até a passagem. A câmera mostra a mata da margem, que o jogador não cortou no Cap. 1: as raízes já estão lá desde o início, quase todas sob a terra (numa camada estática). Só aparecem as raízes de apoio curtas e arredondadas na base dos troncos, que afundam na grama em 8–14 px sob musgo e capim, e um emaranhado baixo de raízes finas e curvas na face do barranco, nas cores da terra, entre pedrinhas, musgo e capim. Nada atravessa a grama. Com mata, o barranco fica firme e verde por cima; sem mata, a terra fica exposta. A única animação é a água barrenta subindo devagar pelo barranco, com espuma e detritos, batendo nas raízes sem levar a terra; num trecho sem mata, ao sul da ponte, um pouco de terra escorrega para a água. O nível sobe sem voltar até o pico e depois estabiliza um pouco mais baixo. A ponte resistente (R3) **aguenta**. Lia: "Se tivéssemos aberto o atalho pela mata, esse barranco já teria descido."

Último reparo, debaixo de chuva: duas tábuas se soltaram. No minijogo da ponte, um martelo balança sobre a tábua e o jogador aperta E/clique quando ele está sobre o prego (faixa dourada). São **quatro pregos**. Errar só faz a tábua tremer e pede outra martelada.

## Encerramento

1. **A chuva passa** (`set_weather("clear")`): luz quente e dourada. A cheia recua até o leito normal (sempre baixando), deixando a margem molhada, com pocinhas e galhos que somem em cerca de um minuto. Surge um **arco-íris** ancorado no mundo, sobre o rio a leste: faixas finas e aditivas com alfa máximo de 0,24, desenhadas atrás de personagens, props e placas e com reflexo no rio. Na exploração livre ele some devagar em 90 s. A cheia é desenhada linha a linha a partir do contorno do rio (`WaterShape`), com bordas irregulares, nunca como um retângulo, e num save concluído não aparece nada dela.
2. **Festa de VerdeVale** na praça: bandeirinhas, música de celebração e pássaros voando. Estão todos lá: Lia, Carlos, Tiago, Dona Cida, Seu Bento e o jogador.
3. **Discurso da Lia**, que retoma as escolhas: a passagem sem derrubar a mata, o óleo contido, a clareira irrigada, os moradores protegidos, quantos moradores o jogador ajudou e a Saúde da vila em X%.
4. **Resumo da jornada**: os três capítulos com suas estrelas (o Cap. 1 é concluído sem cortar árvores, então vale três; o Cap. 2 usa a nota dele; o Cap. 3, a nota abaixo) e a Saúde de VerdeVale final.
5. **Epílogo**: três cartelas com os lugares recuperados (Vila do Ipê com a passagem, Clareira das Águas limpa, VerdeVale depois da chuva) e uma frase cada. Se a Saúde não estiver em 100%, a última cartela convida a ajudar os moradores que faltam, porque ainda dá para chegar lá.
6. **Créditos rolando**: jogo, arte, música (Cozy Farm Music de Bramble & Byte; Pelican Breeze de Agavius, CC0), fonte Outfit (SIL OFL) e equipe. Depois, **"FIM — Obrigado por jogar"**.
7. O jogo volta à **exploração livre** com céu limpo, pássaros e bandeirinhas. Os moradores voltam aos seus lugares e as tarefas que faltam continuam disponíveis. No menu, o Capítulo 3 aparece concluído, com selo e estrelas, e a linha do Continuar mostra "Jogo concluído".

### Nota do Capítulo 3

Começa com três estrelas. Cada item abaixo tira uma, com mínimo de uma:

- mais de 1 rota reprovada no abrigo;
- algum tambor de óleo alcançado pela água;
- mais de 3 testes da drenagem;
- mais de 3 marteladas erradas na ponte.

## Saúde de VerdeVale

Quatro conquistas novas, uma por indicador. Os valores antigos foram rebalanceados para a soma continuar em 100%, com cada indicador valendo até 25:

| Conquista | Quando | Pontos |
| --- | --- | --- |
| Madeira da vila reaproveitada | Cap. 1 | +5 Resíduos |
| Passagem reaberta sem cortar árvores | Cap. 1 | +5 Mata, +5 Comunidade |
| Primeiro ipê plantado | Cap. 1 | +5 Mata |
| Fonte da poluição descoberta | Cap. 2 | +5 Água |
| Vazamento de óleo contido | Cap. 2 | +5 Água |
| Resíduos da clareira separados | Cap. 2 | +10 Resíduos |
| Clareira irrigada e replantada | Cap. 2 | +5 Mata, +5 Água |
| **Moradores em segurança** | Cap. 3, desafio 1 | +5 Comunidade |
| **Ecoponto protegido** | Cap. 3, desafio 2 | +5 Resíduos |
| **Enxurrada desviada** | Cap. 3, desafio 3 | +5 Água |
| **Encosta firme** | Cap. 3, desafio 4 | +5 Mata |
| Latas levadas à reciclagem | Tiago | +5 Resíduos, +5 Comunidade |
| Muda na horta comunitária | Dona Cida | +5 Mata, +5 Comunidade |
| Peixes de volta ao rio | Seu Bento | +5 Água, +5 Comunidade |

A história leva a vila a **70%** (Cap. 1: 20, Cap. 2: 30, Cap. 3: 20). Os três moradores somam 30%, e os 100% continuam exigindo todos eles. Saves anteriores recebem as conquistas que a história já garante.

## Integração

- `GameState`: `storm_completed` e `storm_progress` no save, com compatibilidade com saves antigos. `enter_chapter(3)` só funciona depois do Cap. 2, e Continuar leva ao Cap. 3.
- Menu: terceiro capítulo em `CHAPTERS`, prévia própria (vila na chuva; concluída, vila em festa). A janela Capítulos usa prévias compactas para caber três cartões.
- Conclusão do Cap. 2: a tela final ganha **Seguir para o Capítulo 3**.
- HUD, seta de objetivo, marcadores, mapa (M), diário (J), dicas (H), pausa e painel da Saúde (V) funcionam em todas as etapas.

## Duração estimada

Abertura 1 min · Abrigo 4–5 min · Ecoponto 3–4 min · Drenagem 4–6 min · Encosta 3–4 min · Ponte 2 min · Final, epílogo e créditos 3–4 min. **Total: 20–26 min.**
