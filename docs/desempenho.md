# Medição de renderização

Comparação local em 11/11/2026: Apple M2, macOS, Godot 4.7.2, OpenGL Compatibility, janela lógica de 1280×720, VSync desligado e FPS sem limite durante o benchmark. O teste percorre a mesma oscilação horizontal na vila, aquece cada cena, descarta os 31 quadros iniciais e mede 209 quadros após o desenho.

| Versão | Tempo médio de quadro | Percentil 95 |
| --- | ---: | ---: |
| Antes, commit `d52833f` | 4,09 ms | 4,91 ms |
| Cenário estático e personagens separados | 2,33 ms | 3,32 ms |

Nessa execução, a média caiu aproximadamente **43%**. Uma execução anterior mediu 5,17 → 2,10 ms. A variação entre execuções é esperada; o teste mede esta cena nesta máquina, sem representar todos os dispositivos nem todas as situações do jogo. O benchmark não fornece uma meta universal de FPS.

## O que mudou

- Antes, o movimento redesenhava árvores, placas, bancos e personagens em um único `Node2D`, reordenando toda a lista a cada quadro.
- Agora, cada objeto estático mantém seus comandos de desenho no Godot; a profundidade usa a posição dos pés em `z_index`.
- O jogador altera a transformação ao andar e redesenha apenas ao trocar quadro, direção ou equipamento.
- As opções de interação são reconstruídas somente quando a missão muda.
- Marcadores são atualizados por mudanças de estado. O teste automático verifica que 600 quadros parado não provocam novos redesenhos do personagem.
- Os efeitos de coleta, a entrega e a simulação da água têm duração limitada. Não há redraw contínuo do cenário para animá-los.

## Repetir

Requer uma sessão gráfica e o histórico Git com o commit anterior:

```sh
GODOT=/caminho/do/Godot tools/benchmark_rendering.sh
```

O comando cria um script temporário com a versão anterior, executa a comparação e remove esse script. O resultado em JSON fica em `/tmp/ecocity-render-benchmark.json`. As duas cenas da comparação usam `persist_progress = false`.

Os testes de lógica e de acesso aos objetivos rodam com:

```sh
GODOT=/caminho/do/Godot tools/run_tests.sh
```
