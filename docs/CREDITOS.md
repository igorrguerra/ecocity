# Créditos musicais

- **Cozy Farm Music by Bramble & Byte (itch.io: aquumgifts) — demo gratuita**. Spring Morning, Spring Morning Calm e Firefly Night. Origem: [aquumgifts no itch.io](https://aquumgifts.itch.io/). Usadas como trilha integrada ao jogo, conforme a licença em [LICENSE-cozy-farm-music.txt](../assets/audio/music/LICENSE-cozy-farm-music.txt); não redistribuir como pacote de assets.
- **Pelican Breeze — An Evening at the Bar, por Agavius (CC0)**. Origem: [Agavius no itch.io](https://agavius.itch.io/). A gravação foi convertida em OGG Vorbis e editada para repetição contínua no menu.

## Integração e duração

| Arquivo em `assets/audio/music/` | Duração | Uso |
| --- | ---: | --- |
| `menu_evening_at_the_bar.ogg` | 141,000 s | Menu principal |
| `vila_spring_morning.ogg` | 55,384626 s | Vila do Ipê e fase antiga |
| `vila_spring_morning_calm.ogg` | 55,384626 s | Diálogos e modais da vila |
| `clareira_firefly_night.ogg` | 54,857143 s | Clareira das Águas |

As três faixas Cozy preservam os loops seamless originais. Todos os arquivos `.ogg.import` têm `loop=true` e `loop_offset=0`. O layout padrão cria Master e Music, sem mudar o volume dos efeitos existentes.

O WAV de Pelican Breeze tinha 157,950023 s, incluindo cerca de 0,897 s de silêncio final detectado abaixo de −45 dB. Foi instalado FFmpeg 9.0.2 por winget e convertido para Vorbis, qualidade 6, estéreo 44,1 kHz. O WAV não integra o repositório. Para evitar retorno abrupto ou silêncio, o arquivo final contém o trecho original 8–145 s seguido de uma mistura linear de quatro segundos entre 145–149 s e 4–8 s. A mistura termina na posição 8 s, onde o arquivo recomeça; não há fade para silêncio. Isso resolve a emenda no asset, sem um terceiro player ou timer dependente de frames.

Após decodificar o OGG final em PCM float, a diferença máxima entre a última e a primeira amostra foi 0,002985 (escala ±1), contra 0,368963 de diferença máxima entre amostras adjacentes dentro da faixa. O RMS do primeiro e do último segundo foi −28,50 e −27,82 dBFS, respectivamente; ambas as pontas contêm sinal.

Filtro usado no FFmpeg, seguido de `-map '[out]' -c:a libvorbis -q:a 6`:

```text
[0:a]asplit=3[m][t][h];[m]atrim=start=8:end=145,asetpts=PTS-STARTPTS[mid];[t]atrim=start=145:end=149,asetpts=PTS-STARTPTS[tail];[h]atrim=start=4:end=8,asetpts=PTS-STARTPTS[head];[tail][head]acrossfade=d=4:c1=tri:c2=tri[seam];[mid][seam]concat=n=2:v=0:a=1[out]
```

## Comportamento

`AudioManager` permanece ativo durante a pausa. Nenhuma música começa, para ou troca com corte seco: três players vivem no autoload (sobrevivem à troca de cena, mesmo quando a cena antiga é liberada no mesmo quadro) e cada um tem uma rampa de ganho própria (`scripts/autoload/music_fade.gd`), avançada no `_process`, sem Tweens. Faixas diferentes trocam com crossfade equal-power de 2,5 s (potência total constante); a primeira música entra do silêncio em 2 s, com curva suave (sin²); a vila e seu arranjo calmo trocam em 1,5 s, sincronizados e com soma de ganhos 1. Pedidos repetidos da faixa atual não reiniciam a reprodução; pedidos rápidos e opostos apenas invertem as rampas. `stop_music()` sai em fade de 2 s. Diálogos e modais da clareira reduzem o bus Music em 6 dB em 1 s; o efeito da chuva na música (passa-baixa e redução) desliza no máximo 6 dB/s e ln(Hz) 3/s, mesmo quando o clima muda na hora. Volume e o interruptor da música nas Opções usam rampa de 0,3 s. A emenda dos quatro loops foi conferida decodificando fim e início (2ª diferença na emenda dentro da faixa normal da própria música, sem buraco), então nenhum crossfade circular foi necessário.

Volume e estado ligada/desligada ficam em `user://settings.cfg`, seção `audio`, separados do save da campanha. O volume inicial é 70%. As opções da pausa e do menu principal usam o mesmo controle; na pausa, esquerda/direita ajustam o slider focado em passos de 5%, e Q/E continuam trocando abas.

## Validação

Godot 4.7.2, Windows, driver Dummy nos testes headless. Executar:

```sh
export GODOT="/caminho/para/Godot_v4.7.2-stable_win64_console.exe"
bash tools/run_tests.sh
"$GODOT" --headless --path . -s res://tests/test_audio.gd
"$GODOT" --path . -s res://tests/capture_audio_options.gd
```

Os dez grupos existentes e o grupo adicional de áudio terminaram com `0 falha(s)`, também após rebase sobre a master `8c04bce` (animações dos personagens). O grupo de áudio verifica mapeamento das quatro cenas, streams em loop, sobreposição dos players, ausência de reinício, sincronização da versão calma, pedidos rápidos, redução de 6 dB, restauração, pausa real da SceneTree, persistência, bus e controles de volume dos dois menus. Usa um arquivo temporário próprio e não grava nas preferências reais.

Saída resumida da execução:

```text
OK — 0 falha(s)
TUTORIAL: 0 falha(s)
INTERFACE E SAVE: 0 falha(s)
EXPLORAÇÃO: 0 falha(s)
ASSETS DOS PERSONAGENS: 0 falha(s)
COLISÕES E PROFUNDIDADE: 0 falha(s)
FASE 2: 0 falha(s)
CAMPANHA: 0 falha(s)
AÇÕES DE CAMPO: 0 falha(s)
ÁGUA: 0 falha(s)
ÁUDIO: 0 falha(s)
```

O gerenciador para os players e solta seus streams em `_exit_tree`. Apenas no encerramento headless, aguarda 100 ms para a thread de mixagem Dummy consumir os pedidos de parada antes de o servidor ser destruído; isso evita os avisos de referências Ogg pendentes observados sem essa janela. Não há espera adicional durante o jogo ou no encerramento gráfico.

A captura de OpenGL Compatibility em 1280×720 está em [opcoes-audio.png](previews/pausa/opcoes-audio.png). A continuidade do loop foi construída por edição e validada estruturalmente; não houve avaliação auditiva humana nesta entrega.

## Chuva procedural original

A ambiência de chuva foi criada em código para EcoCity, sem arquivos de terceiros, downloads ou novas obrigações de atribuição. `scripts/autoload/rain_audio.gd` gera continuamente ruído estéreo com bandas filtradas (aproximação de rosa e marrom), respingos ruidosos e pingos graves ocasionais. A intensidade do vento varia aleatoriamente a cada 9–23 segundos, com interpolação lenta; eventos e posições estéreo não se repetem em um loop. Trovão distante é opcional, sem ataque abrupto, com envelope de seis segundos e intervalo de 35–95 segundos.

O gerador usa 16 kHz e pede 1,0 s de buffer; o ring buffer do Godot arredonda a capacidade para até 16384 frames estéreo (aproximadamente 128 KiB), com um bloco temporário de tamanho limitado e quatro vozes de gotas fixas. O player e seu `_process` param quando não chove, quando Efeitos sonoros estão desligados ou quando o volume do ambiente está em zero. O primeiro bloco tem ataque de 40 ms; a entrada/saída do clima usa ganho gradual. A amostra [chuva-amostra.wav](previews/audio/chuva-amostra.wav) tem oito segundos, estéreo PCM16 a 16 kHz, cerca de 500 KiB, com fade nas bordas; foi produzida pelo mesmo sintetizador, com seed fixa apenas para essa demonstração.

`AudioManager.set_weather` expõe intensidade, duração da transição, filtro da música, atenuação e trovões para cenas futuras, incluindo a Fase 3 inteira sob chuva. Os parâmetros padrão de chuva longa são moderados (3600 Hz, −4 dB na intensidade máxima). A cutscene da Missão 2 usa 1200 Hz e −8 dB; o arranjo calmo é usado quando disponível. O filtro é desabilitado ao terminar a chuva. A API e exemplos estão na seção Áudio do README.

Validação adicional em `tests/test_audio.gd`: chuva ativa o gerador e filtro/arranjo calmo; tempo limpo desativa processamento; mudo interrompe síntese e a retomada mantém o clima; volume de ambiente persiste; consumo simulado verifica a reposição do buffer; 12,8 segundos sintetizados em blocos mantêm quatro vozes fixas e amostras sem clipping; `set_rain(false)`, pular a cutscene real do temporal e sair da cena restauram música/ambiente. O teste inclui medição de custo por tempo de síntese em um núcleo, sem incluir a mixagem nativa do Godot; o valor é uma estimativa local, não um orçamento garantido em outros dispositivos.

Execução completa sobre a master `a829617`: os onze grupos de `tools/run_tests.sh` terminaram com `0 falha(s)`, sem erros ou avisos, no Godot 4.7.2 headless/Dummy. A síntese de 12,8 s levou 124,4 ms nesta máquina (aproximadamente 0,97% de um núcleo; incluindo a inspeção das amostras pelo teste); não houve underrun no trecho de reprodução contínua. Quando desligada ou muda, a chuva não produz amostras e o player fica parado. O WAV tem 512044 bytes e foi incluído no commit.

Revisão integrada à master `1ac9f11`: os onze grupos passaram novamente com `0 falha(s)`, sem erros ou avisos. O volume de ambiente agora faz parte da seção Áudio do OptionsPanel único, com slider e navegação por teclado nos dois menus. As regressões cobrem intensidade residual de `0.000001` chegando exatamente a zero, preservação do cutoff/duck ao sair da cena, travada de 600 ms sem underrun e ausência de crossfade ao ligar/desligar chuva no mesmo quadro. O buffer maior não altera o fade de ganho aplicado ao player; a memória permanece limitada. A inspeção visual em 1280×720 confirmou os controles dentro das duas janelas.

## Isolamento dos testes concorrentes

Os resultados antigos de underrun eram observações de uma execução real, dependentes da carga da máquina; não constituíam uma garantia para execuções paralelas. Agora o teste injeta um consumidor com o contrato `get_frames_available`/`push_buffer` no mesmo método de preenchimento usado em jogo. O consumidor avança em frames simulados, verifica reposição exata, ausência de geração quando cheio, consumo irregular e uma pausa de preenchimento equivalente a 600 ms. Um controle negativo consome além da capacidade para provar que o simulador detecta falta de dados. Nenhuma dessas asserções depende do relógio ou da thread do driver; o caminho real continua exercitado pelos demais testes de reprodução.

`TestStorage` reconhece scripts em `tests/` ou `ECOCITY_TEST_MODE=1` antes do primeiro carregamento dos autoloads. AudioManager e GameState usam caminhos com PID e microssegundos exclusivos; AudioManager impede que um teste redirecione seu caminho ao arquivo real. Os antigos nomes fixos compartilhados entre execuções foram removidos dos testes de áudio e interface. Os arquivos temporários são removidos no encerramento normal, inclusive quando o teste retorna falha. As preferências reais existentes não são redefinidas nem restauradas a partir de suposições.

Validação sobre a master `3b2dd29`, inteiramente headless/Dummy:

| Execução | Resultado |
| --- | --- |
| `test_audio.gd`, repetições sequenciais 1, 2, 3, 4, 5, 6, 7, 8, 9 e 10 | Cada uma: `ÁUDIO: 0 falha(s)`, exit 0 |
| `tools/run_tests.sh`, instância paralela 1 | 12 grupos com `0 falha(s)`, exit 0 |
| `tools/run_tests.sh`, instância paralela 2 | 12 grupos com `0 falha(s)`, exit 0 |

As duas suítes executaram simultaneamente, também sobrepostas às primeiras repetições do áudio. A master inclui o grupo Oficina, portanto o runner atual tem doze grupos. Nenhum log apresentou erro ou aviso; após o encerramento não restaram arquivos `test_settings_<pid>_<ticks>.cfg` nem `test_save_<pid>_<ticks>.json`. Uma comparação SHA-256 feita fora dos testes confirmou que o `settings.cfg` real permaneceu inalterado. Nenhuma janela ou captura gráfica foi aberta nessa validação.

## Natureza e passos procedurais originais

Pássaros, passos e correnteza foram sintetizados em código para EcoCity, sem downloads, gravações ou assets de terceiros. `nature_synth.gd` produz PCM estéreo de 16 kHz com envelopes suaves: quatro padrões de pássaros combinam seno, harmônico discreto, glissando e vibrato; passos combinam ruído filtrado/crocante e ressonância de madeira, com variantes de grama, terra, madeira, areia e água rasa. Na chuva, grama, terra e areia têm versões molhadas (`wet_grass`, `mud`, `wet_sand`: ruído com passa-baixa mais forte e um chapinhado curto), e as poças têm um splash próprio (`puddle`), tudo sintetizado no mesmo código. Os harmônicos dos pássaros ficam abaixo do limite de Nyquist. Não foram adicionados passos da Lia.

`environment_audio.gd` acompanha a cena por referência fraca e usa o relógio da animação para dois contatos por ciclo. Os passos têm quatro variantes por superfície, sintetizadas sob demanda e cacheadas (máximo 36 amostras: nove superfícies secas e molhadas), mais variação de pitch e ganho; dois players alternam sem cortar a cauda do passo anterior. Os cantos usam um pool de 12 amostras (quatro espécies × três variantes, cerca de 750 KiB de PCM), preparado progressivamente após acompanhar a exploração: no máximo uma amostra por quadro durante a espera inicial. O pool persiste entre cenas; tocar só escolhe uma amostra diferente da anterior e sorteia pitch e pan no bus Birds, enviado para Ambience, sem sintetizar novamente. Chuva, noite, oficina e ausência de exploração suspendem os pássaros. A frequência, a variedade de espécies e o volume dos cantos seguem `birdsong_level()` do mundo (Saúde de VerdeVale; recuperação na Clareira).

`river_audio.gd` reutiliza o buffer limitado de um segundo da chuva, com síntese própria: bandas de ruído colorido/grave, modulação lenta e borbulhas de frequência descendente. Distância e pan usam as linhas da máscara WaterShape real, consultadas a 10 Hz. A camada da Clareira é 35% mais baixa; `pollution_at` torna a água poluída mais abafada e borbulhante. Ao entrar na oficina, o ganho cai a 8 unidades/s (até 125 ms, ou oito quadros a 60 Hz), mantendo a borda suave. Volume e pan variam suavemente; fora de alcance, dentro da oficina ou com volume/mudo desligado, o player e a geração param. O filtro de brilho acompanha a proximidade no buffer, com até cerca de um segundo de suavização/latência; o ganho é aplicado diretamente ao player.

Medição local headless no Godot 4.7.2: oito segundos de rio sintetizados em 83,52 ms (~1,04% de um núcleo durante síntese contínua), 8,46 ms por síntese de canto sem codificação PCM e 1,25 ms por variante de passo antes do cache. Com o pool, o disparo completo mediu 0,0033–0,0054 ms por canto em lotes de 100 disparos headless, contra cerca de 11 ms de síntese e codificação por evento antes desta correção; o custo de preparação permanece, mas limitado aos primeiros 12 quadros elegíveis. Esses números não incluem a mixagem nativa, codificação PCM dos sons curtos ou o restante do jogo; são estimativas, não garantias para outros dispositivos. Inativos, os geradores não produzem frames. As consultas espaciais não redesenham nem modificam os cenários.

As três amostras em `docs/previews/audio/` têm oito segundos e 512044 bytes cada: `passaros.wav`, `passos-grama-terra-madeira.wav` e `rio-aproximando.wav`. O preview de pássaros está mais alto que o ganho sutil usado no jogo para facilitar a audição isolada. Os arquivos foram gravados em headless e não foram abertos em players; não houve avaliação auditiva humana nesta entrega.

Validação sobre a master `e3ca855`: `tools/run_tests.sh` concluiu todos os 13 grupos (incluindo HUD E SETA) com `0 falha(s)` e exit 0. O grupo ÁUDIO passou também em cinco repetições sequenciais, todas com exit 0 e sem erros ou avisos. Os testes novos cobrem dia/noite/chuva/interior/menu, os dois contatos do ciclo e maior frequência ao correr, bloqueios por diálogo/ação/cutscene, superfícies e deques, ganho/pan/brilho da água, poluição, mudo, volume do ambiente, cache limitado e desligamento da geração fora de alcance. A suíte completa emitiu um aviso de foco no teste `modal_focus_checks` (`tests/test_exploration.gd:286`, que tenta forçar foco no botão do HUD); nenhuma asserção falhou e não houve erro de áudio. Toda a validação foi headless, sem abrir janelas, imagens ou players.

Polimento do pool, após rebase sobre a master que contém `8b8e3b4` (base local `2aeaa42`): os 13 grupos passaram com `0 falha(s)` e exit 0; cinco repetições isoladas de ÁUDIO também passaram, sem erros ou avisos. Os novos testes verificam preparação de no máximo um canto por quadro, limite de 12 streams, reutilização em 100 disparos com pan variável e sem repetição imediata, roteamento para Ambience e desligamento do rio em oito quadros na oficina. A suíte completa ainda registrou erros do renderizador Dummy em `chapter_preview.gd:107` (`texture_2d_get`, parâmetro nulo) e o aviso de foco em `test_exploration.gd:286`, ambos fora do áudio; nenhuma asserção falhou. Validação exclusivamente headless, sem abrir janelas ou reproduzir amostras.

## Água corrente × água parada

Relato: perto do lago da Clareira (com o píer de Seu Bento) tocava um "barulho alto de água". **Causa confirmada:** `environment_audio.gd` procurava a água mais próxima em todas as `WaterShape` do mundo (rio da vila, córrego, brejo e lago). Para qualquer uma delas, tocava a mesma correnteza de `river_audio.gd`, com ganho máximo de 0,65 junto à margem (≈ −22,6 dBFS RMS antes do bus Ambience). O valor `flow` de cada linha, que o shader já usava, era ignorado.

Correção:

- `nearest_water` agora calcula o `flow` local: a média das linhas próximas, ponderada por 1/(d+12)³. Com ele, separa dois ganhos: correnteza = curva longa × flow, e água parada = curva curta × (1 − flow).
- Um segundo gerador, `still_water_audio.gd`, faz a água parada. Ele reutiliza o buffer limitado da chuva e soa como marolinha grave (~200 Hz) com envelope lento e bolhas raras.
- Os dois geradores param quando a camada correspondente fica abaixo de 1%.
- O timbre de `river_audio.gd` ficou mais limpo: passa-baixa de dois polos (750–1300 Hz conforme o brilho), remoção do rumor abaixo de ~40 Hz, ondulação lenta e gotejos agudos discretos a cada 0,6–2,4 s. Saíram o termo de ruído branco e o rumor marrom forte.

| Camada | Antes | Depois | Alcance |
| --- | --- | --- | --- |
| Rio da vila, margem | 0,65 → ≈ −22,6 dBFS RMS | 0,18 (−14,9 dB) → ≈ −34,6 dBFS RMS (−12 dB) | 200 → 24 px (antes 350 → 24 px) |
| Córrego da Clareira | ×0,65 → ≈ −26,3 dBFS | ×0,65 → ≈ −38,3 dBFS | igual ao rio |
| Lago / brejo | correnteza ≈ −26,3 dBFS | correnteza 0; marolinha 0,14 (−17,1 dB) → ≈ −47 dBFS RMS | 120 → 8 px |

Os valores são medidos antes do bus Ambience. Com o volume de ambiente padrão (0,7), soma-se −3,1 dB. As trilhas musicais medem −14,3 dBFS RMS (FFmpeg `volumedetect`), então a correnteza fica uns 20 dB abaixo da música. Pássaros, passos, chuva e música não mudaram.

A amostra [agua-rio-vs-lago.wav](previews/audio/agua-rio-vs-lago.wav) (8 s, 512044 bytes) tem 4 s de rio na margem e 4 s junto ao lago, nos ganhos reais dos players, com troca cruzada de 0,5 s. A amostra `rio-aproximando.wav` foi regravada com o novo timbre e o novo teto. As duas foram gravadas em headless, sem abrir players, e não houve avaliação auditiva humana.

Testes novos em `tests/test_audio.gd`:

- teto e nível da correnteza na margem (entre −40 e −32 dBFS RMS);
- timbre sem energia aguda larga;
- curva de distância;
- `flow` zero no lago, com correnteza em zero e gerador parado perto dele;
- marolinha abaixo de −38 dBFS e pelo menos 8 dB abaixo do rio;
- troca córrego → brejo gradual (no máximo 0,8/s), cruzando as camadas;
- `flow` 0,5 dividindo as camadas;
- nenhum gerador ativo longe da água.

### Trovões procedurais

Síntese original do EcoCity, sem gravações ou downloads externos: ruído marrom filtrado (110/340 Hz), rajadas graves, estalo próximo e cauda de 5,4 s com estéreo discreto e limitação suave. Três variações próximas/distantes são preparadas em background e compartilhadas pelas cutscenes e pela chuva aleatória. Amostra: `docs/previews/audio/trovao-perto-longe.wav` (12 s, estéreo, 16 kHz; perto e depois longe).

Validação dos trovões (Godot 4.7.2, somente headless): 14 grupos com `0 falha(s)` e três execuções finais de áudio sem erros. Cache completo das seis versões: 462,90–609,14 ms em background; 100 disparos completos medidos: 0,0079–0,0112 ms por disparo, sem alterar o cache. A amostra de 12 s tem pico próximo de 0,43991 e distante de 0,21048 (escala máxima 1); foi gravada e analisada numericamente, sem reprodução. A suíte geral conserva avisos preexistentes de foco da interface, fora do áudio.
