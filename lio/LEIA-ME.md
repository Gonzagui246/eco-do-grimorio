# Lio — A Verdade Esquecida

Projeto Godot 4.8 do jogo novo. O antigo (Eco do Grimório) continua em `godot/`, sem mudanças.

| Para | Use |
| --- | --- |
| Jogar | `jogar_lio.bat` (vídeo integrado: `jogar_lio.bat leve`) |
| Conferir se tudo funciona | `testar_lio.bat` |
| Refazer a casa | `construir_casa.bat` (baixa as texturas na primeira vez) |
| Refazer o personagem | `construir_lio.bat` (só animações: `--so-animacao`) |

## Onde ajustar sem programar

- Velocidade, peso e giro do Lio: `resources/player/movimento_lio.tres`
- Enquadramento da câmera: `resources/camera/` (`casa`, `exploracao`, `foco`, `agachado`)
- Força do fogo, das velas, da lua e da luz rebatida: nó `CasaLio` em `scenes/environments/CasaLio.tscn`
- Sensibilidade e limites da câmera: nó `CameraPivot` em `scenes/player/Player.tscn`

## Blender → Godot

`blender/lio.py` monta tudo: `lio_modelo.py` (corpo), `lio_roupas.py`, `lio_pelos.py`, `lio_textura.py` (texturas PBR), `lio_animacao.py`.
`blender/cajado.py` gera o cajado. A saída vai para `assets/characters/lio/`. O `lio.blend` fica em `blender/` para abrir e editar à mão.

O corpo parte da malha do MakeHuman, cujos recursos gráficos são CC0 (domínio público). Rosto, roupas, cabelo, cajado, texturas e animações são próprios.
`prepara_base.py` só é necessário para mudar o corpo ou o rosto.

## Casa do Lio

`blender/casa/casa.py` monta a casa seguindo as duas artes em `contexto/referencias/`; `exporta.py` calcula a luz rebatida (guardada na cor dos vértices) e grava `assets/environments/casa/`.
`scripts/environments/casa_lio.gd` põe materiais, luzes, chamas, floresta e colisões. O pátio antigo (`PatioTeste.tscn`) ficou só para o teste automático.

Texturas e objetos escaneados: [Poly Haven](https://polyhaven.com), CC0 (domínio público, sem obrigação de crédito). Lista em `blender/casa/baixa_polyhaven.py`.

## Etapas (docs/LIO_DIRECAO_TECNICA.md)

1. Personagem e movimentação: movimentação pronta; o modelo do Lio será trocado por um gerado da arte
2. Câmera: feita, aguardando avaliação do Guilherme na casa
3. Combate físico: depois da aprovação do visual
6. Cenário: casa do Lio adiantada a pedido do Guilherme, aguardando avaliação
