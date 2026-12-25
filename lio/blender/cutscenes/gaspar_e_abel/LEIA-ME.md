# Cutscene de Gaspar e Abel, plano 4 "A mão desce" (5 s, 120 quadros)

Precisa de `bpy` (ou Blender 5.2+), numpy, OpenEXR e opencv. `DADOS=` aponta para a pasta com `base_lio.npz` e as texturas (`hessian_230_1k_cor.jpg`, `old_stone_wall_2k_cor.jpg`, `forest_ground_04_1k_cor.jpg`).

1. `python sim.py 0 sim0.npz` e `python sim.py 1 sim1.npz`: atuação e pano de Gaspar e de Abel (cerca de 10 min cada). Já prontos em `lio/cutscenes/gaspar_e_abel_24-12/scripts/` da pasta do projeto.
2. `python cena.py sim=<pasta>/ quadros=1-120 res=1440x640 am=20 trama=0 pula=1 saida=cru`: render em Cycles, no processador. Falta a opção de placa de vídeo (OptiX), como no `final.py` da lenha.
3. `python acaba.py cru pronto`: névoa, fumaça de Abel, brilho e cor.

Os scripts têm `/tmp/w/s` no caminho de importação; trocar ao mudar de máquina. `trama=0` tira a textura de tecido que fazia anéis no capuz.
