# COMECE POR AQUI (25/12): Capítulo 1 fechado, esperando o Guilherme jogar

Ramo `claude/project-thread-telp22`, na pasta principal `D:\Jogo Mago\EcoDoGrimorio`. Não mexer em `.claude\worktrees\carvalhal`.

- **Feito em 25/12:** conversa da casa do senhor e teatro de sombras (`cenas/conversa.gd`, `cenas/teatro_sombras.gd`), aldeia com fogo frio (`frio(k, s)` em `regiao_mapa.gd`; `frio` e `branco` em `chama.gdshader`), Brás do roxo ao branco-dourado e `solta_martelo` (`forjador.gd`), receber o poder (`cenas/recebe_poder.gd`, reutilizável), mural novo e final (`aldeia.gd`).
- **Falta:** o retorno do Guilherme em todas as frentes; cenário (espaço das lutas, baús, preço dos golpes); poderes novos, que são outra etapa; animação nova do menino no sonho, só depois que ele aprovar.
- **Som e acabamento do Carvalhal, 25/12:** os incêndios da aldeia têm som (`com_som` em `coisas_do_fogo.gd`; `fogo_frio.wav` sai de `blender/sons.py`, que precisa do Python do Blender por causa do numpy). Quando Brás cai, o calor corre a aldeia (`calor` em `regiao_mapa.gd`) e as janelas das três casas acendem (`_a_aldeia_volta` em `aldeia.gd`, `janelas` em `casas_carvalhal.gd`).
- **Dificuldade, 25/12 (ramo `claude/project-thread-3oeoii`, em cima do `telp22`):** Lio sempre chega a Brás com pelo menos três ervas (`_ervas_na_mao` em `aldeia.gd`), e em qualquer luta quem cai encontra a mesma onda mais gasta: 12% menos vida e 8% menos dano por queda, até o limite de 36% e 24% (`_cansa` em `batalha.gd`). No teste automático, Brás derruba o robô em cerca de metade das tentativas de estreia, e a aldeia quase nunca. Golpes e vida de Brás na primeira tentativa não mudaram: esperar o Guilherme jogar.
- **Teste:** a aldeia inteira pede `LIMITE=1500` (o padrão de 300 s por etapa não basta). `MARCOS=clareira,praca,casa_viuva,casa_padeiro` começa na última casa. O robô perde algumas lutas e tenta de novo; o capítulo do começo ao fim, numa rodada só, não foi concluído por ele.

# Situação em 24/12, noite: Carvalhal novo e Lio novo

Ramo `claude/project-thread-0nf45c`, árvore `D:\Jogo Mago\EcoDoGrimorio\.claude\worktrees\carvalhal`. O que está abaixo desta parte é mais antigo.

- **Carvalhal, a brasa de casa em casa: feito** (`docs/LIO_FICHA_CARVALHAL.md`), esperando o Guilherme jogar por `Jogar o Carvalhal (teste).bat`. Peças: `brasa.gd`, `casas_carvalhal.gd`, `lembranca_bras.gd`, `aldeia.gd`, `Templo.restos`, `Raizes.recuar`. O robô faz da aldeia ao fim do capítulo em 13,5 min, 8,8 deles na aldeia.
- **Lio novo na história: feito.** Liga e desliga em `USA_O_NOVO` (`scripts/player/character_model.gd`); para comparar sem mexer, `--lio-antigo` ou F2 no Campo de prova.
- **`lio_novo.glb` não está no GitHub** (144 MB). Copiar todos os `lio_novo*` de `D:\Jogo Mago\Lio_Novo\lio\assets\characters\lio\` (só o GLB, sem as imagens, não abre), ou refazer com o `Lio_cutscene_v6b.blend` (`D:\Jogo Mago\Lio_Blender`), na ordem, com o uso escrito no topo de cada arquivo: `blender/lio_novo/jogo.py`, `saia.py`, `junta_glb.py`, `blender/rosto_jogo/rosto_jogo.py`, `blender/roupa_jogo/roupa_jogo.py`. Depois, `godot --headless --path lio --import`.
- **Falta no Carvalhal:** som e acabamento (figuras de fumaça, casas, muro do templo).
- **Templo, as três pinturas: feito** (24/12, à noite; `docs/LIO_FICHA_TEMPLO.md`), esperando o Guilherme jogar por `Jogar o templo (teste).bat`. Peças: `templo.gd` (viga, ajuda da luz, roda, caminhada e visão no pátio), `mural_partido.gd` (15 pedaços), `montagem.gd`, `afresco_circulo.py`. Onde se anda em volta do templo: `area` em `montanha.json` e `AREAS` em `montanha.py`.
- **Lago, a candeia da praia: feito** (24/12, 21h50; `docs/LIO_FICHA_LAGO.md`), esperando o Guilherme jogar por `Jogar o lago (teste).bat`. Peças: `lago_luta.gd` (`_lembra`, `_porta`, `_corre`, `_fechou`, `_alisa`), `candeia.gd` (`apagar`, `lembrar`). No teste, `MARCOS=praia,azeite,candeia_praia,candeia_pesca,candeia_ilha,velho` começa na corrida; o lago inteiro pede `LIMITE=800`.
- **Montanha, as quatro piras: feito** (24/12; `docs/LIO_FICHA_MONTANHA.md`), esperando o Guilherme jogar por `Jogar o templo (teste).bat`. Peças: `piras.gd` (tudo do pátio), chamado em `templo.gd`; marco `piras`. No teste, `MARCOS=patamar_1,patamar_2` começa perto do pátio e `...,piras` começa nas pinturas; a etapa inteira pede `LIMITE=800`.
- **Carvoaria feita (24/12).** Com ela, as cinco frentes do Capítulo 1 (Carvalhal, templo, lago, montanha, carvoaria) estão construídas no ramo `claude/project-thread-telp22`. Falta o Guilherme jogar e corrigir. A animação do menino no sonho é da conversa do portfólio: só trazer ao jogo depois que ele aprovar.

# PRÓXIMO PASSO (24/12, tarde): COMEÇAR POR AQUI

O Guilherme viu os vídeos do capítulo sem poderes e pediu a história mais bem contada. Texto inteiro no fim de `contexto/PEDIDOS.md`; decisões no fim de `contexto/DECISOES.md`. Só o passo 1 foi feito.

1. **Roteiro: escrito em 24/12, esperando o Guilherme aprovar.** `docs/LIO_HISTORIA_COMPLETA.md` (sétima versão: aldeias e magos mostram o desequilíbrio, magias em equilíbrio de luz e sombra, guerra antiga do Dia e da Noite, sete magos no total, relíquia no Capítulo 3, último mago abre o castelo, pacto de amizade entre luz e trevas) e `docs/LIO_FALAS_CAPITULO_1.md` (lista do que programar no fim). **Não programar os passos 2 a 5 antes do ok dele.** Onde estes dois divergirem dos passos abaixo ou de `docs/LIO_ROTEIRO_CAPITULO_1.md`, valem eles.
2. **Templo** (`templo.gd`, `mural_partido.gd`, `montagem.gd`): mais pedaços (hoje são 7) e mais difícil; tirar os `cap.objetivo(...)` do alto; tirar os `lio.teleportar` de `_olha`, `_visao` e `Montagem._ready`; pinturas prontas, a luz o leva andando até o pátio (`luz.conduzir`), e a cena entra quando ele chega; cada `_vulto` com a sua cor; a tomada pelas sombras discreta, com menos fala explicando.
3. **Carvalhal** (`aldeia.gd`, `textos/escritos.json`, `textos/capitulo1.json`): o chefe passa a ser o mago do fogo, tomado pelas trevas. Papéis, desenho da menina, falas e nome do chefe contam isso. Hoje ele é um ferreiro que fechou a aldeia na praga.
   Junto: a cena de receber o poder (magia entra no cajado, transforma Lio, texto do poder), feita como peça única para os seis.
4. **Poderes** (`poderes.gd`, `_aprende_o_fogo` em `aldeia.gd`): cajado Fogo e Tempestade; mãos Arcano e Sangue; especial mago de luz (o avô). Sem feitiço leve e pesado: a magia sai nos golpes e melhora quando ele sobe o nível do cajado e das mãos no menu (como nos God of War antigos: uma barra por arma, cada nível libera golpes, dano e magia maior; trocar a compra de combos do `caderno.gd` por isso), mais uma conjuração especial (mago de luz). Ver as últimas linhas de `contexto/DECISOES.md`.
5. Robô (`testes/teste_historia.gd`), testes, vídeo.

# Situação em 24/12, 14h: LER PRIMEIRO

**Capítulo 1 sem poderes (pedido de 24/12, 11h15): feito, aguardando o Guilherme ver.** Templo com o enigma das pinturas (`templo.gd`); aldeia com o archote (`archote.gd`) e os três braseiros que chamam o Forjador; ele entrega o fogo e só então vêm as conjurações (`aldeia.gd`, `_a_cinza_dele` e `_aprende_o_fogo`). `capitulo1.gd jogar()` zera os poderes de quem retoma antes do fim. Falta decidir com ele o destino da mãe, porque a luz agora é o avô.

- Vídeos enviados a ele em 24/12: `D:\Jogo Mago\videos\lio_sem_poderes_1_templo.mp4`, `_2_aldeia` e `_3_chefe` (Lio antigo). Falta o retorno dele.
- Testes: etapas 10 a 16 no automático e 14 a 16 jogadas pelo robô, tudo certo. Etapas 0 a 9 passaram na rodada anterior e não mudaram.
- A melhorar: em `_na_palma` (`aldeia.gd`) o cajado cruza na frente da mão quando o fogo muda de cor; na visão do templo, o mago mais perto da câmera aparece grande e de costas.
- Depois do retorno: juntar com o Lio novo quando ele aprovar, e então cenário, baús e runa do Capítulo 1.
- **Ele pediu "Sempre" (24/12):** quando a conversa crescer, terminar a tarefa, salvar aqui e propor chat novo.

**Ordem do Guilherme (24/12):** terminar o Lio novo no jogo e só então continuar com o cenário. O Lio novo é feito em outra conversa (`D:\Jogo Mago\Lio_Novo`, ramo `lio-novo`, nuvem `claude/project-thread-is7prx`); não mexer nele aqui.

**Nada pendente nesta pasta:** em 24/12 o sonho novo e o senhor em pessoa na casa dele foram salvos no ramo; a história inteira (etapas 0 a 16) passou no teste automático.

**Para juntar com o `lio-novo`:** conflito previsto em `contexto/PEDIDOS.md` e `contexto/DECISOES.md` (os dois lados acrescentaram linhas), e `player_animator.gd` foi mexido dos dois lados.

**Sonho novo: feito em 24/12** (`docs/LIO_SONHO_NOVO.md`, "Como ficou no jogo") e **aprovado pelo Guilherme**: não mudar sem ele pedir. Foi salvo junto o senhor refeito, que passou nos testes mas ainda não foi conferido em foto depois dos últimos acertos (câmeras de `conversa.gd`, vapor, altura da sopa).

**Depois, cenário do Capítulo 1:** abrir os lugares de luta para 25 a 28 m livres (margem do lago tem cerca de 9 m, clareira da aldeia 12 m, praça 27 m, medidos na outra conversa), porque os feitiços alcançam de 8 a 16 m. Antes do cenário, o sonho novo (`docs/LIO_SONHO_NOVO.md`), que substitui o de mãos dadas. Junto com o cenário entram os baús do Capítulo 1 (poção, experiência e a primeira Runa da Vida), os preços novos dos combos e os limites de cura: `docs/LIO_MERCADOR_BAUS_E_ARTEFATOS.md`. Os outros reinos e o mercador continuam para depois.

---
# Trabalho da noite (22/12, 23h25 em diante)

Pedido inteiro em `contexto/PEDIDOS.md` (22/12, 23h25) e decisões em `contexto/DECISOES.md` ("a noite de trabalho"). Ele dorme: **não perguntar nada**. Ramo `claude/project-thread-7kzhe8`, nunca o main. Etiqueta `antes-da-noite` = como estava antes. Cópia do que muda: `backup/2026-12-22_noite/` (só neste PC, não vai para o git).

**Ordem:** 1 base · 2 Lio (movimento e aparência) · 3 combate mãos e cajado · 4 Carvalhal inteiro · 5 escrituras e história · 6 outros reinos (Moinho, Santa Pedra, Vau, Ribeira, Alta, Olmo, castelo) · 7 cenas em vídeo no Blender · relatório `docs/RELATORIO_DA_NOITE.md` e jogo aberto na tela inicial.

**Onde está cada parte** (atualizar sempre que uma mudar):
| Parte | Estado (23/12, 10h) |
|---|---|
| 1 Base | feita; etiqueta `antes-da-noite` no commit 8edc538 |
| 2 Lio | **feito e no jogo**: traje, postura, cabelo e barba da imagem dele (`contexto/referencias/lio_traje_postura_23-12.png`). Refazer tudo: `bash blender/gera_lio.sh` (7 min; `--previa` só cabeça e roupa). Comparação: `docs/noite/lio_antes_e_agora.jpg` |
| 3 Combate | feito: `golpes.gd` (fichas por arma), `poderes.gd` (dez feitiços, três níveis), `magic/feiticos/`, `fita_larga.gd`, `marca.gdshader`, `sopro.gd`, árvore por arma no caderno, controles na pausa |
| 3 Inimigos | feito: fraqueza por arma (`fraco` em `fichas_monstros.gd`), caminhante, bruto e Forjador |
| 4 Carvalhal | jogável do começo ao fim (`scripts/historia/`: `cacada`, `lago_luta`, `templo`, `aldeia`), etapas 10 a 16 em `Capitulo1.Etapa`; robô da história passa inteiro |
| 5 Escrituras | feitas; "mesclar" saiu dos textos |
| Trailer | pronto: `D:\Jogo Mago\videos\lio_trailer_23-12.mp4`; filma `testes/trailer.gd` (`-- --trailer`, `PLANOS=`, `FOTO_PASTA=`), monta `testes/monta_trailer.py` |
| 7 Cenas em vídeo | em andamento: a primeira é o primeiro fogo no templo. O cenário vai para o Blender com `LIO_CENA=<arquivo.blend> blender -b --python blender/casa/jornada.py` (pronto em `D:\Jogo Mago\cenas_blender\jornada.blend`); roteiros em `blender/cenas/` |
| 6 Outros reinos | depois das cenas, a começar pelo Moinho |

**Outra sessão dele** testa o TripoSR (só a cabeça do Lio) em `D:\Jogo Mago\Ferramentas\imagem_para_3d\`, sem mexer aqui; só entra se ficar claramente melhor, lado a lado.

**Como se faz uma região nova** (a aldeia é o molde): `blender/casa/<nome>.py` descreve caminhos, áreas livres e construções com as peças de `construcoes.py` e a classe `Mapa` de `regiao.py`; gerar com `blender --background --python blender/casa/<nome>.py -- 8` (48 no final). Sai em `assets/environments/<nome>/`. No jogo, `mundo.ir_para("<nome>")` devolve o `RegiaoMapa` com `lugares`, `caminhos`, `moveis` (peças soltas), `raizes`, `braseiros`, `resinas`, `baus`. Conferir se tudo está ao alcance: `python testes/confere_area.py <nome>`. Fotografar: `CAM="nome:x,y,h>x,y,h@campo" JOGO="nome:x,y>x,y" … -- --regiao=<nome> --fotos=<pasta>` (medidas do Blender; `+1.7` = altura acima do chão; `MEDE=1` dá o FPS).
**Robô da história:** `-- --historia --pula`; `ETAPA=15 ULTIMA=16` joga só um pedaço; `FOTO_CADA=1 FOTO_PASTA=<pasta>` fotografa enquanto joga.

---
# Continuar no Claude Code do PC (22/12, 20h15)

O trabalho do Lio roda todo no PC de casa; a nuvem parou de editar. Onde este arquivo ou o `CENAS.md` ainda falarem em "nuvem", agora é aqui.

- **Abrir em** `D:\Jogo Mago\EcoDoGrimorio`. Uma sessão por vez nesta pasta. Antes de testar, ver se o Guilherme está com o jogo aberto.
- **Ramo:** `claude/project-thread-7kzhe8`, com `git pull --rebase` antes do push. O `CLAUDE.md` manda enviar para o `main`; para o Lio vale este ramo. Não juntar o PR 1 sem ele pedir.
- **Ler:** `CLAUDE.md`, `contexto/`, este arquivo e `CENAS.md`.
- **Ordem (mudou em 22/12, 21h30: "foque na jogabilidade e cenário", cenas por último):** caça da lebre → fogueira (juntar e acender) → lago → cabana → templo → upgrade da jogabilidade → e só então as cenas (vídeo da comida, o senhor e a conversa, fogueira, cabana, templo) e o sonho jogável. O cenário de cada trecho é melhorado junto com ele.
- **Agora (22/12, 22h): período de teste da jogabilidade, em rodadas no Campo de prova; só avançar com o ok dele.** Rodada 1 (fôlego, andar, correr, esquivar): pronta, esperando ele jogar. Rodada 2: duas formas de lutar, mãos e cajado, cada uma com combos e magias exageradas. Rodada 3: o cajado sendo aprimorado. Depois: história e ordem dos fatos, sonho jogável na abertura, Lio novo. Detalhes em `contexto/DECISOES.md`. Teste do corpo: `SO=corpo` com `-- --campo --teste`. Mudar movimentos: `blender/lio_captura.py`, depois `lio.py -- --so-animacao` (5 min) e `--import`.
- **Parou aqui (22/12, 23h20):** a rodada 1 foi reprovada ("Movimentação horrível"), refeita com peso e corrida nova, e ele aprovou como caminho ("Está no caminho"). Testes de movimento, luta e história passam. O gesto de guardar e puxar o cajado das costas existe (`cajado_costas.gd`, `lio.guardar_cajado(sim)`; filma com `LADO=1 GESTO=1` em `testes/FilmaAndar.tscn`), **sem tecla e sem ligação com a luta**: esperando ele aprovar o vídeo. Defeito conhecido: o pano do ombro direito deforma com o braço no alto. Falta fechar `docs/LIO_SETE_DOMINIOS.md` com ele (poder do Vau; primeira magia das mãos, luz ou fogo). Nada de magia, golpe ou arena antes disso.
- **O modelo do Lio vai mudar:** não gastar tempo com detalhe do corpo ou da roupa atual.
- **Regras:** som, trilha e audiovisual só no fim, com ele. O interior da casa está aprovado e não muda. Sem mira na tela. Poucos testes e fotos. **Na noite de 22/12 caíram** as regras de esperar o ok a cada amostra, de não mexer no corpo do Lio e de não criar magia, golpe ou arena.

**Máquina (DESKTOP-HK85ULO):** GTX 1660 de 6 GB, driver 591.74; i7-4790; 32 GB de memória; 294 GB livres em D:. Blender 5.2.2 em `C:\Program Files\Blender Foundation\Blender 5.2\`. Python 3.12 com numpy e PIL, mas **sem bpy**. Godot 4.8 (fora do PATH) em `%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64_console.exe`.

**Luz do mapa neste PC (feita em 22/12, 20h50):** onde se lê `python blender/casa/...`, usar o Blender. As texturas do Poly Haven já estão em `lio/blender/casa/polyhaven/` (fora do git) e o Pillow do Blender em `lio/blender/.libs/`. O Cycles calcula na GTX 1660 pelo OptiX: 48 amostras em 22 s.
```
python lio\blender\casa\baixa_polyhaven.py
blender --background --python lio\blender\casa\jornada.py -- 48
```

**Estado:** projeto no commit 6815f57 importado no Godot sem erro; nenhum teste jogado nem FPS medido nessa versão. A cópia dos saves e da correção antiga do mouse (já incluída no ramo) está em `backup\antes_de_atualizar_20261222_200734\`, só neste PC. Depois de importar, o `git status` pode listar muitos `.import`: é só quebra de linha, sem mudança real.

---
# Capítulo 1: onde parou e o que falta (22/12, 20h15)

Ramo: `claude/project-thread-7kzhe8`. Ordem combinada com o Guilherme: **primeiro o que se joga**; tudo que é **cutscene fica para o PC de casa**; o sonho jogável vem por último. Não juntar o PR 1 sem ele pedir.

## Pronto e no GitHub
- Do começo até a chegada ao campo da jornada: jogável (`scripts/historia/`). Falta só o sonho jogável no meio.
- **Casa vazia, volta e partida** (`volta.gd`): vela na mão, quatro folhas (a última no relógio), porta ao vento, machado, tábuas, embrulho, retrato, caderno, diário à mesa, mapa que responde ao botão direito e a partida pelo portão. A conversa com o senhor está em legendas, com a câmera no Lio; refilmar no PC de casa com o senhor em cena.
- Sons que faltam nesse trecho (ficam para o audiovisual, no fim): papel, passos no barro, relógio batendo, tábuas, pano desenrolando, capa descolando, vela apagando.
- Combate, poderes, monstros: Campo de prova.
- **Região da jornada** (`blender/casa/jornada.py` → `assets/environments/jornada/`; `scripts/environments/jornada.gd`, `regiao.gd`, `lago.gd`, `fogueira.gd`). `mundo.ir_para_jornada()` e `mundo.voltar_para_casa()` trocam de região. Lugares em `mundo.jornada.lugares`: entrada, campo, toca, acampamento, fogueira, cama, praia, pier, pier_fim, cabana, porta, manual, bau, patio, templo, mural_cajado, mural_capuz, mural_perdido, mural_circulo, altar. `jornada.bonecos` tem os três do pátio.
- Fotos: `godot --path lio -- --jornada --fotos=<pasta>` com `FOTO=campo,lago,templo,...` (nomes em `testes/fotos_jornada.gd`).
- Lebre com animações (`assets/characters/criaturas/lebre.glb`: comer, alerta, levanta, saltitar, correr, morre, pendurada). A cor está nos vértices (RGB) e o comprimento do pelo no A: falta o `shaders/lebre.gdshader` (fios em 6 camadas pela normal; nenhuma no modo leve).
- Mago de luz (`assets/characters/luz/mago_luz.glb`): mesmo esqueleto do Lio, usa a biblioteca de animações do `lio.glb`. Falta o `shaders/mago_luz.gdshader` (soma, dourado, borda por fresnel; cor do vértice: R = bordado, G = fundo do capuz que some, B = altura, para os pés se desfazerem em luz).
- Gestos novos do Lio (`blender/lio_historia.py`, já em `GESTOS`/`CICLOS`): lanca_mira, arremesso (solta em 42%), talhar, sentado_fogo, assa, come_carne, fogo_peito, fogo_circulo, fogo_palma, feitico (palmas em 70%), queimou, abafa.

## Primeiro, no PC de casa
1. ~~Luz da jornada com 48 amostras~~: feita em 22/12, 20h50, na placa de vídeo (76 MB).
2. Fotos de cada lugar, normal e `--leve`. A conferir: píer novo (o piso agora fica a 60 cm da água), água do lago mais escura, porta da cabana iluminada de frente.
3. FPS real na GTX 1660 e as quatro verificações: `-- --campo --teste`, `-- --teste`, `res://scenes/environments/PatioTeste.tscn -- --teste`, `-- --historia --pula`.

## O que falta jogar, na ordem
Cada trecho é um arquivo em `scripts/historia/`, no molde de `inverno.gd` (recebe `cap: Capitulo1`). Etapas que faltam em `Capitulo1.Etapa`, entre PARTIDA e FIM: **LEBRE, FOGUEIRA, LAGO, CABANA, TEMPLO**. Trocar o nome do arquivo salvo (`SALVO`) quando a ordem mudar. Textos em `textos/capitulo1.json`; o manual da cabana usa `Folha` (textos em `textos/escritos.json`).

**3. Lebre** (`cacada.gd`), no espírito da caça ao cervo do God of War:
- **Já escrito na nuvem (22/12, 20h15), sem foto e ainda desligado da história:** peças `galho`, `lanca` (ponta em +Y no Godot, origem na mão) e `gravetos` (`blender/casa/achados.py`), `pegada_lebre.png`, `shaders/lebre.gdshader`, `scripts/historia/lebre.gd` (percebe, ergue a cabeça, emite `assustou`; quem cuida dela chama `fugir(pontos)`), `scripts/environments/capinzal.gd` (capim que deita com `pisar`, treme sobre a lebre e mede `cobertura`), `lio.pegar_lanca/soltar_lanca/na_cintura`, mira também agachado (`animador.mira`, perfis `espreita` e `mira`, `camera.aperto` e `camera.mao`).
- **Falta:** `cacada.gd` com a lança em voo e o recolher, as etapas LEBRE em diante em `Capitulo1.Etapa`, as falas em `textos/capitulo1.json`, chamar `capinzal.pisar` com os passos do Lio e nas camas da lebre (raio de 3,2 m, senão o capim a esconde), o robô em `teste_historia.gd` e as fotos. Pontos pensados (x, z): (402.2, -37.6), (409.8, -34.4), (402.4, -41.8), toca (412.2, -36.7), (406.9, -31.4).
- Beira do campo: rastro ("Lebre. Fresco."); galho reto → gesto talhar → lança na mão (`lio.na_mao`).
- Agachado (C) no capim alto ela não o vê. Em pé a menos de 9 m, ou correndo a menos de 14 m, ela levanta (alerta 1,2 s) e foge para o próximo de 5 pontos do campo; o rastro aponta para onde.
- Botão direito mira (`lanca_mira`, só braços), esquerdo arremessa: 17 m/s, queda leve, acerto a 0,35 m. Errou: a lança fica fincada e ele a recolhe; a lebre corre.
- Na terceira fuga ela para no toco da toca, mais perto. Acertou: ajoelha. "Obrigado. Hoje eu como por sua causa."

**4. Fogueira.** Juntar 3 gravetos, acender (gesto acender), comer e dormir são a cutscene; o que se joga é juntar e acender. Escurece de "crepusculo" para "noite". Acorda com a fogueira em brasa e a luz parada entre as árvores: "Você de novo."

**5. Lago** (`lago_luta.gd`). Segue a luz (`luz.conduzir(jornada.curva...)`; as runas das pilhas de pedra acendem quando ela passa). Na praia a luz apaga, os grilos calam, anéis na água (`lago.anel`), `lago.sombra` sobe. Três criaturas saem da água, uma de cada vez e depois duas (Caminhante com ficha nova "afogado": mais lento, pinga, sem poder de longe). Só golpes e esquiva; sem poderes. No fim: "Não eram bichos. O senhor tinha razão." A luz volta e vai para a cabana.

**6. Cabana.** A porta abre sozinha quando a luz entra e as velas acendem (`jornada.acender_velas(true, 2.0)`). Lio: "Outra casa vazia. E as mesmas letras da minha." Examinar mesa, estante, baú (moedas e ervas) e o **manual**: mostra o terceiro gesto, que falta no mural destruído, e a frase "Primeiro acalme o peito. Depois dê forma. Só então solte." Voz: "Eu vou lhe ajudar."

**7. Templo** (`templo.gd`, `mural_partido.gd`, `montagem.gd`, hora "templo"), refeito em 24/12: sem poderes. Sete pedaços de pintura no chão (E ergue, a luz ronda o que falta); diante de cada parede abre a montagem (mouse leva, clique pega e solta, roda vira). Com as três prontas vem a visão, a luz conta e pede que ele a siga. O terceiro mago inteiro é `texturas/afresco/perdido.jpg` (`afresco.py inteiro`).

**8. Sonho jogável** (por último): menino segue a mãe pela aldeia em chamas até o carvalho.

## Cutscenes para filmar no PC de casa
Guia completo, com planos, regras e divisão de arquivos: **`CENAS.md`**.
1. Cozinhar e comer (gestos cortar, mexer e comer prontos).
2. A conversa com o senhor (cena 8 do roteiro); o senhor ainda não tem modelo: fazer no molde de `blender/familia.py`.
3. Fogueira: assa a lebre, come olhando o fogo, dorme; a luz volta.
4. Cabana: a porta abre sozinha e as velas acendem uma a uma.
5. Templo: as visões surgindo e o primeiro fogo; fim do capítulo.

## Depois do capítulo
Upgrade de toda a jogabilidade, a pedido dele (22/12, 16:47), começando pela avaliação dele do combate e da movimentação.

## Lio vira o mago de luz (cena pronta, 22/12)

- Rodar: `-- --transforma` (três planos: a luz entra no peito, anéis e runas em volta dele, o gigante sobe com auréola e asas).
- `scripts/magic/gigante_luz.gd` (`GiganteLuz`): o mago gigante. `surge` forma o corpo, `abre` estende as asas, `forca` é o brilho, `tocar(nome)` usa qualquer animação do Lio. É a mesma peça para o golpe especial no combate.
- `scripts/historia/transformacao.gd` (`Transformacao`): a cena. `testes/filma_transformacao.gd` filma cada plano (`TRECHO=a|b|c`, com `--write-movie`).
- Em casa: filmar em 1920x1080 a 60 quadros, ligar ao golpe especial (barra cheia) e dar as magias gigantes a ele.

## O mago gigante de luz é jogável (22/12)

Decisão do Guilherme: o especial não é cena. O Lio conjura como qualquer feitiço, cresce, e quem joga controla o mago gigante.

- `scripts/magic/especial_luz.gd` (`EspecialLuz`, em `combate.especial`): barra (`carga`), fases (prepara, cresce, gigante, encolhe), tamanho, duração, alcance e dano nas constantes do começo.
- Teclas: X (ou apertar o analógico direito) com o aro dourado cheio. Gigante: os mesmos golpes e a esquiva, F = chuva de luz (`chuva_luz.gd`), X = clarão, que encerra. Um golpe nele gasta a luz, não a vida.
- Como funciona: `lio.escala` cresce o corpo todo (`player_controller.gd`), o `GiganteLuz` copia a pose osso por osso (`montar(lio, escala, true)`), câmera, passada, alcance e efeitos seguem `escala` e `combate.porte`. Os monstros param na barra do manto (`lio.sobra()`).
- Liberado só no Campo de prova (`Progresso.especial`), com a barra já cheia. Na história: ligar `Progresso.especial = true` quando ele achar o que desperta o poder.
- Conferir: `SO=especial godot --headless --fixed-fps 60 --path lio -- --campo --teste`. Filmar: `-- --especial` (`testes/filma_especial.gd`).
- Falta: medir FPS com ele em cena no PC de casa, ouvir os sons e, na cena `luta_gigante.gd`, tirar a árvore da frente da câmera no último trecho.
