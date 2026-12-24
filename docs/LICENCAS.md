# O que o jogo usa de terceiros

Uma linha por peça, no mesmo commit em que ela entra. Só entra o que pode ser vendido junto com o jogo. Na dúvida sobre a licença, não use.

| Peça | Onde está | Autor e origem | Licença | Data |
| --- | --- | --- | --- | --- |
| Texturas e objetos escaneados | `lio/assets/environments/` | [Poly Haven](https://polyhaven.com), lista em `lio/blender/casa/baixa_polyhaven.py` | CC0 | 21/12/2026 |
| Malha-base do corpo | `lio/assets/characters/` | [MakeHuman](http://www.makehumancommunity.org) | CC0 | 21/12/2026 |
| Animações de andar, correr, esquivar e cair | `lio/blender/dados/movimentos/` | [Mesh2Motion](https://github.com/Mesh2Motion/mesh2motion-app) | CC0 | 22/12/2026 |
| Golpes e conjurações do Lio (corpo) | `lio/blender/dados/movimentos/cmu.npz` | [Acervo de captura da Carnegie Mellon](http://mocap.cs.cmu.edu), em BVH por B. Hahne, pelo espelho [cmu-mocap](https://github.com/una-dinosauria/cmu-mocap). Pedem o crédito: "The data used in this project was obtained from mocap.cs.cmu.edu. The database was created with funding from NSF EIA-0196217." | Livre para pesquisa e uso comercial, sem restrição | 23/12/2026 |
| Fonte EB Garamond | `lio/assets/fontes/` | ver o arquivo de licença na pasta | OFL | 21/12/2026 |
| Fonte La Belle Aurore | `lio/assets/fontes/` | Kimberly Geswein, Google Fonts | OFL | 22/12/2026 |
| Fonte Homemade Apple | `lio/assets/fontes/` | Font Diner, Google Fonts | Apache 2.0 | 22/12/2026 |
| Fonte Rock Salt (letra do forjador) | `lio/assets/fontes/` | Sideshow, Google Fonts | Apache 2.0 | 23/12/2026 |
| Fonte Schoolbell (letra da menina) | `lio/assets/fontes/` | Font Diner, Google Fonts | Apache 2.0 | 23/12/2026 |
| Fios do cabelo, da barba, do bigode e das sobrancelhas do Lio | `lio/blender/dados/pelos_mpfb.npz`, dentro de `lio.glb` | [MPFB 2 / MakeHuman Community](https://static.makehumancommunity.org/mpfb.html), pacote de cabelos do editor ("haireditor") | CC0 | 23/12/2026 |
| Corpo do senhor (formas de idade e magreza) | `lio/blender/dados/base_senhor.npz`, dentro de `senhor.glb` | [MPFB 2 / MakeHuman Community](https://static.makehumancommunity.org/mpfb.html), arquivos .target | CC0 | 23/12/2026 |
| Posições dos dedos do Lio (segurar o cajado, punho, mão solta, gestos) | `lio/blender/dados/maos.npz`, dentro de `lio.glb` | [Handcraft](https://github.com/kevintngo/handcraft), © 2026 Kevin Ngo | MIT. **O aviso tem de ir nos créditos do jogo**; texto em `docs/licencas/handcraft_MIT.txt` | 23/12/2026 |
| Couro das botas, tiras e cinto do Lio | `lio/blender/texturas/Couro2_*` | [Poly Haven](https://polyhaven.com/a/brown_leather), "Brown Leather" | CC0 | 23/12/2026 |

## Ferramentas (não vão dentro do jogo)

| Ferramenta | Para quê | Licença |
| --- | --- | --- |
| Godot 4.8 | motor | MIT |
| Blender 5.2 | modelos, animação, luz e cenas em vídeo | GPL (o que se cria nele é seu) |
| FFmpeg | juntar vídeo | GPL (só o programa) |
| [MPFB 2.0.18](https://extensions.blender.org/add-ons/mpfb/) | corpo humano do MakeHuman no Blender; daqui só saem as malhas e os fios, que são CC0. Baixado em `D:\Jogo Mago\Ferramentas\mpfb`, sem instalar no Blender | programa GPLv3; peças e resultado CC0 |
| [mesh-2-hair](https://github.com/vibegameengine/mesh-2-hair) | não usado: só serviria se a cabeça viesse de uma imagem (Tripo e parecidos) | MIT |
| [stable-diffusion.cpp](https://github.com/leejet/stable-diffusion.cpp), com [FLUX.2 klein 4B](https://huggingface.co/black-forest-labs/FLUX.2-klein-4B), [Qwen3 4B](https://huggingface.co/unsloth/Qwen3-4B-GGUF) e [FLUX.2 small decoder](https://huggingface.co/black-forest-labs/FLUX.2-small-decoder) | rodam neste PC, sem internet: desenham as vistas de frente, perfil e costas do Lio a partir das imagens de referência, para servir de textura e de comparação. Pasta `D:\Jogo Mago\Ferramentas\imagem_local` (uns 5 GB) | MIT e Apache 2.0 |
