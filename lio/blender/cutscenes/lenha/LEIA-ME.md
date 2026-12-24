# Cutscene da lenha (5 s, 120 quadros, 24 qps)

O Lio detalhado (`Lio_cutscene_v6b.blend`, feito pelo kit em `../../lio_novo`) corta lenha na frente da casa. Tudo roda no Blender 5.2 ou mais novo, sem instalar nada.

1. **Renderizar** (na placa de vídeo; `pula=1` continua de onde parou):
   `blender -b --python final.py -- lio=<Lio_cutscene_v6b.blend> cen=cenario_lenha.blend repo=<pasta lio do jogo> saida=<pasta cru> quadros=1-120 res=1920x854 am=64 sub=1 gpu=1 pula=1 persiste=1`
2. **Finalizar** (névoa, bafo, poeira, cor e grão):
   `blender -b --python finaliza.py -- pasta=<pasta cru> destino=<pasta pronto> quadros=1-120`
3. **Vídeo**: `blender -b --python video.py -- quadros=<pasta pronto> video=lenha.mp4`

- `acao.py` e `acao.npz`: atuação do Lio e do machado (golpe no quadro 40).
- `cenario.py` faz `cenario_lenha.blend`: casa, quintal, pilha, cepo e abetos do Poly Haven (CC0). Só precisa rodar de novo se o cenário mudar.
- Testes: `quadros=28,100 res=960x427 am=32`. Com `grupos=1`, cada luz sai numa imagem separada e `mix=Ceu:1,Chave:1.2,...` no `finaliza.py` testa outra mistura sem renderizar de novo.
- `piscar.py` faz `piscar.npz` a partir do Lio detalhado: a pálpebra de cima desce girando em volta do olho, com os cílios. O `final.py` fecha os olhos no baque e pisca uma vez no rosto de perto (`PISCA`).
