# Lio — A Verdade Esquecida

Projeto Godot 4.8 do jogo novo. O antigo (Eco do Grimório) continua em `godot/`, sem mudanças.

| Para | Use |
| --- | --- |
| Jogar | `jogar_lio.bat` (vídeo integrado: `jogar_lio.bat leve`) |
| Conferir se tudo funciona | `testar_lio.bat` |
| Refazer o personagem | `construir_lio.bat` (só animações: `--so-animacao`) |

## Onde ajustar sem programar

- Velocidade, peso e giro do Lio: `resources/player/movimento_lio.tres`
- Enquadramento da câmera: `resources/camera/` (`exploracao`, `foco`, `agachado`)
- Sensibilidade e limites da câmera: nó `CameraPivot` em `scenes/player/Player.tscn`

## Blender → Godot

`blender/lio.py` monta tudo: `lio_modelo.py` (corpo), `lio_roupas.py`, `lio_pelos.py`, `lio_textura.py` (texturas PBR), `lio_animacao.py`.
`blender/cajado.py` gera o cajado. A saída vai para `assets/characters/lio/`. O `lio.blend` fica em `blender/` para abrir e editar à mão.

O corpo parte da malha do MakeHuman, cujos recursos gráficos são CC0 (domínio público). Rosto, roupas, cabelo, cajado, texturas e animações são próprios.
`prepara_base.py` só é necessário para mudar o corpo ou o rosto.

## Etapas (docs/LIO_DIRECAO_TECNICA.md)

1. Personagem e movimentação: feita, aguardando avaliação do Guilherme
2. Câmera: feita, aguardando avaliação do Guilherme
3. Combate físico: próxima
