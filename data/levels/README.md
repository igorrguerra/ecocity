# Formato das fases (`faseN.json`)

| Campo | Tipo | O que é |
|---|---|---|
| `id` | int | Número da fase |
| `titulo` | string | Nome mostrado no HUD |
| `sistema` | `lixo` \| `energia` \| `agua` \| `transporte` | Define cor e padrão de linha |
| `objetivo` | `caminho_minimo` \| `arvore_minima` | Rotas (F1, F4) usam Dijkstra; redes (F2, F3) usam árvore geradora mínima (Prim) |
| `objetivo_texto` | string | Texto do objetivo no canto da tela |
| `raiz` | id do nó | Centro de reciclagem, usina, estação ou centro comercial |
| `orcamento` | int | Recursos disponíveis |
| `estrelas` | `{"3": x, "2": y}` | Limite de custo do jogador ÷ custo ideal para 3 e 2 estrelas |
| `nos[]` | `{id, tipo, x, y, capacidade?}` | `tipo`: bairro, reciclagem, usina, estacao_agua, hospital, escola, parque, comercial |
| `arestas[]` | `{a, b, custo, bloqueada?}` | Ligações possíveis; `bloqueada` = área de preservação / rua interditada |
| `eventos[]` | `{apos_ligacoes, tipo, no}` | Fila de eventos (ainda não implementada) |

Posições em pixels numa tela de 1280×720.
