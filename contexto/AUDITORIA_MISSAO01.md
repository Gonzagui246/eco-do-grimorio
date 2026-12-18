# Auditoria antes da Missão 01 (18/12/2026)

Feita lendo todos os scripts, shaders, cenas e os geradores do Blender. Backup do estado auditado: `backup\2026-12-18_antes_missao01\`.

**Motor:** Godot 4.8 (o briefing cita 4.7.2). Renderizador Compatibility, física Jolt, sem plugins nem dependências externas.

## 1. Personagem
- `mago.glb` (~25,7 mil faces): rig humanoide de 20 e poucos ossos, com mão, capa, barba e chapéu. Animações: idle, walk, run, attack, cast, dodge, hit, die.
- Falta: animação de pulo, lançamento pela mão e animação própria da magia em área. Não há luvas.
- Corpo, casaco, chapéu, botas e cajado são uma malha só, então não dá para tirar peças de roupa.

## 2. Cenários
- Um bosque de 240 × 240 m montado por código: cratera, trilha, riacho com ponte, clareira das estelas, cogumelos, árvore anciã e portão da vila. 34 peças próprias.
- Falta: ruínas. A vila está vazia e o minimapa desenha um quadrado fora da moldura redonda.

## 3. Sistemas prontos
Movimento, câmera orbital, combo de cajado, feitiço, esquiva, gosma com aviso de golpe, vida/mana, HUD, menu de 7 abas, bestiário, espólios, missões, enigma das estelas, qualidade automática.

## 4. A corrigir
| Problema | Onde |
|---|---|
| O feitiço ignora a mira e trava no inimigo mais próximo | `player.gd` |
| O projétil nasce na ponta do cajado: encostado numa parede, pode nascer do outro lado | `player.gd`, `spell.gd` |
| A mana não regenera | `game.gd` |
| Errar o enigma tira vida, mas com vida 0 o Lio não morre | `game.gd`, `bosque.gd` |
| O menu diz "sem chapéu, descalço", mas o modelo aparece vestido | `game.gd`, `mago.glb` |
| Dano, alcance, velocidades e vida espalhados nos scripts | `game.gd`, `player.gd`, `enemy.gd` |
| Movimento, câmera e combate no mesmo script | `player.gd` |
| Os textos de evolução prometem efeitos que não existem (ex.: "duas brasas"); a habilidade Eco não faz nada | `game.gd` |
| O jogo salva por código, mas nada chama o salvamento nem carrega | `game.gd` |
| Nenhum som | projeto todo |

## 5. A criar
Câmera sobre o ombro com mira, pulo, magias e inimigos em Resources, recarga, Projétil Arcano, Explosão Arcana, desbloqueio de magias por fase, ruínas, sons, teste automático.

## 6. Plano
1. **Missão 01 (agora):** os itens da seção 5 e as correções de mira, mana, morte, roupa e organização.
2. **Magias:** escudo, teleporte curto e magia suprema; resistência, experiência e nível.
3. **Inimigos:** patrulha, ataque à distância, defesa; primeiro chefe com fases.
4. **Capítulo I:** vila de Brumafolha, diálogos, cutscenes, trilha sonora, salvar e carregar.
