# Lio novo (modelo detalhado, 23/12)

Scripts que geram o Lio das cenas (`Lio_cutscene_v6.blend`, 360 MB, fora do repositório: está na pasta do projeto, em `lio/lio_blender_23-12/`).

- `peca.py <peça>` monta cada parte da roupa; `junta.py` junta tudo; `testa_v6.py` pinta a testa; `rosto_v6.py` acerta a luz do rosto, a pele e o cabelo.
- Montar a v6b a partir da v5, sem baixar o arquivo grande (uns 30 s, só com o Blender 5.2): `blender -b --python rosto_v6.py -- Lio_cutscene_v5.blend Lio_cutscene_v6b.blend`. Usa as texturas `pele_*_v6*.png` e `bracos_v6.npz` desta pasta. A v6b é a v6 aprovada (23/12) com as costas do cabelo corrigidas: rabo do coque caído e mechas por cima da divisão. Rosto, frente do cabelo e barba são idênticos.
- `vistas.py` renderiza o Lio de qualquer lado (usa a placa de vídeo).
- `anima.py` confere a roupa em cada animação; `confere5.py` confere o arquivo final.

O esqueleto e as 89 animações são os mesmos do `lio.glb`. A versão do jogo sai deste modelo e não substitui o `lio.glb` até o Guilherme aprovar.
