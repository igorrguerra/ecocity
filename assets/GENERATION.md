# Assets do tutorial

Gerados com a ferramenta integrada `image_gen` (skill imagegen). Os originais foram copiados para este diretório e são carregados localmente pelo jogo.

## praca-tutorial.png

Prompt final:

> Use case: stylized-concept. Asset type: background for EcoCity 2D top-down tutorial game. Create a polished hand-painted cozy Brazilian urban neighborhood park seen directly from above, landscape 1536x1024 composition. A broad empty warm sand-colored plaza in the middle, grass around the edges, round lush trees confined to corners, small colorful neighborhood houses along the far top edge, subtle paths. Soft sage greens, warm cream, terracotta, sunny afternoon, charming indie game art. The central 75 percent must be open unobstructed playable ground so game objects and characters can be drawn over it. No people, no trash, no bins, no text, no lettering, no UI, no watermark. Flat orthographic overhead camera, no perspective horizon.

## jardineiro.png

PNG com canal alfa, entregue como arte adicional de apoio. O jogo Godot mantém o jogador como planejador da cidade, conforme a narrativa; esse personagem não aparece na fase.

Prompt final:

> Use case: stylized-concept. Asset type: transparent character sprite for EcoCity top-down 2D educational game. Single friendly young adult Brazilian community gardener, short dark curly hair, warm medium brown skin, sage green shirt, dark trousers, tan shoes and a small ochre backpack. Full body, standing neutral, facing camera with slight overhead view suitable for a top-down game. Hand-painted cozy indie game illustration with simple readable shapes, clean edges and soft shading, matches warm sunny neighborhood park art. Character centered, entire body visible, large in frame, no floor, no environment, no shadow outside character, no text, no extra objects, no sheet or multiple views. Genuine transparent background.

O cenário é usado no menu e no mapa Godot. Os bairros e ruas são desenhos procedurais no Godot, sem arquivos externos; a Lia usa o retrato original do projeto. O personagem é uma pose estática, não uma spritesheet de caminhada.


# Retratos dos moradores

Gerados no Higgsfield com GPT Image 2.6 (qualidade alta, 1024 × 1024, fundo transparente). Referências: `lia_feliz.png` e `carlos_feliz.png` para o traço e o sprite do próprio morador (quadro parado de frente, ampliado) para identidade e figurino.

Prompt base:

> Character dialogue portrait in exactly the same illustration style as reference images 1 and 2: clean cartoon vector art, bold dark brown outlines, flat cel shading with soft highlights, bust framing from the chest up, same scale and camera as references, fully transparent background, no text.

Personagens acrescentados ao prompt:

- `bento_preocupado.png` / `bento_feliz.png`: Seu Bento, pescador idoso, pele morena, cabelo curto e bigode grisalhos, chapéu de palha, camisa xadrez verde. Preocupado com a mão erguida / sorriso largo com polegar para cima.
- `tiago_feliz.png`: Tiago, menino de uns 10 anos, pele morena, cabelo preto, boné verde, camiseta amarela, segurando uma lata amassada como troféu.
- `cida_feliz.png`: Dona Cida, senhora negra da horta comunitária, cabelo grisalho em rabo de cavalo, lenço laranja-avermelhado de bolinhas brancas, avental lilás sobre blusa creme, segurando folhas verdes.

### Retratos sem chapéu (30/11/2026)

Os moradores deixaram de usar chapéu nos sprites (`tools/npc_hair.py`), então os retratos foram editados no Higgsfield com GPT Image 2.6 (qualidade alta, 1k, fundo transparente), usando cada retrato anterior como única referência (`image_references`) e o prompt "Edit the reference image. Keep EVERYTHING identical: … Only change: remove the … completely. In its place draw …":

- `bento_feliz.png` / `bento_preocupado.png`: sem o chapéu de palha; cabelo branco bem curto (raspado) no alto e atrás, testa à mostra.
- `tiago_feliz.png`: sem o boné verde; cabelo preto cacheado e curto.
- `cida_feliz.png`: sem o lenço de bolinhas; cabelo grisalho ondulado puxado para trás (sem coque no alto), com o mesmo rabo de cavalo baixo.
