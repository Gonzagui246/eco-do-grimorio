# Decisões

## Design de jogo
- **REJEITADO:** o esquema de fases com 3 clareiras + portal. Motivo dado por Guilherme: "repetitivo, sem sentido, nem tudo é combate".
- **PENDENTE DE APROVAÇÃO:** cada região vira uma área aberta, com vila central e um Diário de missões.
  - **Conversas** com escolhas.
  - **Enigmas com feitiços:** fogo queima espinheiros, gelo congela o riacho, vento gira o moinho ou afasta a névoa, terra ergue pilares.
  - **Exploração:** segredos, mirantes e Páginas soltas.
  - **Coleta e alquimia.**
  - **Criaturas** que podem ser acalmadas.
  - **Combate mais raro**, e chefes com truque (o Ancião Raiz só fica vulnerável depois que suas raízes são queimadas).
  - A proficiência dos feitiços também sobe fora do combate.
  - **Bosque Murmurante:**
    - 3 principais: antídoto da vila, caminho das árvores que cochicham, libertar o Ancião Raiz.
    - 4 secundárias: ponte do lenhador, ermitão da ilha, loba mãe, 5 Páginas soltas.
- **Escolhida:** a história do documento (Lio aprendiz, 5 Páginas, Morvath, Aurélia, Tico, Pip). A história Ressoa/Vesper foi descartada.

## Arte
- 15/12/2026: Guilherme mostrou como referência uma imagem de mago realista, escura e azul-petróleo. Ficou decidido: o ambiente continua claro, quente e com cores fortes. Da imagem, só entram o detalhe em camadas do mago e o orbe iluminando o rosto e as mãos.

## Técnica
- Tudo roda local: three.js r128 em `vendor\`, modelos gerados pelo Blender desta máquina.
- Uma única sessão edita esta pasta. Nada de extrair zip por cima, porque isso apaga as mudanças locais.
- Mago v2 com esqueleto (`blender\mago.py`). A v1 com animações por nós ficou guardada no backup.
- Cenário instanciado a partir de `models\cenario.glb`. Se o arquivo não carregar, o jogo volta às formas simples antigas.
- **Efeitos novos** (bloom, sombras, grama, neblina, luzes e tremor) têm chaves de URL para desligar. No toque (iPhone) cai sozinho para a qualidade baixa.
- **Desempenho:** no navegador embutido do app, tanto o jogo original quanto a versão nova rodam a ~25–30 fps, então essa medida não vale. Medir no Chrome/Edge do PC.

## Mundo aberto (14/12/2026)
- **APROVADO e feito:** acabaram as fases e o modal de "fase concluída". Cada região é um **capítulo** com mapa grande (cerca de 190 × 190 m, 16 clareiras ligadas por trilhas, mais bolsões escondidos). Ao entrar, só aparece o título do capítulo no topo da tela.
- **Lio começa fraco:** sem chapéu, manto e botas (túnica gasta), cajado quebrado e só Faísca. 40 de vida, 16 de mana.
- **Fragmentos do cajado:** 3 por região (15 no total). Cada um dá +10% de poder, +4 vida e +3 mana, e o cajado do modelo vai se montando. O 2º fragmento devolve a Água. Os 3 da região abrem o selo do covil.
  - Fragmento 1: enigma das pedras rúnicas (a estela dá a ordem em forma de charada; errar apaga as pedras e tira um pouco de vida).
  - Fragmento 2: atrás de um obstáculo elemental (espinheiro/fogo, muralha de chamas/água, véu de cristal/terra, névoa/vento). Feitiço em objeto também dá proficiência.
  - Fragmento 3: guardado por uma fera guardiã (inimigo de elite).
- **Enigma das estátuas:** 3 vigias devem olhar para o altar; girar uma gira a vizinha. Dá a relíquia do capítulo.
- **Relíquias:** até 3 ativas (Brasa Eterna, Lágrima da Lua, Prisma Partido, Pena do Vendaval, Olho de Âmbar, Coração de Musgo, Escama de Lodo). Duas delas ficam em baús secretos atrás de obstáculos.
- **Fogueiras:** 4 por região. Acender = checkpoint. Descansar enche vida/mana, salva e faz as criaturas voltarem. Desmaiar leva à última fogueira (perde 10% do ouro). Viagem rápida pelo mapa entre fogueiras acesas.
- **Chefe:** covil selado até os 3 fragmentos; 3 colunas de corrupção reduzem o dano no chefe em 80% até serem destruídas com o elemento do capítulo. Depois abre a passagem para o próximo capítulo. Capítulo V tem Morvath.
- **Mochila (I) e mapa (M)** ficam por cima da tela do jogo, que pausa. A mochila tem o desenho do mago, que muda com o que ele veste. Minimapa no canto e relíquias ativas no HUD. Pip (luz azul) guia até o objetivo.
- **Save novo:** `ecoGrimorio.v3`. O save antigo (v2) não é usado, porque a história recomeça com Lio sem poderes.
- **Modelo do mago:** `blender\mago.py` agora usa um material por equipamento (HatCloth, CoatCloth, BootLeather, RingGold, StaffClaw...). O jogo mostra ou esconde cada peça. Sem rodar `construir.bat`, o modelo antigo funciona com uma aproximação.

## Estilo RE4 e programa instalado (14/12/2026)
- **Programa:** Electron agora (`main.js`, `package.json`, `jogar_app.bat`, `gerar_instalador.bat`). Depois, migrar para Godot. O instalador é gerado no PC (precisa do Node.js LTS).
- **Cutscenes:** feitas no próprio jogo, em tempo real (câmera em tomadas, faixas de cinema, legendas). Esc pula, clique/espaço avança.
- **Capítulos feitos à mão, um de cada vez.** O Capítulo I já está assim; os capítulos II a V ainda usam o mapa gerado e serão refeitos no mesmo estilo.
- **Capítulo I (mapa ~340 × 340 m, com altura):** Cratera da Queda → Encosta → Vila de Brumafolha (platô) → Trilha Úmida → Fundo da Ravina → Clareira dos Cogumelos-luz → Mirante dos Vigias → ponte levadiça sobre o abismo → Moinho do Lenhador. Pelo portão norte: Encruzilhada → Subida das Raízes Altas (espinheiros) → Bosque Antigo (no alto) → Descida dos Uivos → Toca dos Lobos; e Garganta Sombria (selo) → Covil das Raízes (fundo). Segredo: Toca Escondida na ravina.
- **História do Capítulo I (missões em sequência):** abertura (Morvath parte o cajado) → chegar à vila (cutscene) → 5 cogumelos-luz → antídoto (cutscene, portão norte abre) → 3 fragmentos (moinho via enigma dos vigias e ponte; bosque via enigma das pedras; toca via Alfa da Matilha) → selo quebra (cutscene) → Ancião (cutscene, colunas) → eco de Morvath (cutscene) → passagem para o Pântano.
- Inimigos ficam mais fortes conforme se afasta da vila. O nome da área aparece no canto ao entrar, como no RE4.

## Combate, evolução e som (15/12/2026)
- **Magias voam reto** e podem errar. Saem na direção do alvo no momento do lançamento (ou para onde Lio olha); magias de área explodem no fim do alcance.
- **Novos controles:** F = golpe de cajado (combo; não gasta mana, devolve um pouco); Shift/Espaço = esquiva com invencibilidade curta; G = Aprimorar; N = som.
- **Monstros:** +70% de vida, +30% de dano. Avisam antes de atacar (brilho laranja e círculo no chão). Lobos dão investida e desviam de magias; cogumelos soltam nuvem de esporos; gosmas dão pancada em área. O chefe faz raízes saírem do chão em círculos roxos (mais rápido com menos de 50% de vida).
- **Evolução estilo God of War:** XP e proficiência por uso foram trocados por **orbes**. Vermelhos (de criaturas e baús) compram níveis das magias e do golpe de cajado (5 níveis) no painel Aprimorar; verdes curam; azuis dão mana. 3 Sementes da Vida = +20 de vida; 3 Plumas de Pip = +10 de mana. A vida só se recupera sozinha até 40% fora de combate.
- **Puzzles de ambiente:** no Moinho, empurrar 2 blocos até 2 placas abre a gaiola do fragmento; na Descida dos Uivos, uma alavanca abre o portão da Toca por 10 segundos.
- **Som:** gerado no próprio jogo (Web Audio), sem arquivos. Trilha muda conforme a situação (exploração, vila, combate, chefe, cutscene). Cada elemento tem um som e um efeito visual ao conjurar.
- **Electron sem npm:** baixar o zip do Electron pelo navegador e extrair em `electron\`. `montar_programa.bat` gera `programa\Eco do Grimorio\Eco do Grimorio.exe` + atalho.

## Gráficos e GitHub (15/12/2026)
- **Botão ⚙ Baixa/Média/Alta** no topo da tela cheia e na aba Grimório (`GQ`, `applyGfx`, `cycleGfx`; salvo em `ecoGrimorio.gfx`). Baixa é o padrão no toque: sem sombras e sem pós-processamento. Resolução, sombras e efeitos mudam na hora; a quantidade de grama e árvores (`LOWQ`) só muda ao remontar a região ou reabrir o jogo.
- `?q=baixa|media|alta` na URL tem prioridade sobre a escolha salva.
- O jogo fica no repositório privado `Gonzagui246/eco-do-grimorio` (sem `node_modules`, `dist`, `electron` e `programa`) e é publicado no artifact com `index.html`, `models/*.js` e `vendor/`.
- **Mago v3 APROVADO e no jogo (15/12/2026):** velho de barba, facetado, segundo a imagem em `contexto\referencias\`. Script em `blender\mago.py`; a v2 está em `backup\2026-12-15_antes_mago_v3\`.

## Como o mago v3 entra no jogo
- Sombras pintadas = cor por vértice (`paintFix`); contorno com normais suavizadas (`smoothN`); material Lambert, porque o toon estourava as cores e apagava as facetas.
- Processo que funcionou: foto do modelo → Guilherme pinta por cima no Gemini → modelar a partir da pintura.

## Próximo passo
- **Cenário:** Guilherme achou menos bonito que antes; quer mais detalhes em arbustos e pedras. Baixa e Média (`LOWQ`) cortam bastante vegetação; rever essas quantidades.

- 17/12/2026: iPhone não tem Fullscreen API (e o jogo roda num iframe do Claude). Solução: body.gm usa --gw/--gh do visualViewport, trava a rolagem e mostra um aviso; tela cheia total no iPhone não é possível dentro do Claude.

## Mensagens de baixo (17/12/2026)
- A caixa de fala de baixo não pausa mais o jogo: o Lio anda, ataca e conjura com ela aberta (vale para todas as falas, não só após cutscenes). Cada fala passa sozinha após 10 s (DLG_AUTO); tocar na caixa continua adiantando. As legendas dentro das cutscenes não mudaram.

## Migração para o Godot (17–18/12/2026)
- **APROVADO por Guilherme:** o jogo final será LOCAL, feito no Godot. Começa pelo Capítulo I. O jogo web (index.html) fica como referência.
- **Godot 4.8** instalado em `C:\Claude - Jogo\Godot` (fora da área restrita, que apaga tudo ao fechar). Projeto em `godot\`. Abrir com `jogar_godot.bat`.
- **Renderizador Compatibility** (o PC do trabalho tem Intel HD 520 e 2 núcleos). Qualidade automática: placa Intel ou ≤4 núcleos cai para "média" (sem contorno nas árvores, 1 faixa de sombra, resolução 3D 85%, luzes extras viram brilhos). Nessa máquina rodou a 24–41 FPS (antes da otimização, 11–19). Luzes pontuais custam caro no Compatibility: usar poucas.
- **Mago v4** (`blender\mago.py`): o v3 arredondado por subdivisão + sombreado suave, grimório preso ao cinto com runa que brilha, bolsa de couro, olhos maiores; animações novas run, attack e dodge. Exporta para `godot\assets\models\mago.glb`. A v3 está em `backup\2026-12-17_antes_godot\`.
- **Peças do bosque** (`blender\bosque.py` → `godot\assets\models\bosque.glb`): 34 peças (carvalhos, pinheiros, bétulas douradas, árvore-anciã, arbustos com flores e bagas, samambaias, flores, grama, cogumelos-luz, pedras com musgo, estela rúnica, tronco, ponte, cerca, casas, cristais roxos, raízes corrompidas, fragmento, fogueira, lampião).
- **Visual:** shader toon próprio (2 faixas de luz, borda iluminada, cor pintada no Blender) + contorno escuro; grama instanciada que balança e se afasta do mago; riacho com espuma; neblina, brilho (glow) e saturação.
- **Trecho jogável:** Cratera da Queda → Encosta → Riacho e ponte → Clareira das Estelas (enigma: acender com Faísca na ordem leste, sul, oeste) → Portão de Brumafolha. Desvios: Clareira dos Cogumelos-luz (colher 5) e Árvore que Cochicha. Gosmas verdes e roxas (avisam o golpe com círculo laranja). Pip guia pela trilha.
- **Interface numa tela só** (pedido de 17/12): Tab/I abre o Grimório em tela cheia com abas Feitiços, Habilidades, Equipamento (mago girando), Espólios, Bestiário, Mapa e Diário. O jogo pausa. HUD pequeno: vida/mana, orbes, 4 feitiços, minimapa.
- **Resolvido em 18/12:** Lio começa sem chapéu, manto, botas e cajado também no Godot (Guilherme: "Começa sem").
- **Próximos:** vila de Brumafolha com Aurélia e Tico, cutscenes, trilha sonora (livre de direitos ou gerada), resto do Capítulo I (moinho, bosque antigo, toca dos lobos, Ancião Raiz).

## Missão 01 — protótipo jogável (18/12/2026)
- **Escopo definido por Guilherme:** demonstração jogável e estável antes de qualquer campanha; arquitetura vale mais que quantidade. O briefing cita Godot 4.7.2; seguimos no 4.8 já instalado.
- **Progressão (Guilherme):** Lio começa sem as roupas; a magia sai da mão, "bem fraca e visivelmente fraca", e novas magias se desbloqueiam conforme as fases. Lido "por sua mãe" como "pela sua mão" (aguardando ele corrigir, se for o caso). Hoje: Projétil Arcano no início, Explosão Arcana no altar das Ruínas do Vigia, Faísca na inscrição da Clareira das Estelas.
- **Controles:** WASD corre, Ctrl anda, Espaço pula, Shift esquiva, botão direito aproxima a câmera, esquerdo lança, Q explosão, 1/3 trocam o projétil, E interage, Tab Grimório, M mapa, roda zoom, F11.
- **Arquitetura:** `player.gd` só junta módulos (`scripts/jogador/`: movimento, camera_ombro, conjurador). Números em Resources (`resources/`: magias, inimigos, jogador). Vida e mana são o componente `Atributo`, com sinais. Inimigo novo = estende `inimigo_base.gd` + um `.tres`.
- **Regra:** golpe que interrompe a magia antes de ela sair devolve a mana.
- **Desempenho:** o que mais ajudou foi `Game.fundir` (junta superfícies, cor vai para os vértices), menos sombras em objetos pequenos e redesenhar o HUD só quando muda. Medir com `-- --perfil`.
- **Teste:** `testar_godot.bat` confere os critérios da missão com comandos simulados, sem janela.
- **Save (18/12):** um arquivo JSON em `user://`, gravado sozinho após eventos importantes, a cada 60 s e ao fechar; "Novo jogo" guarda o anterior em `.bak`. Inimigos voltam ao carregar. Testes usam outro arquivo (`--save=`).
- **Luvas (18/12, escolha do Claude, Guilherme pode mudar):** prêmio dos 5 cogumelos-luz; magias gastam 10% menos mana.
- **FPS (18/12):** materiais de brilho são compartilhados (`_glow_mat`); HUD redesenha só o que mudou, 15x por segundo. Atirando sem parar: 27 para 45 FPS.
- **Sem mira na tela (18/12, Guilherme: "Retire a mira, não gostei"):** nada de ponto ou retículo no centro. O projétil busca o inimigo visível a até 10 graus do centro (`ajuda_graus` em `camera_ombro.gd`), sem atravessar paredes. O botão direito continua aproximando a câmera.

## 18/12/2026 — Novo combate e fases (escolhas minhas, o Guilherme pode mudar)
- Corpo a corpo é o centro da luta; magia é apoio e a mana volta acertando golpes. Botão esquerdo leve, direito pesado, R projétil, Q explosão, E finaliza.
- Os golpes são dados em `godot/resources/golpes/`; cada um diz qual vem depois. Mudar combo não exige mexer em código.
- Inimigo tem postura: zerou, fica tonto e aceita finalização. A forma de matar muda o prêmio.
- A decisão dos inimigos fica em `cerebro_inimigo.gd`, separada do corpo, pronta para a IA futura.
- O mapa aberto virou fase fechada (`fases/fase1.gd`), conduzida por `fases/roteiro.gd`. As estelas e a clareira dos cogumelos ficaram guardadas no código para outra fase.
- O formato do save mudou (versão 2): saves do mapa aberto não servem na fase nova.
- Testes e modo foto usam arquivos de save próprios. Motivo: em 18/12 o modo foto gravou por cima do save real do Guilherme.

## 21/12/2026 — Lio — A Verdade Esquecida
- O jogo novo fica em `lio/`; o Eco do Grimório continua em `godot/` sem mudanças. História, vilão e visual antigos não valem no jogo novo.
- Lio aparenta uns 50 anos, grisalho (escolha do Guilherme em 21/12).
- As imagens da casa valem mais que a primeira (andarilho de túnica longa): são mais recentes e combinam com o sobrevivente da bíblia. Por isso: cachecol, correia, bolsas, coque curto, barba curta, túnica até o joelho e cajado sem runas.
- Corpo a partir da malha CC0 do MakeHuman; roupas, cabelo, texturas e animações feitos por script no Blender, para poder refazer e ajustar.
- Renderizador Forward+ (PC de casa). `jogar_lio.bat leve` usa o Compatibility no PC da empresa.
- Sem mira na tela (pedido dele em 18/12). O botão direito só aproxima a câmera e faz o Lio andar de lado.
- O pátio de ruínas foi descartado como cenário (sem lógica na história). O primeiro cenário é a casa do Lio, copiando a disposição das duas artes: mesa e prateleira, lareira, janela quebrada, baú, porta entreaberta, estante de potes, tábua solta com esconderijo.
- Cenários usam texturas e objetos escaneados do Poly Haven (CC0) em vez de texturas feitas por ruído: é o que dá o realismo pedido.
- A luz rebatida é calculada no Blender e guardada nos vértices: fica realista e barata, e funciona também no modo leve.
- Personagem: tentar um modelo gerado da arte (imagem para 3D, como o Tripo) e aproveitar o esqueleto e as animações já prontos.
- 21/12, Guilherme, sobre o método da casa: "Perfeito. Vamos seguir essa lógica." Vale para o resto do jogo: partir da arte de referência, usar materiais e objetos escaneados, modelar com relevo real e calcular a luz com cuidado, comparando com a arte antes de mostrar.
- 21/12: o Eco do Grimório está encerrado por enquanto; todo o trabalho é no Lio.
- Progressão do capítulo 1: começa só com exploração e história. Golpes físicos são liberados no treino com os bonecos do quintal (que ele fez quando criança, bíblia §3). A magia só vem no templo, com a visão dos antigos magos (cenas 9 e 10).
- 21/12/2026: ordem do capítulo 1: sonho da mãe na árvore, Lio acorda no susto, a luz chama, caminhada até a cabana do velho, conversa. A exploração da rotina e o treino nos bonecos vêm depois dessa noite (preparação), e a caça da lebre na jornada.
- 21/12/2026: interior da casa aprovado; não mexer nele. O exterior é um arquivo à parte (`blender/casa/arredores.py`).

## 22/12/2026 — Cutscenes no EffectCraft e a nova abertura
- O EffectCraft roda aqui por linha de comando com scripts no formato do After Effects (`.jsx`). Caminho: cena filmada no Godot quadro a quadro, acabamento no EffectCraft (cor, halo, fumaça, brasas, foco, grão, transições), vídeo `.ogv` tocado no jogo. Cenas que emendam com o controle do jogador continuam feitas ao vivo no Godot.
- O rosto da mãe fica na sombra: o Lio nunca lembra dele. O que persegue os dois só aparece como vulto. Nada disso revela o avô, a ordem ou de quem é a voz da luz.
- As falas do sonho são legendas do jogo, não ficam gravadas no vídeo (dá para corrigir o texto sem refilmar).
- Escolha do Claude, o Guilherme pode mudar: na noite da luz só dá para segui-la; os objetos da casa se examinam no dia seguinte.
- O trecho atual termina antes da conversa com o velho; ela e a caça da lebre com a lança são o próximo.
- Desempenho: cada luz com sombra redesenha tudo o que alcança. As camadas em `mundo.gd` (mata, casa por fora, interior) dizem quem entra na sombra de qual luz; as construções são separadas por lugar (`blender/casa/reparte.py`). Dentro de casa caiu de 26 para 9 milhões de triângulos por quadro.

## 22/12/2026 — Atmosfera sombria ao ar livre
- Vale para todo cenário externo: pouca luz mínima, névoa que o luar atravessa em feixes, contraluz atrás das construções, folhagem escura fechando os lados e o alto da trilha, poças, bordas da imagem escuras. As cores da noite foram medidas contra a referência que o Guilherme mandou.
- O interior da casa, já aprovado, fica como estava: a névoa não entra e a cor da imagem muda quando a câmera passa pela porta (`Atmosfera.ficar_dentro`).
- Escolha do Claude, o Guilherme pode mudar: o entardecer (rotina e treino) seguiu o mesmo clima, só um pouco mais claro que a noite, para dar para ler o combate.
- O modo leve não tem os feixes de luz; ele recebe névoa e luz mínima mais claras no lugar.
- Os números de cada hora do dia ficam em `HORAS`, em `atmosfera.gd`.

## 22/12/2026 — Trilha, magia e a primeira criatura
- Trilha: cada trecho tem um marco próprio (portão caído, árvores antigas, marco de pedra com velas, riacho com ponte, carroça, amuletos antes da casa do velho), para o caminho nunca parecer repetido. As peças ficam em `blender/casa/detalhes.py`.
- Linguagem da magia, igual para a luz e para os feitiços: núcleo quente, flor de anéis com símbolos inventados, fitas que correm no ar e faíscas. O que muda é a cor e o comportamento: a luz é dourada e calma; o fogo do Lio é laranja, treme e falha, porque ele ainda não domina.
- Os símbolos são desenhados por nós (`blender/runas.py`); não são de nenhum alfabeto nem de outro jogo.
- Criaturas: todo golpe tem preparação visível (o corpo recua e as rachaduras acendem), e depois dele a criatura fica aberta. Golpe forte e fogo interrompem; dá para atordoar.
- Escolha do Claude, o Guilherme pode mudar: o feitiço e o Caminhante aparecem num Campo de prova, no menu inicial. Na história o fogo continua só no fim do capítulo e as criaturas só no lago.
- A criatura não usa imagem pronta: o shader `criatura.gdshader` desenha a pele e as rachaduras a partir da posição de cada ponto do corpo. Se ele mandar um modelo do Tripo, o esqueleto, os movimentos e o comportamento são aproveitados.
- **Modo leve do Lio (22/12)**: só vale com `jogar_lio.bat leve`; o modo normal não muda. Sem sombra em tempo real (menos a da lareira, desenhada uma vez), malhas grandes já simplificadas, menos mato e névoa, imagem 3D de 480 linhas que sobe ou desce sozinha pelos quadros por segundo. Medido na nuvem, dentro de casa: de 10,6 milhões de triângulos por quadro para 0,73 milhão, e de 1432 desenhos para 221.

## 22/12/2026 — Interior da cabana do velho
- Escolhas do Claude, o Guilherme pode mudar. O cômodo conta a história sem palavras: duas cadeiras frente a frente e duas tigelas na mesa (ele esperava alguém), relógio parado, estante cheia, mapa e bússola na mesa, nenhuma cama.
- A casa parece morta até a luz chegar: fogo e velas acendem com ela. Depois que o velho sumir, a mesma sala volta apagada (`CasaVelho.acender(false)`).
- Capítulo 1: depois da silhueta na porta, o Lio entra e vê a mesa posta para dois. A conversa com o velho ainda não existe.
- Mesma receita da casa do Lio: peças escaneadas CC0, madeira escurecida, luz rebatida calculada no Blender.

## 22/12/2026 — Roteiro novo do Capítulo 1 (introdução aprovada em 22/12, 13:24)
- Decisão dele: a ordem das cenas de 13:07 vale no lugar da anterior e da bíblia (cenas 1 a 5).
- Propostas do Claude: uma visita só ao senhor; o cajado só aparece no fim (Lio começa com o machado); o senhor morreu há anos e deixou escritos; três perguntas movem o Lio (quem cavou o oco, por que a mãe voltou para o fogo, quem as criaturas procuravam).
- O diário revela só um avô que deixou um mapa. Ele escreveu que Lio aprenderá o fogo com escritos do avô "que até então ele não conhece".

## 22/12/2026 — Cenas 1 e 2: a lenha e a lareira
- O jogo começa com o machado: a imagem abre na terceira batida, o jogador racha três toras, leva a braçada ao galpão e volta com a lenha da noite. Carregando, o Lio só anda.
- A casa começa apagada e azulada. Um só comando acende; as duas primeiras faíscas falham e a terceira pega.
- Lampião no chão junto do cepo, para a cena não ficar escura demais sem perder a atmosfera.
- A etapa DESCANSO já deixa a casa livre e a tábua que range; falta a cutscene de cozinhar (cena 3).
- Enquanto a volta do senhor não existe, o cajado aparece na manhã do treino.
- Progresso salvo antigo não vale mais (arquivo novo), porque a ordem das etapas mudou.
- Câmera encostada no Lio: ele some de uma vez, em vez de ficar meio transparente.
- As labaredas da lareira ficaram mais fortes; o resto do interior aprovado não mudou.

## Mapa e enigmas (22/12, proposta a confirmar)
- Pedido do Guilherme: o mapa precisa fazer sentido para encaixar os enigmas; são eles que dão as horas de jogo e a intuição do Lio, das magias e do mapa.
- Vale ligado pelo rio: o que Lio conserta em uma aldeia abre a seguinte (a chama abre as raízes no caminho do Moinho; rodas do Moinho erguem o portão de Santa Pedra; a muralha solta a água e cobre o Vau; a água enche a Ribeira; o reflexo mostra a escada da Alta; os sinos guiam ao Olmo; Lio remenda a ponte do castelo).
- DECISÃO do Guilherme (15:05 e 15:06): a viagem termina no castelo, com o mago do mal, e começa pela aldeia do fogo (Carvalhal). Ela é a mais distante do castelo, porque o monstro foi longe até encontrar a família do Lio. Lio mora perto dela. Ordem: Carvalhal, Moinho, Santa Pedra, Vau, Ribeira, Alta, Olmo, castelo.
- Proposta: o chefe do Carvalhal é o monstro que segue mãe e filho na fumaça do sonho; ali a Chama entra no cajado. O Olmo vem por último e o Remendo termina de refazer o cajado e a ponte para o castelo.
- Cada aldeia tem uma regra só. Moinho: o peso não some, só muda de lugar. Antes do chefe, as pedras com runa emprestam o poder só naquele lugar; depois do chefe ele é do Lio.
- Dicas sem seta, nesta ordem: o lugar mostra, o cajado puxa e liga com fio dourado, Lio pensa alto, um escrito explica.
- Mapas desenhados por código em `docs/mapas/` (abrir o .html no navegador).
- DECISÃO do Guilherme (15:02): seguir a numeração, em ordem fixa. O poder ganho em uma fase ajuda nos enigmas e desafios da fase seguinte. Vale entre as aldeias e dentro de cada uma.
- Entre aldeias (proposta): Chama queima as raízes do Moinho; Peso move os contrapesos de Santa Pedra; Guarda segura a correnteza no Vau; Travessia entra no reflexo da Ribeira; Reflexo toca dois sinos ao mesmo tempo na Alta; Voz acalma os fios vivos do Olmo; Remendo refaz a ponte do castelo.
- Dentro do Moinho (proposta): 1 passar o peso, 2 fazer cair, 3 ficar leve, 4 ficar pesado, 5 dividir o peso, 6 juntar tudo, 7 o mestre. Cada lugar tem um portão que abre com o anterior. A ponte de cima começa caída.
- DECISÃO do Guilherme (15:10): dois níveis de mapa. Macro = vale inteiro; micro = um mapa por região, com tudo dentro. O templo dos magos de luz fica na primeira região: ali o Lio aprende a primeira técnica de fogo, pela mão (bíblia, cenas 9 e 10).
- Região do Carvalhal (proposta): 1 casa do Lio (golpes), 2 casa do senhor (ler o inimigo), 3 campo da lebre (lança), 4 lago das criaturas (esquiva), 5 cabana abandonada (manual), 6 templo (fogo da mão), 7 aldeia queimada (Chama no cajado). Uns 85 min, contando o Capítulo 1. O fogo abre as raízes: atalho para casa e estrada do Moinho. O templo fica na montanha do mapa do diário.
- Templo (proposta sobre a imagem do Guilherme): dois murais mostram gestos, a parede caída levou o terceiro, e ele está no manual da cabana. Na visão, os magos de luz repetem os gestos. O jogador faz os três na ordem: falha duas vezes e o fogo sai na terceira.

## Combate novo (22/12, a partir do pedido das 15:36)
- Decisão do Guilherme: combos por sequência de botões, cada um com animação própria; poderes no cajado; sem agarrar; monstros com vida, poderes e IA que regula a força.
- Três botões: golpe rápido, golpe forte e magia. 17 sequências com 13 golpes; mais a investida (correndo) e a resposta (logo depois da esquiva). O básico vem do treino; o resto se compra com experiência no caderno (Tab).
- O poder aceso muda a cor e o efeito dos golpes: Chama queima, Peso desequilibra, Travessia alcança mais longe, Voz desequilibra um pouco e o grito deixa tonto. Sem poder, o cajado é só madeira: nenhum brilho, só o ar cortado.
- Poderes gastam concentração, que volta batendo. Esquiva no último instante deixa o tempo lento.
- Monstros: vida e equilíbrio à vista; seta de sombra (o cajado rebate), espinhos no chão e passo de sombra. O Diretor (`diretor.gd`) aperta quem domina, alivia quem apanha e faz as criaturas recuarem de golpes repetidos.
- Vida, inventário e barras só aparecem na luta; andando em paz a tela fica limpa.
- Movimento: resposta quase imediata; peso só na corrida máxima. Parado, ele se ajeita e olha em volta; diante de um inimigo, fica em guarda.

## 22/12, 18:15: o mago gigante de luz (decisão do Guilherme)
- "Ele usará como um poder normal, como os feitiços que ele conjura. Porém, será um especial que fará o Lio crescer e usar o mago como personagem." O especial é jogável, não é cena.
- 18:19: o visual e os feitiços são os do vídeo da batalha (colunas, chuva de luz e explosão).
- Do Claude, a confirmar: tecla X; barra que enche lutando e dura 18 s; golpe no gigante gasta a luz, não a vida; X de novo solta o clarão e encerra.
- 19:00: "Não precisa ter som" e "Vou fazer o audiovisual no final". Som, trilha e cutscenes ficam para o final, com o Guilherme; até lá só o jogo, e os vídeos de conferência vão mudos.

## 22/12, 20h: a volta para casa (propostas do Claude, a confirmar com o Guilherme)
- A conversa com o senhor está jogável em legendas: a câmera fica no Lio, no fogo e na mesa, e do senhor só se tem a voz (azulada). A cena de verdade é filmada no fim, com ele.
- Quando a conversa acaba o fogo morre: Lio está sozinho numa casa fria, com uma vela na mão, e só sai depois de ler as quatro folhas. A última está dentro do relógio parado, que bate uma vez.
- Papéis se leem de perto, com letra de mão de cada dono, e ficam na aba Escritos do caderno. Objetos se giram com o mouse.
- O mapa do avô só mostra o caminho se o jogador segurar o botão direito, o mesmo de mirar: é a primeira vez que ele "se concentra", e é o que a voz vai pedir no templo.
- O mapa volta na partida, com o caminho andando da casa até o campo.
- Nova hora do dia, "amanhecer": clara, enevoada e sem cor. O dia entra pela porta aberta e bate no buraco do piso.

## 22/12, 20h04: cenas no PC de casa (decisão do Guilherme)
- "É pra rodar localmente a criação das cenas." Cada cena é um arquivo em `lio/scripts/historia/cenas/`; o guia está em `lio/CENAS.md`. A nuvem e o PC mexem em arquivos diferentes, no mesmo ramo.
- 22/12 20:13 (Guilherme): todo o trabalho do Lio passa a rodar no PC de casa (D:\\Jogo Mago); nada mais é feito na nuvem.
- 22/12 20:15 (Guilherme): o projeto continua no Claude Code do PC de casa, aberto em `D:\Jogo Mago\EcoDoGrimorio`, no ramo `claude/project-thread-7kzhe8`. Uma sessão por vez nessa pasta.

## 22/12, 20h50 (PC de casa): a luz do mapa calculada na placa de vídeo
- O Cycles usa a GTX 1660 pelo OptiX (`saida.placa()`, chamada por `prepara()`); sem OptiX, tenta CUDA. `LIO_PLACA=CPU`, `CUDA` ou `OPTIX` escolhe à mão.
- Medido na jornada: 4 amostras em 9 s e 48 amostras em 22 s de cálculo, com a placa a 98% e 2,6 GB de memória de vídeo. O script inteiro leva uns 100 s, quase tudo montando o mapa.
- Luz final da jornada com 48 amostras (`jornada.glb`, 76 MB). Cópia da versão de 4 amostras em `backup\2026-12-22_jornada_48\`, só neste PC.
- A lista do Poly Haven ganhou o que a jornada já usava e faltava (`rock_08`, `WoodenChair_01`, `wooden_barrels_01`) e tenta de novo quando a rede trava.
- Texturas feitas por código (afresco, galho, papel, mapa): numa máquina nova o `base.py` copia a imagem que o jogo já usa, em vez de desenhar papel no lugar.

## 22/12, 21h30 (PC de casa): jogabilidade e cenário primeiro, cenas por último (decisão do Guilherme)
- "Quero que foque na jogabilidade e cenário." A sessão do Claude Code em `EcoDoGrimorio` passa a fazer os trechos jogáveis do Capítulo 1 (lebre, fogueira, lago, cabana, templo) e o cenário deles. Todas as cutscenes, inclusive o modelo do senhor e o vídeo da comida, ficam para o fim.
- O modelo do Lio vai mudar. Cenas prontas antes disso serão revistas: medir as mãos com `SONDA`, rever os planos com `CAMERAS` (as duas em `testes/filma_cena.gd`).
- Cena da comida guardada, tocando no jogo (37 s): plano 1 do outro lado da mesa, porque o braço dele tapava a tábua; plano 3 do lado da porta, porque da janela o corpo dele escondia o segundo lugar; o caldeirão fica num braço de ferro preso na pedra, para aparecer na frente do rosto. Falta a aprovação dele e o vídeo.
- Vapor de panela em fios (`Efeitos.vapor`), no lugar das bolinhas. A tigela ganhou cor de madeira velha (`cor_velha.jpg`, feita por `comida.py`): a textura original era laranja pura.
- Render, filmagem e FPS desta sessão também passam pela fila `com_placa.ps1`, da equipe de agentes.
- O progresso de quem joga fica em `user://partida/`; testes, fotos e filmagens gravam em `user://testes/` (`Progresso.arquivo`). Antes tudo ia para o mesmo lugar, e todas as cópias do projeto usam a mesma pasta do Godot: o robô da história, rodado em qualquer uma, gravava por cima do save dele. Partida começada antes disso é trazida para a pasta nova na primeira vez que o jogo abre.

## 22/12, 22h (PC de casa): período de teste da jogabilidade, em rodadas (decisão do Guilherme)
- Cada rodada é jogada por ele no Campo de prova; a seguinte só começa com o ok dele. Rodada 1: fôlego, andar, correr e esquivar. Rodada 2: duas formas de lutar (mãos e cajado), cada uma com combos e magias próprias; magias que saem no toque e mexem no mundo (dinâmica do Small Magic, https://smallmagic.app/, sem copiar nada), animadas com o exagero de Demon Slayer. Rodada 3: o cajado sendo aprimorado. Depois: história e ordem dos fatos, e o Lio novo (meta de rosto: o retrato do avô).
- Efeitos: o estilo dos dois vídeos aprovados (`contexto/referencias/lio_estilo_efeitos_*_22-12.jpg`), com o exagero da imagem de Demon Slayer. Só referência de clima e ritmo; nada copiado.
- Fôlego (`scripts/player/folego.gd`, números em `movement_data.gd`): 100 no total; esquiva curta gasta 30, rolamento 45, disparar 10 por segundo. Volta depois de 0,9 s sem esforço. Esgotado, só esquiva e dispara de novo com 35. O gigante de luz não cansa. A barra só aparece quando o ar começa a faltar.
- Esquiva em quatro direções: passo curto para os lados e para trás, rolamento para a frente. O corpo anda o que a própria animação anda (`resources/player/deslocamento.json`), para o pé não escorregar.
- Animações de andar, correr, disparar, passos de lado e para trás, descanso, cansaço e esquivas saem da biblioteca Mesh2Motion (CC0), convertida para o corpo do Lio por `blender/lio_captura.py`. Os arquivos usados estão em `blender/dados/movimentos/`. A maior parte é feita à mão por animadores; não é gravação de gente. Quando o Lio novo chegar, basta gerar de novo.
- Cenário (Guilherme, 22h40): dois tipos de lugar. Fechado, para caminho e história; aberto (clareira, campo, pátio), para as lutas, com espaço para as magias grandes e para o chão, o capim e as pedras reagirem. A passagem de um para o outro já avisa que vem combate.
- Magias (Guilherme, depois da rodada 1): nada de segurar o botão para crescer. Cada magia tem níveis: começa contida e, conforme é aprimorada ao longo do jogo, fica maior e mais exagerada. O traço da animação é a referência de Demon Slayer (fitas largas em camadas que envolvem o corpo e o golpe, bordas que estouram), com desenho e cores do Lio.
- **Jeito de trabalhar (22/12, depois de "Está sendo criado coisas ruins"):** nada novo de magia, golpe ou arena até o contexto estar fechado com ele. Cada coisa vira primeiro uma amostra curta em vídeo; só com a aprovação dela o resto é montado.
- Movimento do Lio: pesado e realista (escolha dele). Ele ganha velocidade aos poucos, freia com o corpo, perde velocidade na curva e anda para onde o corpo aponta. Lutando ou mirando, responde mais rápido. Números em `movement_data.gd`.
- **Escala dos poderes (Guilherme):** Luz no topo (família do Lio, no lugar do fogo), Sombras em segundo (o chefe), depois os domínios dos mestres. Luz e Sombras extraem o poder dos outros magos; as Sombras querem a Luz. O dom de mesclar saiu. Detalhes em `docs/LIO_SETE_DOMINIOS.md`; onde a bíblia, a história completa ou o roteiro disserem "mesclar", vale isto.

## 22/12, 23h25: a noite de trabalho (decisões do Guilherme)
- Nesta noite caem três regras: esperar o ok dele a cada amostra, não mexer no corpo do Lio e não criar magia, golpe ou arena. O resto continua valendo.
- **Lio tem uns 40 anos**, forte, acostumado a caçar, cortar lenha e lutar. O grisalho fica; a fragilidade sai: coluna ereta, passada larga, nada de cajado usado como bengala.
- **Armas:** tecla 1 puxa o cajado, tecla 2 o guarda nas costas e libera as mãos (direcional no controle). Troca rápida, no meio do combo, com golpe próprio. F é o feitiço leve e G o pesado, no toque, cada um com recarga. Os do cajado vêm da runa equipada; a roda do mouse troca a runa.
- **Recusado:** cravar o cajado no chão e chamá-lo de volta.
- **Provisório, fácil de trocar:** a primeira magia das mãos parece fogo, com um dourado estranho que ninguém explica; o mestre do Vau continua com a Travessia.
- Som e trilha ficam para o fim, com ele. Nada vai para o `main`; o PR 1 não é juntado.

- **Duas armas (23/12):** teclas 1 e 2 (direcional no controle); diante do inimigo a troca já sai batendo (Saque e Guarda e chuta) e o combo continua com a outra arma. F leve, G pesado, cada um com o seu descanso; acertar golpes apressa. A concentração saiu.
- **Fraqueza que se vê (23/12):** casca de pedra = mãos (o cajado resvala com faísca; os punhos racham as placas, que acendem e caem, e ele fica tonto). Corpo de fumaça = cajado (o punho atravessa). Com a guarda aberta o cajado fere quase o dobro.
- **Aviso dos golpes (23/12):** um brilho na garra um instante antes; roxo é golpe comum, vermelho derruba.
- **Monstros (23/12):** Caminhante Sombrio, Caminhante de Casca, Caminhante Antigo, Vulto e Bruto das Sombras, da folha de criaturas aprovada. O Rastreador e a Aparição ficam para depois.

### A aldeia queimada e o mestre do Fogo (propostas do Claude, feitas em 23/12; a confirmar com o Guilherme)
- **Regra do fogo:** raiz roxa fecha de novo se for cortada e só abre com fogo. Quem ensina é o cenário: um braseiro caído com as raízes mortas viradas para fora.
- **Três enigmas sem texto:** 1) as raízes da passagem; 2) o fio de resina que escorreu do barril leva o fogo até a corda, a pedra cai e a grade sobe (um barraco ao lado mostra a mesma tranca já queimada); 3) três braseiros com um gesto entalhado, acesos na ordem do templo, que uma menina desenhou no chão da casa que não foi queimada. Fora da ordem o vento apaga tudo e as sombras escutam.
- **Segredos:** quatro baús, um atalho que só se destranca do lado de lá, a casa da menina e a boneca de pano com capuz.
- **O Forjador:** o ferreiro que fechou o portão, queimou as casas dos doentes e virou brasa. Ferro no corpo: só as mãos racham; depois o cajado castiga. Quase não se dobra, e quando volta a si queima o que estiver em volta. Na metade da vida o chão abre em três fendas.
- **O que ele deixa:** a runa da Chama. As últimas palavras apontam para a cor dourada do fogo do Lio ("Só vi um assim. Uma vez.") sem dizer de quem.
- **Pintura da forja:** sete figuras e duas mãos puxando algo do peito delas; a de cima é dourada, a de baixo roxa. É a primeira pista de que Luz e Sombras fazem a mesma coisa.
- **Saída:** a runa abre as raízes da estrada velha, a noroeste, rumo ao Moinho.

### O Lio novo (23/12)
- **Ferramentas (Guilherme, 08h45):** só o que é livre para uso comercial. MPFB/MakeHuman para corpo, rosto, cabelo e barba; Handcraft para as mãos; mesh-2-hair só se a cabeça vier de imagem. **Nada de MetaHuman nem do Humanoit.**
- **Traje e postura (Guilherme, 08h40):** a meta é `contexto/referencias/lio_traje_postura_23-12.png`: homem reto, peito aberto, capuz caído nas costas, faixas nos antebraços e canelas, corda, bolsas, botas de couro. A curvatura de velho saiu de todas as animações (`lio_captura.py`, `ALTIVO`).
- **De onde vem cada parte:** corpo e rosto, malha do MakeHuman esculpida (`lio_rosto.py`); capuz, tecido solto calculado no Blender (`lio_cachecol.py`); roupa e couro (`lio_traje.py`, `lio_textura.py`); cabelo, barba e sobrancelhas, fios do MPFB penteados para o Lio (`lio_mpfb.py`); dedos, Handcraft (`lio_maos.py`). As criaturas continuam com as garras delas.
- **O gerador de imagens local não foi usado** no Lio: baixou só em parte e não fez falta.
- **Proposta do Claude, a confirmar:** a luz de contorno discreta no Lio (`luz_do_lio.gd`), para ele não sumir na noite azul.
- 23/12, golpes e conjurações do Lio: o corpo vem de movimentos de gente de verdade (captura da Carnegie Mellon, livre para uso comercial), ajustados ao Lio em `lio/blender/lio_golpes.py`. Cajado sempre nas duas mãos, a pegada corre pelo cabo para alcançar mais longe. Cada feitiço das mãos tem gesto próprio: rajada é uma palmada com a passada inteira; explosão ergue a perna e os braços, pisa e se escancara.
- 23/12, passagem entre golpes: não se misturam mais duas animações; a diferença entre a pose da tela e a do golpe novo se desfaz em 0,15 a 0,2 s (`emenda_pose.gd`). O corpo anda o que a animação anda e, se o inimigo está longe, dá um bote que chega junto com o golpe.
- 23/12, fitas de magia: nos golpes elas só aparecem na hora do corte e são estreitas nos punhos, para não esconder o corpo.

### Conjurações feitas no Blender (23/12)
- **Guilherme, 19h47:** "Acredito que é melhor montarmos as animações todas pelo blender. E só importamos essa animação conforme o ataque ou conjuração". Corpo, dedos, fogo, letras, fitas e pedras são animados no Blender (`lio/blender/conjuracoes/`) e saem prontos em `lio/assets/conjuracoes/`; o Godot prende a peça à mão, acende as luzes e toca na hora.
- **Qualidade:** Baixa e Ultra saem da mesma animação (`PecaConjurada.qualidade`). A Baixa guarda a forma e usa folhas menores, menos camadas e menos brasas.
- **Proposta do Claude, a confirmar:** a Chama nova só vale no Campo de prova, no lugar da Ruptura (G com a runa da Chama). A história continua com a Ruptura até ele dizer se a Chama entra no lugar dela. Queda, Cheia, Grito e o Mago de Luz são os mesmos feitiços com a aparência nova, então valem em todo o jogo.

### Lio novo no jogo (24/12)
- **A roupa sai direto do modelo do Blender**, peça por peça, com os mesmos pesos de osso; nada de malha refeita à mão. A trama do tecido não vai para as folhas de textura: o sombreador a repete no tamanho certo, por isso ela continua nítida de perto.
- **Tons conferidos com número, não no olho:** foto no Godot com a mesma câmera e as mesmas luzes do Blender, comparando a luz de cada peça. Daí saíram os reflexos mais fracos no couro (0,76) e o pano sem brilho na beira.
- **Fios mais finos que um ponto da tela** usam as amostras do MSAA (até um quarto de ponto) em vez de transparência, que o Godot ignora em material recortado.
- **Saia por conta do jogo, não da animação:** as animações gravadas giravam a frente da saia até 170 graus para cima com a coxa erguida. No Lio novo, o pano parte da forma de repouso, cai com peso e contorna coxa, canela e quadril a cada quadro (cerca de 0,6 ms). Sem balanço solto: o pano pesado segue o corpo em vez de quicar.
- **Sombra com malha simples:** a casa e o Lio novo punham 17 milhões de triângulos por quadro só nos mapas de sombra. Agora as peças pesadas não fazem sombra, e uma malha simples, que a tela não mostra, faz no lugar: ela foge no máximo 1,2 cm da peça no cenário e 2 mm no Lio. Sobraram 1,9 milhão. O fogo da casa só refaz a sombra com o Lio ou a câmera lá dentro. Refazer: `lio/blender/sombras/sombras.py` e `lio/blender/roupa_jogo/fontes/sombra.py`; quem pesa: `lio/testes/ContaMalhas.tscn`.
- 23/12, ordem de trabalho (Guilherme): primeiro o Capítulo 1 jogável do começo ao fim, com o sonho da mãe e o senhor em pessoa; depois correções e regravação só do que mudou. Os outros reinos e as cenas em vídeo do Blender ficam para depois.
- 23/12, sonho da mãe jogável: é a mesma aldeia do mestre do Fogo, 35 anos antes, na noite em que queimou. O jogador é o menino, de mãos dadas com a mãe; o que passa na fumaça é o vulto do mestre do Fogo. O rosto dela nunca aparece: ele não consegue lembrar.
- 24/12, ordem de trabalho (Guilherme): primeiro terminar o Lio novo no jogo, depois continuar com o cenário. Por isso a correção das sobrancelhas do Lio atual sai da fila e a regravação do vídeo espera o Lio novo.
- 24/12, baús (Guilherme): guardam experiência, poção de cura ou runa que aumenta a vida ou a barra de especial. Mercador vende equipamentos que ajudam nos atributos e na vida; artefatos perdidos pelo mapa complementam a história. Detalhes propostos, a confirmar, em `docs/LIO_MERCADOR_BAUS_E_ARTEFATOS.md`.
- 24/12, mercador, runas e baús (Guilherme): mercador só a partir do Capítulo 2; baús já no Capítulo 1; runas espalhadas pelo jogo, cerca de 6 para a vida e 6 para o especial, em dois conjuntos de 3 que aumentam a barra em duas partes; tudo equilibrado. Números propostos pelo Claude em `docs/LIO_MERCADOR_BAUS_E_ARTEFATOS.md`.
- 24/12, capítulo em partes (ideia do Guilherme; divisão proposta pelo Claude): a estrada vira três cenários (mata, lago com cabana, templo). A troca é numa porta, passagem estreita ou cena; o próximo carrega durante o jogo, a tela de carregamento só aparece se ele não estiver pronto, e o anterior sai da memória. Cada lugar de luta com 25 a 28 m livres.
- 24/12, lago das três candeias (proposta do Claude, aguardando a opinião do Guilherme): cenário próprio (`lio/blender/casa/lago.py`, região `lago`), praia de 26 m, casa de barcos com azeite e bilhete, pesqueiro, ilha e cabana. Três candeias; com duas a água baixa e mostra o caminho da ilha, com três o da enseada. Três lutas marcadas; a última traz o Primeiro Afogado. Quem sai no meio volta de onde parou (`Capitulo1.marcar`).
- 24/12, equilíbrio: poção verde (cura tudo, limite 2, tecla T), erva cura 40 com limite 5, Runa da Vida no baú do atalho da aldeia (3 runas = +25 de vida), golpes à venda somam 4.040 de experiência. Quem cai numa luta recomeça com as ervas e poções que tinha.
- 24/12, sonho (Guilherme): o sonho do Capítulo 1 passa a ser breu com lanterna, vilarejo em chamas, perseguição por um monstro gigante de sombra roxa, salto para a mãe e queda no buraco, no caminho entre a cabana do velho e a casa. Lio é o menino e o rosto da mãe fica na sombra. Substitui a corrida de mãos dadas de 23/12, que fica guardada. Detalhes propostos em `docs/LIO_SONHO_NOVO.md`.
- 24/12, testar uma cena: grava em `user://testes/`, nunca na partida (`Progresso.ensaiar`). Trecho novo na lista: uma linha em `CENAS`, no `mundo.gd`.
- 24/12, mata em cenário próprio (proposta do Claude, aguardando a opinião do Guilherme): `lio/blender/casa/mata.py`, com o campo da caça, a trilha que se divide duas vezes (pilhas de pedra do senhor apontam o caminho), dois baús fora da rota e a vigília: por quase dois minutos ele busca lenha para o fogo não apagar enquanto olhos roxos rondam. Não há luta, porque o primeiro encontro continua sendo no lago.
- 24/12, poder das armas (Guilherme, "exatamente como os primeiros GOW"): um só Feitiço (F), do cajado ou das mãos. O cajado e as mãos têm 3 níveis; a experiência entra aos poucos, segurando E, e cada nível abre três combos de uma vez e muda o desenho das magias. Acabaram os golpes comprados um a um, a tecla G e os feitiços leve e pesado: o antigo leve sai dentro dos combos. Quem já tinha comprado golpes recebe a experiência de volta.
- 24/12, números propostos pelo Claude, a conferir jogando: nível 2 custa 300 e nível 3 custa 900 (o Capítulo 1 dá cerca de 1.150); Mago de Luz 600 e 1.500. Cajado 10% mais lento e 15% mais forte; mãos 12% mais rápidas e 5% mais fracas. Magia dentro do combo fere metade da que sai no F.
- 24/12, runas: cada uma é um aro de letras aceso na madeira; o mercador (Capítulo 2) aumenta a força dela com cinza de sombra (mais dano, menos espera). O desenho da magia vem do nível do cajado.
- 24/12, Mago de Luz: 2,2 vezes a altura do Lio (antes 3,4). F chama o Juízo do céu no lugar da chuva de lanças. Nas visões do templo ele continua como era.
- 24/12: a subida do templo virou um cenário próprio, `montanha` (`blender/casa/montanha.py`, `scripts/historia/templo.gd`), carregado ao sair do lago; a região `jornada` deixa de ser usada na história. Dois patamares com luta, mirante e ermida fora do caminho (baú e papel em cada um).
- 24/12: depois do primeiro fogo, as sombras cercam o pátio e as quatro piras só pegam com o feitiço das mãos. Enquanto houver pira apagada, vem outra leva daquele canto; a pira que acende empurra quem está perto. Dois papéis novos (menina no mirante, senhor na ermida) dão a dica. Ideia minha, aguarda a opinião do Guilherme.
- 24/12: no Campo de prova o Lio começa no nível 1 com experiência de sobra, para subir cada nível no caderno e ver a diferença.
- 24/12, 13h (Claude): barranco do lago virou rampa nas duas pontas da travessia (o jogador automático prendia ali); luz final da montanha calculada e um luar a mais em cada patamar. Medida do capítulo pelo jogador automático, pulando as cenas: 29 min (até a fogueira 7,8; lago e cabana 5,7; montanha 4,7; aldeia 7,6; Mestre 3). Estimativa para uma pessoa: perto de 1h15 com as cenas; falta medir com alguém jogando.
- 24/12, 13h35 (Claude): medida melhor do capítulo, com as cenas, a leitura dos papéis e a câmera de gente (`--historia --joga`): 41 min. A estimativa de 1h15 estava otimista; o provável para uma pessoa é de 55 a 70 min. Faltam uns 10 a 20 min de jogo para a meta.
- 24/12, carvoaria (proposta do Claude, sem ok do Guilherme): etapa CARVOARIA entre CABANA e TEMPLO, região `carvoaria` (DX 2800, `blender/casa/carvoaria.py`, luz em rascunho de 6 amostras, sem sombra.dat, visual não conferido em foto). Partida salva antiga continua de onde estava (`SALVO_ANTES`). Treino ganhou a lição dos dez golpes sem parar.
- 24/12, 16h44, final do jogo (proposta do Claude, **aprovada pelo Guilherme**: "Isso!"): ao vencer o mago das trevas, a Luz toma também a sombra, e ela vai para o cajado do Lio como uma runa preta que nunca acende. As criaturas acabam, porque nasciam da magia dele. O Lio guarda a sombra e não a usa. Última cena: ele serve duas tigelas, a runa preta pisca uma vez e a tela escurece; fica a porta aberta para outra guerra. Passar para `docs/LIO_HISTORIA_COMPLETA.md` (viradas 7 e 8) quando os ramos forem juntados.
- 24/12, história (Guilherme): cada mago conta a **sua versão da mesma noite**, espalhada no cenário da aldeia dele; exploração; a história vem antes do cenário.
- 24/12, as sete versões (Claude, a confirmar), em https://claude.ai/artifact/Fa2ag7qE8vDvynrRjzViCH: a noite é a do templo; as versões não batem e cada aldeia desmente a anterior; o segredo é a véspera, quando Gaspar e Abel comeram juntos e mentiram um ao outro (Gaspar calou que chamou os cinco, Abel calou a sombra nos presentes). O final junta a runa preta aprovada às 16h44 com o amanhecer da sexta versão. Quando aprovado, copiar para `docs/LIO_HISTORIA_COMPLETA.md`.
- 24/12, história (Guilherme): **contar por cenário e interação, não por escritos**, e sem parecer cópia de Uncharted. Substitui os papéis de moradores e as cartas em cada casa.
- 24/12, como ficou (Claude, a confirmar): cada aldeia tem uma interação própria (brasa, água, lanterna, fio, corda, espelho) e uma lembrança feita da magia do mago, em que Lio anda e acha o que está fora do lugar; no máximo um escrito curto por aldeia; a carta da mãe é a única longa. Sai o jantar da véspera: os dois amigos mentem na roda de pedra do Vau, e o cajado racha ali. Lio enrola a linha azul no pulso e no fim a amarra na porta de casa.
- 24/12, enigmas (Guilherme): **os enigmas são ligados à história** dos magos.
- 24/12, como ficou (Claude, a confirmar): resolver um enigma é descobrir o que alguém fez ali. Lago: a mãe apagou as candeias para prender as criaturas. Carvoaria: a fumaça mostra o presente de Brás. Montanha: o fogo sai da pira de Brás para as outras quatro, sem poder nas mãos. Templo: 15 pedaços. Carvalhal: a brasa, três gestos e os braseiros. Nas outras aldeias, o poder ganho em uma abre o enigma da seguinte (regra dele de 22/12).
- 24/12, ajuda nos enigmas (Guilherme): **a luz ajuda Lio**, comentando algo ou indo até o objetivo. Como fica (Claude, a confirmar): primeiro uma frase curta, depois voa até o objeto; no Carvalhal ela está na rachadura e o cajado brilha perto do que falta; entre a Alta e o Olmo ela se cala e a linha azul da mãe a substitui.
- 24/12, 17h11 (Guilherme, no cartão): **"Pode construir"** o Carvalhal com a brasa e os enigmas novos, pela ficha `docs/LIO_FICHA_CARVALHAL.md`, juntando antes as duas versões do capítulo.
- 24/12, sonho novo, escolhas do Claude ao fazer (trocar é fácil): quem é alcançado pela Sombra não morre, a tela escurece e ele volta alguns passos; o salto sai sozinho na beira, ou antes, com a esquiva; no meio da rua a câmera mostra por dois segundos a Sombra atrás dele; as vozes (mãe e gritaria) são sintetizadas e provisórias, o som final é com o Guilherme.
- 24/12, conversa com o senhor (Claude, por causa do sonho novo): "Eu caio, e ela me chama lá de cima." / "E nunca se perguntou por que ela deixou você lá e voltou para o fogo?" / "A aldeia cheia daquilo, e nenhuma olhou dentro do carvalho. Acha que foi sorte?"
- 24/12, textos da conversa com o senhor (Claude): vieram como proposta da outra conversa (ramo `claude/project-thread-1rl41b`, 76889f4) e já estão no jogo; o Guilherme ainda não os aprovou.
- 24/12, sonho novo (Guilherme): **aprovado** como está no jogo e no vídeo `lio_sonho_novo.mp4`. Vozes continuam provisórias até a etapa do som.
- 24/12, história (Guilherme): **o Capítulo 1 é sem poderes.** Lio não é mago ainda; só luta com o corpo e o cajado. O fogo vem do chefe (o Forjador), no fim do capítulo, e com ele as conjurações de fogo. O único poder que é dele é a **Luz**.
- 24/12, história (Guilherme): **a luz que guia o Lio é o avô dele**, que se transformou naquilo para o mago das trevas não ter o seu poder e para Lio ser capaz de derrotá-lo. O gigante de luz em que Lio se transforma também é o avô. Substitui "Inês virou a luz". Continua segredo para o jogador até perto do fim.
- 24/12, templo (Guilherme): a visão só vem depois de um enigma, montar as imagens dos magos; depois a luz conta alguma coisa e pede que ele a siga. Ninguém aprende feitiço ali.
- 24/12, como ficou no jogo (escolhas do Claude, fáceis de trocar): sete pedaços de pintura caídos no templo; na aldeia, um archote (tocha) no lugar da magia; os três braseiros acesos na ordem das pinturas chamam o Forjador, que responde a marteladas de dentro da forja; a luz se esconde na rachadura do cajado perto do fogo dele e volta depois da luta; o fogo dele fica dourado na mão do Lio; as quatro conjurações são ensinadas ali e uma última leva de criaturas serve para usá-las.
- 24/12, chefe sem feitiços (Claude): vida 1150 para 860, postura 190 para 165, casca 190 para 150, dano 1,35 para 1,2; quem cai recomeça com pelo menos duas ervas.
- 24/12, **a decidir com o Guilherme**: o que aconteceu com Inês, a mãe, agora que a luz é o avô; e de quem é a voz da luz (hoje é provisória). As viradas 4 e 7 de `docs/LIO_HISTORIA_COMPLETA.md` dependem disso.
- 24/12, história (Guilherme): **a mãe** deixou Lio escondido e levou o mago das trevas para longe. Foi morta por ele, e o avô tentou ajudá-la. Lio só descobre perto da última fase, nos escritos que ela deixou no lugar onde morreu.
- 24/12, história (Guilherme): **a luz** é uma magia que o avô conjurou antes de ser tomado pelas trevas: ele se transformou em luz para sempre e guia Lio até a derrota do mago das trevas. Lio descobre quem ela é.
- 24/12, história (Guilherme): **o chefe do Carvalhal é o mago do fogo**, o primeiro que Lio enfrenta. O fogo é só o poder dele, não a origem do Lio. São sete magos com poder a tomar, além do avô (luz) e do mago das trevas: **quatro poderes vão para o cajado e três são só das mãos**.
- 24/12, leitura do Claude, a confirmar: cajado = Chama, Peso, Travessia e Voz; mãos = Reflexo, Guarda e Remendo. Com isso a rajada e a explosão de fogo saem das mãos.
- 24/12, templo (Guilherme): enigma mais difícil, com mais pedaços; nenhum objetivo escrito no alto, a luz leva e o jogador explora; Lio não pode ser teletransportado: vê as pinturas prontas, a luz o conduz andando até o pátio e só ali a cena entra; cada mago com a sua cor, o das sombras toma todos menos o da luz, contado de modo discreto, que quase passe despercebido.
- 24/12, narrativa (Guilherme): a história é boa, mas está mal contada nas cenas e nas falas; a passagem pelo Carvalhal está sem sentido.
- 24/12, poderes (Guilherme): "Eu acho até que são muitos poderes." Proposta do Claude, a confirmar: os sete magos ficam na história, mas só quatro dão poder novo (cajado: Fogo, Peso e Voz; mãos: Guarda) e a Luz vem no fim. Os outros três (Travessia, Reflexo, Remendo) contam a história e melhoram o que ele já tem, sem botão novo.
- 24/12, poderes (Guilherme): "Não gostei do poder na mão. Pensei em poderes próximos ao vemos em filmes. Como senhor dos anéis, warcraft". Substitui a proposta anterior. Proposta nova do Claude, a confirmar: mãos só para luta corporal; magia toda no cajado: Fogo, Tempestade (raio), Gelo e Força (onda e arremesso sem tocar), e a Luz no fim. Só o clima dos filmes, sem copiar nome, personagem ou efeito.
- 24/12, poderes (Guilherme): "Mudaria gelo e força". Fogo e Tempestade ficam. Proposta do Claude para os outros dois, a confirmar: Natureza (raízes e árvores; explica as raízes roxas, que são ela tomada pelas trevas) e Espíritos (os guerreiros mortos das aldeias lutam ao lado dele). Reservas: Terra e Água.
- 24/12, poderes (Guilherme): recusou Gelo, Força, Natureza e Espíritos. "Quero mais. Pelo menos 2 para cada. Mãos e cajado." Ou seja, **pelo menos dois poderes no cajado e dois nas mãos**, no clima de filmes de magia; vale sobre o "não gostei do poder na mão". Cajado: Fogo e Tempestade. Mãos, proposta do Claude a confirmar: Arcano (lâminas e círculos de símbolos) e Dreno (rouba a vida do inimigo). A Luz vem no fim.
- 24/12, poderes (Guilherme): além dos quatro, o especial **mago de luz**, que é o avô. No lugar do Dreno, "algo que envolva sangue, mas que não cure": **Sangue**, nas mãos. Proposta do Claude: leve = lâminas de sangue que deixam o inimigo sangrando; pesado = o sangue dos inimigos marcados explode em espinhos. Não cura e não custa vida. Arcano não foi recusado, falta o sim dele. Lista: cajado Fogo e Tempestade; mãos Arcano e Sangue; especial Luz.
- 24/12, poderes (Guilherme, palavras dele): "Lembra que não terá leve e forte. Só terá magias que se aprimoram quando lio uma o cajado e suas mãos. Poderes ligados ao combate e 1 conjuração especial". **Substitui os feitiços leve (F) e pesado (G)** do pedido de 22/12. Leitura do Claude: a magia sai nos próprios golpes e cresce conforme ele usa cada arma; uma só conjuração especial. A confirmar: "uma" = usa ou une (juntar cajado e mãos), e se a conjuração é o mago de luz ou uma por poder.
- 24/12, poderes (Guilherme): era "**upa**": as magias se aprimoram quando Lio sobe de nível o cajado e as mãos, com a experiência gasta no menu (Tab), e não pelo uso nem por juntar as duas. Leitura do Claude: uma conjuração especial só, o mago de luz.
- 24/12, poderes (Guilherme): "Lio aprimorará o cajado e mãos como é feito nos gow antigos". Leitura do Claude: cada arma tem uma barra de nível no menu; ele despeja a experiência nela, aos poucos, e cada nível libera golpes novos, mais dano e a magia maior. Substitui a compra de combo por combo e os preços separados. Só a ideia do sistema, com visual e nomes próprios.
- 24/12, roteiro (**propostas do Claude, a confirmar com o Guilherme**), em `docs/LIO_HISTORIA_COMPLETA.md`: o que liga as batalhas é o rastro da mãe, uma linha azul com o mesmo nó; cada mago tomado a deixou passar; o senhor da casa é o avô com o rosto de outro homem; Lio acha que a luz é a mãe até a Alta; o mago de luz aparece já no Vau; o mercador é a menina do Carvalhal, adulta. Poderes por mago: Brás (Carvalhal) Fogo, Sancha (Santa Pedra) Arcano, Aldara (agora na Ribeira) Sangue, Anselmo (Alta) Tempestade; Bento, Dinis e Iria (agora no Olmo) não dão poder novo de arma.
- 24/12, Capítulo 1 (**propostas do Claude, a confirmar**), em `docs/LIO_FALAS_CAPITULO_1.md`: o chefe se chama Brás, e a doença da aldeia era ele; o templo passa a ter 15 pedaços; na visão, a mãe atravessa o pátio e o avô vira luz ao fundo, sem ninguém comentar; o capítulo acaba com a linha azul na estrada ("Ela passou.").
- 24/12, história (Guilherme): **são sete magos no total**: o avô (luz), o mago das trevas e mais cinco. Corrige a leitura anterior ("sete além do avô e do mago das trevas").
- 24/12, história (Guilherme): uma **relíquia do avô** faz Lio virar o mago gigante, e vem no **Capítulo 3**. Proposta do Claude: é a ponta que falta no cajado, no túmulo da filha de Abel, no Vau.
- 24/12, história (Guilherme): aprovado que Lio imagine que a luz é a mãe, e no fim não é.
- 24/12, mercador (Guilherme): sem explicação nenhuma; está sempre lá para ajudar. Cai a proposta de ele ser a menina do Carvalhal.
- 24/12, o senhor da casa (Guilherme): pode ser alguém que complementa a história; ele não definiu quem. Cai a proposta de ser o avô com outro rosto. Proposta do Claude, a confirmar: Tomé, o recadeiro das aldeias, que bateu nas cinco portas na noite da enchente; as folhas dele aparecem em cada aldeia.
- 24/12, os cinco (Claude, a confirmar): Brás/Carvalhal/Fogo, Sancha/Moinho/Arcano, Aldara/Ribeira/Sangue, Anselmo/Alta/Tempestade, Iria/Olmo/Memória, esta sem arma nova. Vau era a aldeia do avô e Santa Pedra, a de Abel. Substitui a lista da proposta anterior.
- 24/12, história (Guilherme): o mago que não dá magia de luta ao Lio é o **último** a ser enfrentado, e vencê-lo dá acesso ao castelo do mago das trevas. Proposta do Claude: Abel apagou da memória de todos onde fica o castelo; com a Memória de Iria, ele aparece.
- 24/12, poderes (Guilherme): ao receber cada poder há uma **animação**: a magia entra no cajado ou nas mãos e transforma Lio; depois surge um **texto dizendo o poder adquirido**. Ordem, sinais e textos propostos pelo Claude em `docs/LIO_HISTORIA_COMPLETA.md`, "A cena de receber um poder".
- 24/12, história (Guilherme): **não aprovou** a história do mago das trevas que perdeu a filha na enchente. No lugar: o mago da luz e o das trevas, os dois maiores, fizeram um **pacto de amizade**, e o das trevas, por **ganância**, quis reverter. Referência dele: o anime dos sete pecados capitais, só pelo clima; nada copiado.
- 24/12, como ficou o pacto (Claude, a confirmar): os dois tinham toda a magia, repartiram com cinco aldeias e juraram nunca levantar a mão um contra o outro; o cajado foi feito pelos dois e rachou quando Abel quebrou a palavra. Por isso o avô não pode lutar contra ele, e Lio pode. Abel mandou um presente a cada um dos cinco, com sombra dentro. Tomé, o recadeiro, levou os presentes sem saber. Saem a filha, a enchente e as cinco portas.
- 24/12, história (Guilherme): contar os **antepassados** do mago da luz e do das sombras: dois lados que viviam em guerra, até os dois entrarem em consenso para não acabarem sozinhos e com o mundo. Podia ser anjos e demônios ou outra coisa.
- 24/12, como ficou (Claude, a confirmar): **povo do Dia e povo da Noite**, que disputavam o céu; Gaspar e Abel são os últimos de cada um; o pacto fez o dia e a noite se revezarem. O gigante de luz e a sombra gigante do sonho são as formas antigas dos dois povos. No Capítulo 1 a lenda é contada num teatro de sombras na parede da casa do senhor.
- 24/12, as cinco magias (Claude, a confirmar, depois da pergunta dele): nasceram no pacto, da mistura de Luz e Sombras; cada uma é metade de cada. Abel corrompe alimentando a metade de sombra; Lio liberta devolvendo a da luz, e por isso o fogo fica dourado por dentro.
- 24/12, as cinco magias (Guilherme): cada uma tem algo ruim se for só luz e algo ruim se for só sombra. Foram criadas em consenso, e nenhum mago vai para um lado por vontade própria, a não ser por um dos dois magos (luz ou trevas).
- 24/12, consequências (Claude, a confirmar): os cinco são vítimas, não traidores; Lio devolve o equilíbrio em vez de encher de luz; no fim ele também poderia fazer um dia sem fim, e recusa. O jogo acaba com o amanhecer e o anoitecer.
- 24/12, aldeias e magos (Guilherme): os magos que Lio enfrenta e as aldeias devem mostrar o desequilíbrio das magias (só luz, só sombra).
- 24/12, como fica (Claude, a confirmar): a aldeia mostra a magia só com a sombra; a batalha passa por só sombra, só luz (a luz do cajado empurra demais) e equilíbrio; vencido o mago, a aldeia muda na frente do jogador. No Carvalhal: fogo escuro que não aquece, geada e cinza como neve; Brás de ferro preto e, na segunda metade, incêndio.

### Carvalhal, a brasa de casa em casa (24/12)
- Só corpo e cajado: uma luta no caminho de cada casa, uma na praça e Brás. Por isso **saíram duas lutas que existiam**: a que vinha ao errar a ordem dos braseiros e a de depois do chefe. Errar a ordem agora só apaga os braseiros.
- O único papel da aldeia é o desenho da menina. O registro e a carta saíram; a mesa do registro continua no cenário, vazia.
- Se Lio cai numa luta com a brasa na mão, ela fica no chão perto dele e é só pegar de novo.
- Fumaça das casas, lembrança de Brás e restos da fogueira no templo estão em peças simples, sem som. O acabamento vem depois.

### Lio novo na história (24/12)
- **Guilherme escolheu:** o Lio novo entra na história; o antigo fica guardado para voltar se ele não gostar.
- A troca é num ponto só: `USA_O_NOVO` em `lio/scripts/player/character_model.gd`. `false` volta ao antigo no jogo inteiro, inclusive no caderno. O `lio.glb` não mudou: dele vêm os ossos e os gestos dos dois.
- `lio_novo.glb` (144 MB) fica fora do git. Sem ele, o jogo segue com o Lio antigo, sem erro.

### Templo: as três pinturas (24/12, à noite)
- **Guilherme aprovou** a ficha `docs/LIO_FICHA_TEMPLO.md`.
- São 15 pedaços em volta do templo, e a viga do pátio, empurrada, vira rampa para dois deles. Dá para andar por fora do templo: oeste, fundo, leste e atrás do muro solto.
- Sem objetivo na tela e sem teletransporte: a luz comenta, e só depois de muito tempo parado voa até um pedaço.
- A visão dos magos mudou para o pátio, à noite, e a mãe do Lio aparece nela.
- A viga e a pedra alta só existem no templo do presente (`templo.gd`), para não mudar a lembrança do Brás.
- Defeito antigo corrigido em `batalha.gd`: na subida da montanha e na carvoaria, uma sombra jogada para fora do caminho voltava longe demais, caía do mundo e a luta não acabava.
- 24/12: lago do Capítulo 1: acender as candeias baixa a água, mas só apagando a da praia Lio atravessa, porque foi assim que a mulher fechou o caminho atrás dela. O jogo não diz quem ela é.
- O chão da enseada ganhou um piso invisível em `lago_luta.gd`: a quina de uma laje parava o Lio no meio da corrida.
- 24/12: montanha do Capítulo 1: a brasa escondida atrás do muro acende as quatro piras do pátio. A primeira é livre; as outras seguem para onde olha a figura de quem acendeu a anterior. As cinco figuras aparecem antes das pinturas, sem nome.
- As pinturas do templo só abrem depois das quatro piras; os pedaços podem ser erguidos antes.
- 24/12: carvoaria do Capítulo 1: cada monte resolvido mostra uma lembrança de Brás na fumaça (acendia com a mão; recebeu a caixa; abriu). O monte grande tem duas soluções: primeiro pelo vento, depois tapando tudo, como faz a figura. Os nomes de Brás e de quem levou a caixa não aparecem. Saíram os objetivos da tela e a folha da conta.
- Figuras de gente comum não têm auréola (`halo` em `gigante_luz.gd`).
- 25/12: o fogo que tomou Brás é frio e roxo, e a aldeia inteira arde assim. Na metade da vida dele passa a branco-dourado, a cor que Lio reconhece; quando ele cai, o fogo da aldeia volta a ser quente.
- Brás larga o martelo, que se solta da mão e fica no chão, e entrega o fogo com as duas mãos no peito. A cena é uma peça única (`cenas/recebe_poder.gd`), para servir aos outros magos.
- O capítulo termina com a luz levando Lio rio acima, sem explicar para onde.
- 25/12: o fogo frio soa oco, como respiração, sem estalo; o estalo só volta quando ele esquenta. Quando Brás cai, antes de Lio falar, a câmera mostra o calor correndo a aldeia e as janelas das três casas acendendo uma a uma, sem ninguém nelas e sem texto.
- 25/12: a dificuldade cede a quem cai, sem aviso na tela: a cada queda na mesma onda, inimigos com menos vida e dano. Brás continua com a força inteira na primeira tentativa, e Lio chega a ele com pelo menos três ervas.
- 25/12: a versão para PC fraco continua sendo o modo leve do mesmo jogo, agora com três níveis de corte que o próprio jogo escolhe pelos quadros por segundo; o modo normal não muda.
- 25/12: antes de pensar no capítulo inteiro no iPhone, uma prova curta pelo navegador mostra se o aparelho aguenta. Ela fica à parte (`lio/celular/`), usa o Lio antigo e não faz parte da história.
- 25/12: o Capítulo 1 inteiro vai para o iPhone, começando pela lenha (escolha dele: "Começar já, um lugar por vez"). O pacote inicial traz a casa, e cada lugar seguinte é baixado na vez dele. O jogo do PC não muda.
- 26/12, sonho (escolha dele: "A mãe o esconde no carvalho"): sai o penhasco. A mãe espera ao pé do carvalho, põe o menino no buraco e ele cai por dentro do tronco; ela olha lá de cima, com a Sombra vindo atrás dela. A Sombra chega aos poucos: os fogos morrem atrás do menino, um a um, até a mão dela cair na rua.
- 26/12, casa do senhor: a cena começa quando Lio passa pela porta, sem apertar nada; o senhor já está na cadeira, visível da entrada. Quando ele some, Lio procura, toca a cadeira que ainda balança e estranha. A casa cresceu para a direita: estantes, mesa de escrever e folhas espalhadas pelas paredes, pelo chão e em cordões.
- 26/12, ordem depois da casa do senhor: na volta para casa Lio vê as pegadas, e elas vão até a porta dele; dentro, descobre o diário e o mapa; apaga o fogo e fecha a casa; no caminho do portão testa o braço nos bonecos, em treino curto; e viaja. Saíram as aulas "livre" e "do ritmo" e a segunda ida à ruína.
- 26/12, mata: primeiro o acampamento e a fogueira, com lenha de uma pilha, sem catar galhos; depois a caça à lebre, a comida e a vigília, em que ele afasta os olhos do escuro com um galho aceso.
- 26/12, lago: vaga-lumes desenham o caminho até a candeia seguinte, e o objetivo diz qual é. Lutas com metade dos inimigos.
- 26/12, gestos de comida refeitos sem depender do lio.blend: `lio/blender/cozinha/mesa.py` grava `mesa_lio.glb`.
- 26/12: menos inimigos no capítulo inteiro, cerca de metade (ele reclamou duas vezes). A brasa só se apaga com o vento, nunca na luta.
