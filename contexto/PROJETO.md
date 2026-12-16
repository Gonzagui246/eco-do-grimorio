# Projeto — Eco do Grimório

Jogo original de ação/RPG 3D em terceira pessoa, em português. A ideia é a de feitiços que evoluem com o uso, sem copiar nada de outro jogo.

## Estrutura
- `index.html` é o jogo inteiro (HTML + CSS + JS num arquivo só).
- `vendor\` guarda o three.js **r128** (`three.min.js`, versão global, sem módulos) e o `GLTFLoader.js`. Funciona sem internet.
- `blender\*.py` são scripts Python do Blender que geram os modelos. O `construir.bat` roda todos eles.
  - Blender 5.2.2 em `C:\Program Files\Blender Foundation\Blender 5.2\blender.exe`.
  - Cada script grava `models\<nome>.glb` e `models\<nome>.js` (o glb em base64, para abrir o jogo por duplo clique) e `blender\<nome>.blend`.
- `models\` guarda os modelos gerados.
- `jogar.bat` sobe um servidor local (http://localhost:8080) e mostra o endereço para abrir no iPhone.
- O save fica no `localStorage` do navegador (`ecoGrimorio.v3`).
- **Mundo aberto (no index.html):** `genLayout` cria o mapa de cada capítulo; `enterZone` monta a região; `mkFire`, `mkFrag`, `mkSeq`, `mkStatues`, `mkBar`, `mkWard` e `mkChest` criam os pontos; `objUpdate` cuida de Pip, bússola e minimapa; `renderBag`/`dollSVG` fazem a mochila; `drawMap` desenha mapa e minimapa; `applyLook` mostra as peças do mago.
- `backup\` guarda cópias antes de mudanças grandes.
- **Programa (Electron):** `main.js` + `package.json`. `jogar_app.bat` abre o jogo como programa (instala o Electron na 1ª vez); `gerar_instalador.bat` cria `dist\Eco do Grimório Setup *.exe`. F11 tela cheia, F12 ferramentas.
- **Capítulo I à mão:** `ch1Layout` (áreas com altura `h`), `buildCh1` (cenário, NPCs, missões em `S.qs.q1`), `walkH`/`gH` (altura do chão), cutscenes em `cutscene()`/`cutFrame` (`cutOpening`, `cutVila`, `cutAntidote`, `cutBridge`, `cutSeal`, `cutAnciao`, `cutEcho`).

## Modelos
- **Mago (Lio):** `blender\mago.py`, versão v2.
  - Feito em camadas: túnica, sobretudo com barra bordada, manto curto, mangas em sino, mãos com dedos e anéis, barba e sobrancelhas em mechas, chapéu de pano e cajado com garra.
  - Tem esqueleto com as ações idle, walk, cast, hit e die, e um osso `orb` na ponta do cajado.
  - No jogo: `loadWizGLB`, `buildWizGLB`, `wizPlay` (laços) e `wizShot` (golpes únicos).
  - A v1, com animações por nós, está em `backup\2026-12-15_antes_efeitos\mago_v1_com_animacoes.py`.
- **Cenário:** `blender\cenario.py` gera `models\cenario.glb/.js`.
  - São 13 peças `P_<Nome>`: Arvore, Arvore2, Pinheiro, PinheiroNeve, Pedra, Pedra2, PedraNeve, Arbusto, Junco, Cristal, Espinho, Cogumelos e TroncoCaido.
  - Materiais `Folha*` balançam ao vento; `Cristal*` e `Brilho` brilham.
  - O jogo instancia as peças por região (tabelas `PV` = árvores grandes, `PD` = detalhes na beira do caminho).

## Efeitos (no index.html)
- **Pós-processamento próprio** (`makePost`): bloom em 3 níveis, vinheta, tom por região (`TINT`), flash, aberração no tremor, vermelho com pouca vida e grão leve.
- **Sombras:** o sol segue o jogador (PCF suave).
- **Mapa:** relevo fora do caminho, textura de ruído no chão, grama instanciada ao vento, neblina em camadas, feixes de luz e vagalumes.
- **Combate:**
  - Luzes de impacto (`flashLight`, pool fixo de 4).
  - Círculo de runas ao lançar.
  - Faíscas, poeira dos passos, brasas e fumaça da fogueira.
  - Inimigos piscam em branco ao levar dano.
  - Tremor de câmera e pausa curta no impacto (hit-stop).
- **Chaves na URL:** `?q=baixa` / `?q=alta` (qualidade; no toque já cai para baixa), `?post=0`, `?sombra=0`, `?grama=0`.

## Referência de hardware
- Este PC: GTX 1660, i7-4790, 32 GB, teclado e mouse. É a referência de qualidade.
- iPhone 14 em paisagem roda só na qualidade baixa.
