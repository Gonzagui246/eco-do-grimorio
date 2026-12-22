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

## 21/12/2026 — Jogo novo: Lio — A Verdade Esquecida
- Pedido: bíblia narrativa e documento técnico do jogo novo (`docs/LIO_BIBLIA_NARRATIVA.md`, `docs/LIO_DIRECAO_TECNICA.md`). Começar pelas etapas 1 (personagem e movimentação) e 2 (câmera). Status: feito, aguardando avaliação dele.
- Pedido: visual do Lio pelas imagens em `contexto/referencias/` (`lio_referencia_21-12.png`, depois `lio_alvo_visual_casa_21-12.png` e `lio_alvo_cena4_esconderijo_21-12.png`). Status: modelo segue as duas últimas.
- Pedido: a casa das imagens (lareira, tábua solta, esconderijo com diário, mapa e pergaminhos) é o alvo do primeiro cenário e da Cena 4. Status: guardado para as etapas 6 e 7.
- Avaliação dele das etapas 1 e 2: "Horrível. Todo o cenário e o personagem. Está sem lógica esse cenário. Está feio." Status: o pátio saiu; o jogo começa na casa do Lio das artes, feita com materiais escaneados. Ele viu as fotos em 21/12: "Está ficando ótimo! Isso aí!". O personagem será refeito a partir de um modelo gerado da arte (GLB que ele vai enviar).

## 21/12/2026 — Foco total no jogo do Lio, capítulo 1
- Pedido: deixar o primeiro jogo (Eco do Grimório) de lado e focar neste, com a história bem feita. Trabalhar os cenários junto com a história. No começo, exploração acompanhando o preâmbulo; os ataques são liberados quando o Lio treina nos bonecos de madeira e, depois, quando chega aos magos. Status: em andamento, começando pelas cenas 1 e 2.
- Pedido: caprichar nas cutscenes; se preciso, usar um programa livre do GitHub que ele chamou de "arterial efects" ("engenharia reversa do After Effects": é o EffectCraft, da ArtCraft, github.com/storytold/effectcraft, licença MIT ou Apache). Status: em uso desde 22/12 (ver abaixo).
- Avaliação da casa (jogando no PC de casa, a 60 FPS): "Gostei bastante por dentro da casa. Mas por fora ainda está feio, sem sentido." Quer a casa por fora rústica, no estilo da interna, como em Resident Evil 4 Remake. Status: refeita em 22/12, aguardando avaliação dele.
- Pedido: abertura nova. Cutscene do Lio criança sendo deixado pela mãe na árvore (é um sonho, a memória dele); ele acorda no susto, vê a luz vindo em sua direção e ela o chama até a cabana do velho. Status: feito em 22/12, aguardando avaliação dele.
- Pedido: a caça da lebre (Cena 6) jogável, como a caçada ao cervo com o Atreus em God of War. Status: depois da conversa com o velho.
- Pedido: para a caça da lebre, o Lio tem algumas ferramentas de caça; a arma da caçada é a lança. Status: depois da conversa com o velho (a lança já aparece encostada na casa).
- Pedido (21/12, 22:17): "Use o programa como o after effects para as cutscenes, se possível, para ficar mais elaborado." Status: feito no sonho da mãe e no título do capítulo (pasta `lio/finalizacao/`).
- Defeito (22/12): "Não está funcionando mover a camera com o mouse". A tela do escurecer engolia o mouse. Status: corrigido, com verificação no teste da história.
- Pedido (22/12): "Consegue atualizar nesse PC aqui?" (PC da empresa, ARPA-1316). Status: versão 478c528 (trilha nova, Caminhante e Campo de prova) em `C:\Claude - Jogo\Jogo\Lio`, com o atalho `Jogar Lio (leve).bat`. A primeira preparação dos arquivos parou no meio; `lio/achar_godot.bat` agora retoma sozinho nesse caso.
- Pedido (22/12, 08:25): "quero uma atmosfera sombria como essa", com uma imagem de Resident Evil 4 Remake (noite fria, névoa densa em volta de uma casa, folhagem quase preta fechando os lados e o alto, luar no telhado, chão molhado). A imagem é só referência de clima e luz; nada dela entra no jogo. Status: aprovado em 22/12: "É isso! Essa atmosfera que eu espero."
- Pedido (22/12, 09:37): caprichar no mapa, com muitos detalhes pelo caminho e na floresta, no espírito das trilhas de Resident Evil 4. Status: feito em 22/12, aguardando avaliação dele.
- Pedido (22/12, 09:37): luz mais elaborada e feitiços na mesma lógica, "tudo bem elaborado e mágico" (referência `lio_luz_magica_22-12.jpg`). Status: luz-guia e primeiro feitiço de fogo feitos em 22/12, aguardando avaliação dele.
- Pedido (22/12, 09:37): monstros como na imagem `lio_criaturas_22-12.jpg`. Status: Caminhante Sombrio feito em 22/12, aguardando avaliação dele; faltam Rastreador, Aparição e Bruto. As quatro imagens recortadas foram enviadas a ele, caso queira gerar os modelos no Tripo.
- Pedido (22/12, 09:38): a luta final. O mago sombrio escurece o céu e resta só a luz roxa da magia dele. Status: guardado em `docs/LIO_DIRECAO_TECNICA.md` (adendo de 22/12) para quando a história chegar lá.
- Pedido (22/12, 10:05): olhar no Tripo o Lio que ele gerou e pôr no jogo. O modelo bonito (três figuras numa peça só, 5 milhões de faces) só exporta com plano pago; o H2.5 grátis ele gerou e achou "Horrível" (rosto borrado, pintura lavada). Status: adiado por ele às 10:27 ("Deixe para depois o lio. Foque no cenário"). Ideia guardada: usar o corpo do H2.5 e repintar com a imagem de frente, lado e costas.
- Pedido (22/12, 10:27): foco no cenário. Status: em andamento.
- Pedido (22/12, 11:23): "Está muito lagado nesse PC o jogo" (PC da empresa: Intel HD 520, 2 núcleos). Status: modo leve refeito em 22/12, aguardando ele jogar e dizer como ficou.
- Pedido (22/12, 11:59 e 12:36): "Se usarmos?" com a tela de modelos do Poly Haven, e "Podemos testar?". Lido como: testar mais peças de lá num cenário novo, o interior da cabana do velho. Status: feito em 22/12 (17 modelos novos), aguardando avaliação dele antes de continuar.
- Pedido (22/12, 13:07): nova sequência do Capítulo 1, que substitui a ordem anterior: partir lenha, galpão, lareira, cozinhar e comer, explorar, dormir, sonho jogável com a mãe até a árvore, a luz, a conversa com o senhor, a casa vazia com os escritos, e em casa o diário do avô, o cajado, a foto e o mapa. "Complemente as histórias". Status: roteiro escrito em https://claude.ai/artifact/NKSWcaUdqksQrhgCwtYuKu; construir só depois do ok dele.
- Pedido (22/12, 13:11): a fala do senhor precisa contar algo que instigue o Lio, e as coisas do avô precisam fazê-lo querer partir atrás das origens. Status: roteiro reescrito (as três perguntas do senhor), aguardando ok dele.
- Pedido (22/12, 13:24): "Ficou muito boa essa introdução." Aldeias de magos, a de Lio dominava o fogo; fugir do elemental; mestres tomados pelo mago do mal ensinam artes ao serem derrotados; mercador com mercadorias de outras regiões. Status: registrado na bíblia (adendo) e em https://claude.ai/artifact/D3iqfdetSM9hCwQqx7awW2, nomes das artes a confirmar. Construção da introdução iniciada.
- Pedido (22/12, 13:26): "Vamos crescer o jogo mais ou menos com essa base": Lio busca o passado, o paradeiro da mãe e os magos; os escritos contam dos antepassados, dos monstros, das curas com ervas e dos poderes dos magos. Status: registrado na bíblia e no documento das aldeias.
- Pedido (22/12, 13:28): Lio desbloqueia partes do cajado, que dão poderes mais fortes que os da mão. Status: registrado na bíblia e no documento das aldeias (seção "A mão e o cajado").
- Pedido (22/12, 13:29): as partes do cajado vêm dos magos das aldeias, como runas que voam até o cajado com o poder do mago derrotado. Status: registrado na bíblia e no documento das aldeias.
- Pedido (22/12, 13:30): no começo só fogo pelas mãos; chefes aprimoram o cajado; experiência dos monstros libera combos; poderes selecionáveis como em God of War 3. Status: registrado na bíblia e no documento das aldeias (seção "Combos e progressão"); a construir depois da introdução.
- Pedido (22/12, 13:32): experiência controlada, com os combos desbloqueados pelo jogador no menu. Status: registrado na bíblia e no documento das aldeias.
- Pedido (22/12, 13:37): dinâmica para os poderes dos chefes sem ser elementos; o avô era o mais poderoso por mesclar poderes, e por isso o mago do mal está atrás dele. Status: registrado na bíblia e no documento das aldeias (seções "Por que o mago do mal persegue a família" e "As lutas com os mestres"); proposta a confirmar.
- Pedido (22/12, 13:45): enigmas resolvidos com o cajado e os poderes dos chefes; baús com moedas que o mercador aceita e recursos que aumentam a vida; barra de especial, treinada com escritos de concentração; transformação em um mago um pouco gigante, feito de luz amarela com runas, poder herdado da luz que guia o Lio, despertado por algo que ele encontra no caminho (imagem em contexto/referencias/lio_mago_de_luz_22-12.jpg). Status: registrado na bíblia e no documento das aldeias (seções "O Mago de Luz" e "Enigmas com o cajado"); a construir depois da introdução.
- Pedido (22/12, 13:46): "Quero que os poderes saem com efeitos especiais descomunais. Poderes absurdos, visivelmente poderosos." Status: registrado na bíblia e no documento das aldeias; vale para todo feitiço construído daqui em diante.
- Pedido (22/12, 14:21): "Sobre os poderes, ainda estou me convencendo sobre eles": quais entram na seleção do cajado e quais entram como aprimoramento, para mesclar. Status: proposta enviada (seleção: Chama, Peso, Travessia, Voz; aprimoramento: Reflexo, Guarda, Remendo); ele respondeu "Entendi. São habilidades que complementam os poderes do cajado" (14:22). Registrado na bíblia e no documento das aldeias, com as 12 mesclas como proposta.
- Pedido (22/12, 14:23): "Precisamos criar o jogo com várias horas de história. Com umas 7 horas pelo menos". Status: mapa do jogo proposto no documento das aldeias (Capítulo 1, seis aldeias, volta ao Carvalhal, castelo; cerca de 7 h 10); fechar o Capítulo 1 primeiro, como padrão.
- Pedido (22/12, 14:24): ele vai montar imagens da atmosfera e do ambiente do jogo para servirem de base, e pediu um prompt (14:25). Status: prompt enviado, com um trecho por aldeia; aguardando as imagens dele.
- Pedido (22/12, 14:29): enviou a imagem da aldeia do Moinho como base (`contexto/referencias/lio_aldeia_moinho_22-12.jpg`) e disse: "Precisa dar mais sentido ao mapa para encaixar os puzzles. é o que dará horas no jogo e intuição do personagem, magias e mapa". Status: proposta feita: mapa do vale (uma aldeia abre a outra) e mapa do Moinho com 7 enigmas, no documento das aldeias e em `contexto/referencias/lio_mapa_*.jpg`; aguardando avaliação dele.
- Pedido (22/12, 14:59): perguntou se no Moinho pode escolher entre o 1 e o 2, porque a ordem não estava na mesma dinâmica. Status: mapa corrigido: 1 e 2 em qualquer ordem, os dois abrem o portão da ponte (3); 4 e 5 em qualquer ordem, os dois liberam 6 e 7.
- Pedido (22/12, 15:02): "Queria que seguisse a lógica da numeração. Porque os poderes desbloqueados, auxiliaram nos puzzles e desafios da fase seguinte". Status: feito nos dois mapas e no documento: ordem fixa pela numeração, e o que se ganha em um lugar serve no seguinte. Substitui a escolha livre das 14:59.
- Pedido (22/12, 15:05): a aldeia do fogo ao lado da casa "não faz sentido porque vai finalizar no castelo. Que terá o mago do mal". Status: mapa do vale refeito: a casa do Lio fica na ponta mais longe, o Carvalhal ao pé do castelo.
- Pedido (22/12, 15:06): "Faz mais sentido começar pela do fogo. Porque o monstro foi longe até encontrar a familia de Lio". Status: feito: Carvalhal é a fase 1, a mais longe do castelo; mapa, documento e ordem dos poderes refeitos.
- Pedido (22/12, 15:10): o mapa do vale é a divisão macro; cada região terá o seu mapa micro, com tudo. Lembrar do templo dos magos em luz, onde o Lio aprende a primeira técnica de fogo. Status: templo no mapa macro e mapa micro do Carvalhal feitos (`contexto/referencias/lio_mapa_carvalhal_de_cima.jpg`); o do Moinho já existe; faltam Santa Pedra, Vau, Ribeira, Alta, Olmo e castelo.
- Pedido (22/12, 15:21): enviou a imagem do templo dos magos de luz como base (`contexto/referencias/lio_templo_magos_de_luz_22-12.jpg`). Status: guardada, com a cena marcada em cima dela (`lio_mapa_templo_cena.jpg`); construir no Blender/Godot quando chegar a vez na ordem da história.
