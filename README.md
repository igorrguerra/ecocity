# EcoCity

Jogo educacional de estratégia (Godot 4 · GDScript · PC/Windows). O jogador transforma VerdeVale em uma cidade sustentável resolvendo problemas de grafos: menor caminho (Dijkstra) e árvore geradora mínima (Prim).

Equipe: Igor Romero Guerra, João Gabriel Leite Borges, Pedro Maia Araujo Costa e Vinni Lorenzo Gomes.

## Como rodar

1. Instale o **Godot 4.5+** (versão padrão, não a .NET): https://godotengine.org/download
2. No Godot: **Importar** → selecione o `project.godot` desta pasta → **F5** para jogar.

Na Fase 1 (protótipo): clique em um nó e depois em outro para ligar; **Ctrl+Z** desfaz; **Enter** verifica a solução; **Esc** volta ao menu.

## Testes

```bash
tools/run_tests.sh          # ou: GODOT=/caminho/do/godot tools/run_tests.sh
```

## Estrutura

```
project.godot
scenes/            cenas (.tscn)
scripts/core/      grafo, Dijkstra/Prim, loader de fases, pontuação
scripts/autoload/  GameState (progresso e save)
scripts/level/     lógica e desenho da fase
scripts/ui/        menus e HUD
data/levels/       fases em JSON (formato em data/levels/README.md)
assets/            art/, audio/, fonts/
tests/             testes headless
docs/              GDD, narrativa, storyboard e plano de tarefas
```

## Exportar para Windows

Ao criar o preset de exportação Windows, em **Resources → Filters to export non-resource files**, coloque `data/*.json` para as fases irem junto no executável.
