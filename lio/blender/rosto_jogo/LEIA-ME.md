# Rosto do Lio no jogo, tirado do modelo do Blender

`rosto_jogo.py <base.glb> <saida.glb>` põe a cabeça nova num GLB do Lio que já tem esqueleto e animações. Só precisa do numpy (o Python do Blender serve).

- **LioCabeca** (142 mil triângulos): a cabeça inteira, sem corte, com cor e relevo em 4096x2400 (`assets/characters/lio/rosto/`).
- **LioOlho** e **LioCornea**: globo com a íris do Blender e o brilho molhado por cima.
- **LioPelo** (384 mil) e **LioPeloPerto** (535 mil): 60 mil fios escolhidos entre os 206 mil do Blender, com a câmera a menos de 1,35 m. Dali em diante entra **LioPeloLonge** (`cabelo_longe.res`, 145 mil): 13 mil fitas largas, feitas por `fontes/cabelo_longe.py` e `fontes/faz_cabelo.gd`. Refaça se o cabelo mudar.
- **LioAmarra**: a tira do coque.
- **Piscada**: LioCabeca e **LioCilios** levam duas formas, `piscar_meio` e `piscar` (`piscar.npz`, a mesma piscada da cutscene, feita por `fontes/piscar_jogo.py`). `scripts/player/piscada.gd` as toca sozinho, de 2 a 6 segundos.
- **Qualidade Baixa** (modo leve): texturas `_leve.png` de 1024 pontos, com poros e rugas pintados na cor (`fontes/leve.py`), um de cada quatro fios, mais grosso, e a malha da cabeça simplificada pelo Godot.
- No jogo, `scripts/player/rosto_novo.gd` veste as peças com `pele_lio`, `olho_lio`, `cornea_lio` e `fios_lio`.

`fontes/` guarda como tudo foi feito: uv2.py e coze.py (texturas), olhos.py, tira.py → volume.py → fios_jogo.py (fios) e monta.py (junta e abre no estúdio). Partem de `Lio_cutscene_v6b.blend`.
