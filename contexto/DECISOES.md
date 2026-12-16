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
- **Mago v3 (protótipo, 15/12/2026):** velho de barba, facetado, segundo a imagem em `contexto\referencias\`. O script fica em `blender\prototipo\` para o `construir.bat` não trocar o mago do jogo antes da aprovação.

## Próximos passos (para a conversa nova)
1. **Colocar o mago v3 no jogo** (depois do ok do Guilherme): `blender --background --python blender\prototipo\mago_v3.py -- <pasta>` gera `mago_v3.glb`. Mover o script para `blender\mago.py`, gerar `models\mago.glb` e `models\mago.js` (`window.MAGO_GLB='<base64>'`) e publicar.
   - As sombras pintadas são cor por vértice (`COLOR_0`). O `buildWizGLB` cria materiais próprios, então precisa passar `vertexColors:true`, senão elas somem.
   - Normais são facetadas: o `skinOutline` empurra pela normal e pode abrir frestas no contorno; usar normais suavizadas só para ele.
   - Os materiais `Coat*`, `Hat*`, `Boot*`, `Ring*`, `StaffClaw`, `StaffBand` já seguem o `applyLook`. O jogo troca o cristal por um próprio (raio .13).
   - Prévias de conjurar, andar e cair conferidas no Blender; no jogo ainda não.
2. **Cenário:** Guilherme achou menos bonito que antes; quer mais detalhes em arbustos e pedras. Baixa e Média (`LOWQ`) cortam bastante vegetação; rever essas quantidades.
