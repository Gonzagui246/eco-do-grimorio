# Roupa do Lio no jogo, tirada do modelo do Blender

`roupa_jogo.py <base.glb> <saida.glb>` troca a roupa num GLB do Lio que já tem esqueleto e animações. Só precisa do numpy (o Python do Blender serve). Rode depois do `rosto_jogo.py`, ou em qualquer GLB já pronto.

| Peça | O que é | Triângulos |
|---|---|---|
| **LioCachecol** | capuz, túnica, saia, mangas curtas e galões bordados | 125 mil |
| **LioTecido** | camisa, calça, forro, faixas do braço e bolsa de linho | 130 mil |
| **LioCouro** | cintos, bolsas, botas e frasco | 67 mil |
| **LioTraje** | cordas trançadas, cordões, argolas e fivelas, sem textura: cor por ponto e fibras no sombreador | 61 mil |
| **LioFiapos** | franjas das barras, borlas e costuras, em fitas que viram para a câmera | 131 mil |
| **LioFiaposPerto** | penugem do pano; só aparece a menos de 2 m e some no modo leve | 128 mil |

- As malhas saem direto das peças do Blender, com os mesmos pesos de osso, simplificadas sem mover os pontos que ficam. A calça já vem encolhida por baixo da saia.
- `assets/characters/lio/roupa/`: três folhas de 4096 (cor e relevo) e 2048 (`mapa`: sombra dos cantos, aspereza, metal, brilho). A trama do tecido **não** está nas folhas: `tramas.png` tem os cinco tecidos do Blender (Poly Haven, CC0) e o sombreador repete a trama por cima, no tamanho certo.
- **Qualidade Baixa** (modo leve): folhas `_leve.png` de 1024, sem a trama por cima, um de cada três fios, mais grosso.
- No jogo, `scripts/player/roupa_nova.gd` veste as peças com `roupa_lio`, `corda_lio` e `fiapo_lio`.

- **Saia**: `scripts/player/saia_colide.gd` faz o pano cair, deitar na coxa e abrir com a passada. Ele não usa as animações gravadas dos ossos `Saia*`, que viravam a frente para cima. Para conferir sem abrir o jogo: `testes/PosesSaia.tscn` grava os movimentos e `fontes/mede_saia.py` diz quanto da perna fura o pano. Se a saia mudar de forma, meça de novo a tabela `PANO`.
- **Sombra**: as peças do Lio têm 1 milhão de triângulos, e cada luz perto dele os desenhava de novo. `scripts/player/sombra_do_lio.gd` põe no lugar um corpo simples (`roupa/sombra_lio.res`, 33 mil triângulos, no máximo 2 mm fora da forma), que a tela não mostra; as peças voltam a fazer a própria sombra com a câmera a menos de 1,4 m.

Como refazer, a partir de `Lio_cutscene_v6b.blend` (pasta de trabalho à parte, com o `bpy` ou o Blender 5.2, scipy, Pillow e meshoptimizer):

1. `extrai.py <modelo> .` → `malha.py` (malhas leves e lugar nas folhas) → `fiapos.py` (fitas e cordas) → `tramas.py tex tramas.png`.
2. `coze.py <modelo> . LioCachecol 4096 cor,normal`, o mesmo com `LioTecido`, e `LioCouro 4096 cor,normal,rm`; `coze_ao.py <modelo> . 2048 32`.
3. `monta.py LioCachecol`, `monta.py LioTecido`, `monta.py LioCouro`, `monta.py malhas` e `monta.py instala <pasta das texturas>`; copie `saida/roupa.npz` para cá.
4. `sombra.py <lio pronto.glb> sombra.npz` e `godot --headless --path lio -s res://blender/roupa_jogo/fontes/faz_sombra.gd -- <caminho>/sombra.npz` refazem o corpo da sombra, sempre que uma peça mudar de forma.
