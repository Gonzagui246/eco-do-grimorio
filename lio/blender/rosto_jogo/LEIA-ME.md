# Rosto do Lio no jogo, tirado do modelo do Blender

`rosto_jogo.py <base.glb> <saida.glb>` põe a cabeça nova num GLB do Lio que já tem esqueleto e animações. Só precisa do numpy (o Python do Blender serve).

- **LioCabeca** (142 mil triângulos): a cabeça inteira, sem corte, com cor e relevo em 4096x2400 (`assets/characters/lio/rosto/`).
- **LioOlho** e **LioCornea**: globo com a íris do Blender e o brilho molhado por cima.
- **LioPelo** (387 mil) e **LioPeloPerto** (535 mil): 60 mil fios escolhidos entre os 206 mil do Blender. O segundo só aparece com a câmera a menos de 3,2 m e some no modo leve.
- **LioAmarra**: a tira do coque.
- No jogo, `scripts/player/rosto_novo.gd` veste as peças com `pele_lio`, `olho_lio`, `cornea_lio` e `fios_lio`.

`fontes/` guarda como tudo foi feito: uv2.py e coze.py (texturas), olhos.py, tira.py → volume.py → fios_jogo.py (fios) e monta.py (junta e abre no estúdio). Partem de `Lio_cutscene_v6b.blend`.
