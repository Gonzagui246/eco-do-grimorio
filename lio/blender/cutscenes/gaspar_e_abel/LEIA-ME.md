# Cutscene de Gaspar e Abel

Roteiro (13 planos, 106 s, mudo): https://claude.ai/artifact/WT9x9rfChgBi8N2wk2QKLH. Ok do Guilherme em 24/12.
Visual aprovado em 25/12 pela prova do plano 4: `prova_a_mao_desce.mp4`, em `lio/cutscenes/gaspar_e_abel_24-12/` da pasta do projeto. **Manter esta cara em todos os planos.**

## Rodar

Python 3.13 com `pip install bpy==5.3.1 numpy OpenEXR opencv-python-headless` (não precisa do Blender aberto). A pasta `dados/` (115 MB: corpo, 3 texturas e o pano já simulado) está em `scripts/dados/` da pasta do projeto; pôr ao lado dos scripts.

1. `python sim.py 0 dados/sim0.npz` e `python sim.py 1 dados/sim1.npz`: só se a atuação mudar. Cerca de 10 min cada, no processador.
2. `python cena.py gpu=1 quadros=1-120 res=1920x854 am=48 pula=1`: render. `pula=1` continua de onde parou. A opção `gpu=1` (OptiX) foi escrita na nuvem e **ainda não foi testada numa placa**: rodar um quadro, ver se a linha `placa` lista a GTX 1660 e medir o tempo.
3. `python acaba.py cru pronto`: névoa, fumaça de Abel, brilho, cor e grão.
4. `ffmpeg -framerate 24 -i pronto/p_%04d.png -c:v libx264 -crf 15 -pix_fmt yuv420p saida.mp4`

Medido na nuvem, sem placa: 48 s por quadro em 1440x640 com 20 amostras, 3,5 GB de memória.

## O que foi aprendido

- **Dia à esquerda, Noite à direita**, em céu, chão, névoa e luz. Gaspar ocre, Abel roxo-escuro.
- A luz de Gaspar são anéis finos em volta de um núcleo, com faíscas que sobem. A sombra de Abel são fios escuros e fumaça que escorre; a fumaça é pintada no `acaba.py` (volume no Cycles ficou claro e caro).
- `trama=0`: a textura de tecido fazia anéis no capuz.
- A capa colide com a túnica (`gente.py`); sem isso ela rasga no ombro.
- A névoa também é do `acaba.py`, pela distância. As distâncias `6.2` e `J_DIST` (5,4 m) valem para esta câmera; ajustar em cada plano.
- Dois rostos diferentes saem do mesmo corpo (`cena.py`, trecho "traços de cada um").

## Falta

| Plano | Segundos | Reaproveita | Peças novas |
| --- | --- | --- | --- |
| 1 vale partido | 8 | céu, chão, serra | duas multidões ao longe (silhuetas instanciadas) |
| 2 porta | 6 | porta e casa do jogo | um homem de costas, a tranca |
| 3 frente a frente | 9 | tudo | andar até o lugar e erguer a mão |
| 4 a mão desce | 8 | pronto em 5 s | esticar a atuação para 192 quadros |
| 5 o cajado | 9 | tudo | cajado (`assets/characters/lio/cajado.glb`), quatro mãos |
| 6 cinco luzes | 8 | vale, porta | cinco luzes, janelas que acendem |
| 7 o tio | 9 | os dois | sala com três cadeiras, Inês (`base_menino.npz` como ponto de partida) |
| 8 o aprendiz | 9 | Abel, magia | rapaz deitado, luz que sai do peito |
| 9 quem viu | 6 | os dois, sala | sombra maior que Abel |
| 10 presentes | 8 | fumaça | cinco caixas, carroça, só mãos |
| 11 a pergunta | 13 | roda, os dois, cajado | os dois grisalhos |
| 12 a rachadura | 7 | cajado, mãos | linha que corre pela madeira |
| 13 cada um para um lado | 6 | roda | câmera de cima, andar, noite que cobre |

Ordem sugerida: 4, 3, 5, 11, 12 e 13 (mesmo cenário), depois 1 e 6, depois 2, 7, 8, 9 e 10. Antes do render final, uma prévia pequena do vídeo inteiro para ele aprovar o ritmo. Texto sem nomes na Parte 1: os rostos ficam de perfil, contra a luz ou virados.
