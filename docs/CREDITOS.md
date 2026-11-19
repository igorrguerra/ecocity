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

`AudioManager` permanece ativo durante a pausa. Dois players alternam com crossfade linear de 1,2 s; pedidos repetidos da faixa atual não reiniciam a reprodução. Pedidos durante um fade são consolidados no alvo mais recente e atendidos ao concluir o fade, sem interromper um player ainda audível. A troca entre os arranjos da vila usa a posição do player de saída. Diálogos e modais da clareira reduzem o bus Music em 6 dB, com rampa de 0,25 s. Cutscenes mantêm a música da cena e usam os mesmos métodos de diálogo.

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
