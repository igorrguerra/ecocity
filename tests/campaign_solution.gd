extends RefCounted
## Solução de custo mínimo (28 trechos) da rede da fase 2, verificada por solver exato.
const IRRIGATION := [Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 3), Vector2i(0, 4), Vector2i(0, 5), Vector2i(1, 0), Vector2i(1, 5), Vector2i(2, 0), Vector2i(2, 5), Vector2i(3, 0), Vector2i(3, 5), Vector2i(4, 0), Vector2i(4, 5), Vector2i(5, 0), Vector2i(5, 1), Vector2i(5, 2), Vector2i(5, 5), Vector2i(6, 1), Vector2i(6, 4), Vector2i(6, 5), Vector2i(7, 0), Vector2i(7, 1), Vector2i(7, 4)]
## Armadilha: a rota mais barata (22) liga tudo, mas sem pressão nos canteiros distantes.
const CHEAPEST_WEAK := [Vector2i(0, 3), Vector2i(0, 4), Vector2i(0, 5), Vector2i(1, 5), Vector2i(2, 5), Vector2i(3, 5), Vector2i(4, 5), Vector2i(5, 1), Vector2i(5, 2), Vector2i(5, 5), Vector2i(6, 1), Vector2i(6, 4), Vector2i(6, 5), Vector2i(7, 0), Vector2i(7, 1), Vector2i(7, 2), Vector2i(7, 3), Vector2i(7, 4)]
## Busca binária: meio do córrego, depois acima. Duas tiras cercam o cano.
const SAMPLES := [3, 1]
