# Missão 01: relatório do primeiro protótipo jogável (18/12/2026)

Os 14 critérios passaram no teste automático (44 verificações, 44 OK). O teste usa comandos simulados, sem janela. **Ninguém jogou ainda com teclado e mouse de verdade.**

## Como executar
1. Abra `jogar_godot.bat`, na pasta `EcoDoGrimorio`.
2. Clique na janela para prender o mouse.
3. Siga a trilha até as Ruínas do Vigia, derrote as gosmas do pátio e toque no altar (E) para aprender a Explosão Arcana.

| Comando | Ação |
|---|---|
| WASD / Ctrl / Espaço / Shift | correr / andar / pular / esquivar |
| Botão direito / esquerdo | aproximar a câmera / lançar o projétil (busca o inimigo à frente, sem mira na tela) |
| Q | Explosão Arcana (depois do altar) |
| 1 e 3 | escolher Projétil Arcano ou Faísca |
| E / Tab / M | interagir / Grimório / mapa |
| Roda do mouse / F11 | zoom / tela cheia |

Para repetir o teste: `testar_godot.bat`.

## Sistemas implementados
- **Movimento:** CharacterBody3D, corrida, caminhada, pulo, gravidade e esquiva com invencibilidade curta.
- **Câmera sobre o ombro:** sensibilidade configurável (`scenes/player.tscn`, nó CameraOmbro), limites verticais, suavização, não atravessa parede, aproxima na mira.
- **Magia:** dados em Resources, custo, recarga, nível e força visual. O projétil sai da mão e para em obstáculos.
- **Progressão:** Lio começa sem chapéu, manto, botas e cajado, só com o Projétil Arcano fraco. A Explosão vem no altar e a Faísca na Clareira das Estelas.
- **Vida e mana:** um componente com sinais. O HUD se atualiza sozinho. A mana regenera. Há morte e renascimento.
- **Salvar e continuar:** salva sozinho depois de algo importante, a cada minuto e ao fechar a janela. Há também o botão Salvar no Grimório (Tab). Ao abrir, o jogo oferece Continuar ou Novo jogo. Novo jogo guarda uma cópia do anterior. Os inimigos voltam ao carregar.
- **Luvas:** Lio ganha as Luvas do Coletor ao juntar 5 cogumelos-luz. Elas aparecem no modelo e baixam o custo de mana em 10%.
- **Inimigo:** gosma parada até perceber Lio, persegue, avisa o golpe, ataca, reage e morre. A base serve para outros tipos.
- **Cenário:** Ruínas do Vigia, com trilha, arco, muralhas, colunas, altar e pátio de combate.
- **Sons:** 13 efeitos gerados por nós, livres de direitos.

## Testado
- **Pelo teste automático:** os 14 critérios, parede bloqueando projétil e câmera, falta de mana, regeneração, recarga, altar selado, enigma das estelas, recompensas, morte, as 4 trilhas a pé, luvas, salvar, carregar e save estragado. O ciclo de fechar e continuar também foi testado, sem janela.
- **Por prints na janela:** câmera, mira, ruínas, projétil, explosão, HUD e menu.
- **Não testado:** teclado e mouse reais, som de ouvido, sensação do combate, outro PC.

## Desempenho neste PC (Intel HD 520, 1280x720)
| Situação | FPS |
|---|---|
| Passeando | 45 a 58 (era 17 a 28) |
| Com gosmas acordadas | 47 (era 39) |
| Atirando sem parar | 45 (era 27) |

Os números variam alguns FPS entre medições, conforme os outros programas abertos.

## Problemas encontrados e corrigidos
- A ponte prendia Lio no meio (erro antigo).
- O enigma das estelas dava erro de script (erro antigo).
- A sensibilidade do mouse mudava com o tamanho da janela.
- A animação de pulo era cortada.
- Um golpe que interrompia a magia gastava a mana sem lançar nada. Agora a mana volta.
- Pip tapava a visão na mira.
- A janela parecia travada ao abrir, e em uma abertura o Windows registrou o Godot como travado. Agora há tela de carregamento; nas aberturas seguintes não se repetiu.
- O jogo estava lento: muitas peças desenhadas separadas, sombras demais e HUD redesenhado a cada quadro.

## Pendente
- O cajado volta em fase futura; o combo da tecla F fica travado até lá.
- Escudo, teleporte, magia suprema, experiência, nível e resistência.
- Inimigos de longe, que defendem, e chefes.
- Trilha sonora, cutscenes e vila completa.
- Não houve commit nem push: este PC não tem git e a pasta não é um clone do repositório. Os arquivos estão só aqui.

## Arquivos criados
- `godot/scripts/`: `explosao.gd`, `som.gd`, `componentes/atributo.gd`, `dados/` (magia_data, inimigo_data, jogador_data), `jogador/` (movimento, camera_ombro, conjurador), `inimigos/inimigo_base.gd`
- `godot/scenes/`: player, gosma, projetil, explosao
- `godot/resources/`: `jogador.tres`, 6 magias, 2 gosmas
- `godot/assets/`: 13 sons e `models/ruinas.glb`
- `godot/testes/`: `teste_missao01.gd`, `perfil.gd`
- `blender/ruinas.py`, `ferramentas/gerar_sons.py`, `testar_godot.bat`
- `contexto/`: `AUDITORIA_MISSAO01.md`, este relatório e `prints_godot/missao01/`

## Arquivos modificados
- `godot/scripts/`: `player.gd`, `enemy.gd`, `spell.gd`, `game.gd`, `hud.gd`, `menu.gd`, `main.gd`, `bosque.gd`, `pip.gd`
- `godot/shaders/toon.gdshader`, `godot/assets/models/mago.glb`
- `blender/mago.py`, `blender/mago.blend`, `blender/_preview.py`
- `contexto/DECISOES.md`, `contexto/PEDIDOS.md`

Cópias: `backup/2026-12-18_antes_missao01/` (antes da missão) e `backup/2026-12-18_antes_pendencias/` (antes do save, das luvas e do ajuste de FPS).
