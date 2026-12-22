# Ferramentas e peças abertas para o Lio

Pesquisa de 22/12/2026. Regra: o que entra no jogo precisa de licença que permita vender (ver `CLAUDE.md`). Antes de fazer algo do zero, procure aqui e na internet; achou coisa nova, acrescente uma linha.

## Já vêm prontas no PC de casa

`ferramentas/agentes/preparar_pc.ps1` baixa tudo para `D:\Jogo Mago\Ferramentas`.

| Nome | Para quê | Licença | Observação |
| --- | --- | --- | --- |
| [Godot 4.8](https://godotengine.org) | motor do jogo | MIT | tem rastros 3D nativos (Trail3D) e texture streaming |
| [Blender](https://www.blender.org) | modelos, luz, animação | GPL (só o programa) | o que você cria nele é seu |
| [EffectCraft 0.26](https://github.com/storytold/effectcraft) | finalizar cutscenes, como o After Effects | MIT/Apache | `effectcraft-cli` roda os `.jsx` sem janela |
| [FFmpeg 9.1](https://github.com/GyanD/codexffmpeg) | juntar vídeo e som | GPL (só o programa) | não vai dentro do jogo |
| [OpenCode 1.19.6](https://github.com/anomalyco/opencode) | faz modelos gratuitos trabalharem nas tarefas da fila | MIT | os modelos gratuitos têm limite e mudam com o tempo |
| [Material Maker 1.8](https://github.com/RodZill4/material-maker) | texturas próprias | MIT | |
| [Terrain3D 1.1](https://github.com/TokisanGames/Terrain3D) | terreno de regiões grandes | MIT | abriu no Godot 4.8 em 22/12 |
| [LimboAI 1.9](https://github.com/limbonaut/limboai) | comportamento de inimigos e chefes | MIT | abriu no Godot 4.8 em 22/12 |
| [ProtonScatter](https://github.com/HungryProton/scatter) | espalhar vegetação e pedras | MIT | abriu no Godot 4.8 em 22/12 |
| [Phantom Camera 0.9.4](https://github.com/ramokz/phantom-camera) | câmera de cutscene ao vivo | MIT | abriu no Godot 4.8 em 22/12 |
| [Mesh2Motion](https://github.com/Mesh2Motion/mesh2motion-app) | alternativa livre ao Mixamo | programa MIT, animações CC0 | humano, raposa, dragão, pássaro; também roda no [navegador](https://app.mesh2motion.org) |
| [Texturas de partículas](https://github.com/RPicster/Godot-particle-and-vfx-textures) | fumaça, faísca, brilho | CC0 | |

"Abriu" quer dizer que carregou num projeto vazio. Desempenho e aparência no Lio ainda precisam de prova.

Para usar um complemento, copie a pasta de `Ferramentas\complementos\` para `lio/addons/`, com o mesmo nome, ligue em `project.godot` e registre em `docs/LICENCAS.md`. Só entra se melhorar o jogo: cada um é mais peso e mais coisa para manter.

## Bibliotecas na internet

| Nome | Para quê | Licença |
| --- | --- | --- |
| [Poly Haven](https://polyhaven.com) | texturas, modelos escaneados, céus | CC0 |
| [ambientCG](https://ambientcg.com) | texturas, decalques | CC0 |
| [Universal Animation Library 1](https://quaternius.com/packs/universalanimationlibrary.html) e [2](https://quaternius.com/packs/universalanimationlibrary2.html) | animações de luta e movimento | CC0; só uma parte é gratuita |
| [Freesound](https://freesound.org) | sons | varia por arquivo: filtre por CC0 |
| [Sonniss GDC](https://sonniss.com/gameaudiogdc) | pacotes grandes de som profissional | uso comercial sem crédito; leia a licença do pacote |
| [OpenGameArt](https://opengameart.org) | variado | varia por arquivo: só CC0 |

## Para aprender, não para copiar

- [Efeitos visuais da GDQuest](https://github.com/gdquest-demos/godot-visual-effects): licença mista, confira arquivo por arquivo.
- [Awesome Godot](https://github.com/Calinou/awesome-godot): lista para procurar complementos.

## Pesquisadas e deixadas de fora

| Nome | Motivo |
| --- | --- |
| [TRELLIS.2](https://github.com/microsoft/TRELLIS.2) (MIT) | imagem vira 3D com boa qualidade, mas pede cerca de 24 GB de vídeo; a GTX 1660 tem 6 GB |
| [TripoSR](https://github.com/VAST-AI-Research/TripoSR) (MIT) | cabe no limite (uns 6 GB), com qualidade de rascunho; instalar só se alguém precisar |
| Hunyuan3D 2.1 | a licença própria restringe países (União Europeia, Reino Unido, Coreia do Sul), ruim para vender o jogo no mundo todo |
| Mixamo | gratuito, mas não é aberto e exige conta; Mesh2Motion e Quaternius resolvem |
| [Infinigen](https://github.com/princeton-vl/infinigen) (BSD) | gera natureza realista, mas é pesado demais para esta máquina |
| [LoopTroop](https://github.com/looptroop-ai/LoopTroop) (MIT) | organiza agentes do OpenCode em cópias separadas; bom, mas gasta vários modelos só no planejamento, que aqui é do Claude. O trabalhador usa a mesma ideia de repetir até a prova passar |
| [GodotMaker](https://github.com/RandallLiuXin/GodotMaker) | faz um jogo Godot inteiro a partir de uma ideia; feito para começar do zero, e a licença não é aberta de verdade (BSL) |
| [Claude Code Game Studios](https://github.com/Donchitos/Claude-Code-Game-Studios) (MIT) | 49 agentes; gastaria muito mais Claude do que a nossa equipe |
| [godot-mcp completo](https://github.com/tugcantopaloglu/godot-mcp) (MIT) | controla o Godot e o jogo aberto; próximo candidato, se os testes por linha de comando não bastarem |
| [Dialogue Manager](https://github.com/nathanhoad/godot_dialogue_manager) (MIT) | bom, mas as falas em JSON bastam; reavaliar com o mercador |
