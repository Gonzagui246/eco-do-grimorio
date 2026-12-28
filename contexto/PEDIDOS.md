# Pedidos de Guilherme

| Data | Pedido | Status |
|---|---|---|
| antes de 14/12/2026 | Passar o jogo de 2D para 3D em terceira pessoa | feito |
| antes de 14/12/2026 | Tela cheia no iPhone | feito |
| antes de 14/12/2026 | Fases | feito, depois rejeitado (ver DECISOES) |
| antes de 14/12/2026 | Mapa semiaberto | feito |
| antes de 14/12/2026 | Tirar os textos grandes da tela | feito |
| 14/12/2026 | Usar o Blender da máquina para gerar o mago | feito |
| 14/12/2026 | Tudo local, inclusive o jogo (economizar créditos) | feito (construir.bat / jogar.bat) |
| 14/12/2026 | História e missões que envolvam o jogador | história escolhida; missões em proposta |
| 15/12/2026 | Animações e mapa pelo Blender; mais efeitos e realismo com modelagem 3D em camadas | feito: mago v2, cenário em camadas, bloom, sombras, grama, neblina, impactos. Falta avaliar no navegador do PC |
| 15/12/2026 | PC como referência de qualidade; ambiente claro com cores fortes | registrado em DIRECAO |
| 15/12/2026 | Rejeição do esquema de fases (3 clareiras + portal) | registrado; proposta de áreas abertas pendente |
| 15/12/2026 | Economizar créditos | regra no CLAUDE.md |
| 15/12/2026 | Registrar todo o contexto na pasta do jogo | feito (CLAUDE.md + contexto\) |
| 14/12/2026 | Reformular a jogabilidade: mago sem vestes e com cajado quebrado que evolui; mapa grande para explorar; fragmentos do cajado; equipamentos mais fortes a cada capítulo; fogueiras como checkpoint; capítulos só com título no topo da tela; mochila com desenho do mago e relíquias na tela do jogo; mapa acessível; enigmas além de combate | feito (falta rodar construir.bat para o modelo novo do mago) |
| 14/12/2026 | Menos "perdido" no mapa: cenário maior e com altura, objetivos grandes ligados à história, cutscenes, estilo RE4 (cenário acompanha a história, puzzles, monstros mais fortes, exploração), horas de jogo; rodar como programa instalado, tudo local | Capítulo I refeito à mão + cutscenes no jogo + projeto Electron feitos. Faltam: capítulos II–V no novo estilo e gerar o instalador no PC |
| 15/12/2026 | Mobs mais difíceis; magia não grudar no alvo; trilha sonora e efeitos ao conjurar; evolução e puzzles no estilo God of War antigo; continuar a mesma lógica nos próximos capítulos | feito no Capítulo I (capítulos II–V ainda por refazer) |
| 15/12/2026 | Instalar o Electron baixando pelo navegador (rede fraca) | feito: pasta electron\ + jogar_app.bat + montar_programa.bat (programa portátil) |
| 15/12/2026 | Subir a versão do PC no link, com controle de gráficos, e manter o jogo no GitHub | feito |
| 15/12/2026 | Cenário ficou menos bonito que antes (faltam detalhes em arbustos e pedras); trabalhar primeiro no protótipo do mago | mago: aguardando escolha do visual; cenário: depois do mago |
| 15/12/2026 | Mago no estilo da imagem feita no Gemini (contexto\referencias\mago_referencia_guilherme.png) | feito: aprovado e no jogo |
| 17/12/2026 | Tela cheia não abre no iPhone | feito: modo jogo ocupa a tela toda (visualViewport, safe areas, sem rolagem) quando não há Fullscreen API |
| 17/12/2026 | Mensagens de baixo (após as cutscenes) não travarem o personagem e passarem sozinhas em 10 s | feito |
| 17/12/2026 | Migrar para um jogo local no Godot, começando pelo Capítulo I: cenário, animação, história, cutscenes, trilha, otimizado; mago menos quadrado | 1ª etapa feita (mago v4, trecho do bosque jogável, prints em contexto\prints_godot). Faltam vila, cutscenes e trilha |
| 17/12/2026 | Toda a experiência numa tela só, em abas (feitiços, habilidades, bestiário, mapa, espólios, equipamentos), sem sair da tela cheia | feito no Godot (Tab) |
| 18/12/2026 | Briefing Blender + Godot: auditoria do projeto e Missão 01 (protótipo: câmera sobre o ombro com mira, WASD, corrida, pulo, esquiva no Shift, Projétil Arcano, Explosão Arcana, vida/mana, 1 inimigo, floresta com ruínas, relatório) | protótipo feito e testado automaticamente; falta Guilherme jogar e dar o retorno |
| 18/12/2026 | Lio começa sem chapéu, manto e botas; magias saem da mão, fracas e visivelmente fracas, e novas magias se desbloqueiam conforme as fases | feito no protótipo (Arcano no início, Explosão no altar, Faísca nas estelas) |
| 18/12/2026 | "Continue": pendências do protótipo (FPS no combate, salvar e carregar, luvas) | feito; falta Guilherme jogar |
| 18/12/2026 | "Retire a mira, não gostei" | feito: ponto e traços saíram da tela; o tiro busca o inimigo à frente; botão direito só aproxima a câmera |

- 17/12/2026: preparar o PC de casa (jogo atualizado, Godot 4.8, teste automatico 'Testar o jogo.cmd'). Status: feito. O projeto Godot do capitulo 1 ficou so no PC da empresa.
- 18/12/2026: botão "Novo jogo" visível (↺ no modo jogo e no HUD), com confirmação. Status: feito.

## 18/12/2026 — Combate estilo God of War e modo história
- Pedido: não gostou do combate (só atirar até morrer, tempo desproporcional entre os poderes). Quer formas diferentes de matar, combos estilo GoW, fases fechadas como RE4, ondas de mobs com características próprias, poderes na medida e história rica. A IA dos mobs ele implementa no futuro.
- Status: Fase 1 pronta para ele jogar e avaliar. Regras em `COMBATE_E_FASES.md`. Faltam as fases 2 a 5.
- 24/12/2026, à noite (palavras dele): "Gostaria de uma história em vídeo para passar sobre Gaspar e Abel. Como uma cutscene enquanto falam da história". Status: roteiro pronto (13 planos, 1min46), esperando o ok dele antes de renderizar: https://claude.ai/artifact/WT9x9rfChgBi8N2wk2QKLH
- 25/12/2026 (palavras dele): "Ok" ao roteiro da cutscene de Gaspar e Abel, e "Na minha placa é mais rápido". Status: prova de 5 s do plano 4 entregue, espera a opinião dele; o vídeo inteiro será renderizado no PC de casa.
- 25/12/2026, 1h32 a 1h41 (palavras dele): "Temos como diminuir o número de quadros?", "Preciso automatizar a criação das cenas e renderização [...] que não dependa totalmente de você" e "Quero acordar com um modelo pronto feito totalmente por eles". Status: fábrica de cenas pronta em `lio/blender/cutscenes/gaspar_e_abel/`; primeira cena escrita por agente gratuito vai para o render nesta madrugada.
- 25/12/2026 (palavras dele): "Então você precisa criar e depois a fábrica do renderiza?" e "Use o que for necessário para a história." Status em 28/12: cajado, quatro mãos e rachadura prontos na fábrica de cenas; planos 5, 11 e 12 escritos em `lio/blender/cutscenes/gaspar_e_abel/cenas/`. A foto de teste espera o ok dele; falta o render no PC.
