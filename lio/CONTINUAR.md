# Capítulo 1: onde parou e o que falta (22/12, 17h15)

Ramo: `claude/project-thread-7kzhe8`. Ordem combinada com o Guilherme: **primeiro o que se joga**; tudo que é **cutscene fica para o PC de casa**; o sonho jogável vem por último. Não juntar o PR 1 sem ele pedir.

## Pronto e no GitHub
- Do começo até a casa do senhor, manhã e treino: jogável (`scripts/historia/`).
- Combate, poderes, monstros: Campo de prova.
- **Região da jornada** (`blender/casa/jornada.py` → `assets/environments/jornada/`; `scripts/environments/jornada.gd`, `regiao.gd`, `lago.gd`, `fogueira.gd`). `mundo.ir_para_jornada()` e `mundo.voltar_para_casa()` trocam de região. Lugares em `mundo.jornada.lugares`: entrada, campo, toca, acampamento, fogueira, cama, praia, pier, pier_fim, cabana, porta, manual, bau, patio, templo, mural_cajado, mural_capuz, mural_perdido, mural_circulo, altar. `jornada.bonecos` tem os três do pátio.
- Fotos: `godot --path lio -- --jornada --fotos=<pasta>` com `FOTO=campo,lago,templo,...` (nomes em `testes/fotos_jornada.gd`).
- Lebre com animações (`assets/characters/criaturas/lebre.glb`: comer, alerta, levanta, saltitar, correr, morre, pendurada). A cor está nos vértices (RGB) e o comprimento do pelo no A: falta o `shaders/lebre.gdshader` (fios em 6 camadas pela normal; nenhuma no modo leve).
- Mago de luz (`assets/characters/luz/mago_luz.glb`): mesmo esqueleto do Lio, usa a biblioteca de animações do `lio.glb`. Falta o `shaders/mago_luz.gdshader` (soma, dourado, borda por fresnel; cor do vértice: R = bordado, G = fundo do capuz que some, B = altura, para os pés se desfazerem em luz).
- Gestos novos do Lio (`blender/lio_historia.py`, já em `GESTOS`/`CICLOS`): lanca_mira, arremesso (solta em 42%), talhar, sentado_fogo, assa, come_carne, fogo_peito, fogo_circulo, fogo_palma, feitico (palmas em 70%), queimou, abafa.

## Primeiro, no PC de casa
1. `python blender/casa/jornada.py -- 48` (aqui saiu com 4 amostras: a sombra assada está granulada). Conferir `jornada.glb` < 100 MB antes do commit.
2. Fotos de cada lugar, normal e `--leve`. A conferir: píer novo (o piso agora fica a 60 cm da água), água do lago mais escura, porta da cabana iluminada de frente.
3. FPS real na GTX 1660 e as quatro verificações: `-- --campo --teste`, `-- --teste`, `res://scenes/environments/PatioTeste.tscn -- --teste`, `-- --historia --pula`.

## O que falta jogar, na ordem
Cada trecho é um arquivo em `scripts/historia/`, no molde de `inverno.gd` (recebe `cap: Capitulo1`). Etapas novas em `Capitulo1.Etapa`: LENHA, LAREIRA, DESCANSO, SONHO, LUZ, **CASA_VAZIA, VOLTA**, MANHA, TREINO, **PARTIDA, LEBRE, FOGUEIRA, LAGO, CABANA, TEMPLO**, FIM. Trocar o nome do arquivo salvo (`SALVO`). Textos em `textos/capitulo1.json`; falas das cenas 8 a 10 no roteiro (https://claude.ai/artifact/NKSWcaUdqksQrhgCwtYuKu).

**Folha na tela** (nova em `ui/`): papel com letra à mão, texto e desenho, para folhas do senhor, diário, mapa e manual. E fecha.

**1. Casa vazia e volta** (`volta.gd`). Na casa do senhor, apagada: 4 folhas para achar (parede, escrivaninha, desenhos, relógio). A quarta libera a saída. Em casa ao amanhecer: porta aberta balançando, "Eu fechei esta porta."; tábua levantada (`casa.esconderijo(true)`); embaixo, cajado no pano, retrato e diário; à mesa ele lê o diário, junta com a folha do senhor, descola a capa e acha o mapa. Só aqui ele passa a ter o cajado (o treino vem depois).

**2. Partida.** Mapa do avô na tela com o traço indo da casa até a montanha; corta para `lugares.entrada`, fim de tarde ("entardecer").

**3. Lebre** (`cacada.gd`), no espírito da caça ao cervo do God of War:
- Beira do campo: rastro ("Lebre. Fresco."); galho reto → gesto talhar → lança na mão (`lio.na_mao`).
- Agachado (C) no capim alto ela não o vê. Em pé a menos de 9 m, ou correndo a menos de 14 m, ela levanta (alerta 1,2 s) e foge para o próximo de 5 pontos do campo; o rastro aponta para onde.
- Botão direito mira (`lanca_mira`, só braços), esquerdo arremessa: 17 m/s, queda leve, acerto a 0,35 m. Errou: a lança fica fincada e ele a recolhe; a lebre corre.
- Na terceira fuga ela para no toco da toca, mais perto. Acertou: ajoelha. "Obrigado. Hoje eu como por sua causa."

**4. Fogueira.** Juntar 3 gravetos, acender (gesto acender), comer e dormir são a cutscene; o que se joga é juntar e acender. Escurece de "crepusculo" para "noite". Acorda com a fogueira em brasa e a luz parada entre as árvores: "Você de novo."

**5. Lago** (`lago_luta.gd`). Segue a luz (`luz.conduzir(jornada.curva...)`; as runas das pilhas de pedra acendem quando ela passa). Na praia a luz apaga, os grilos calam, anéis na água (`lago.anel`), `lago.sombra` sobe. Três criaturas saem da água, uma de cada vez e depois duas (Caminhante com ficha nova "afogado": mais lento, pinga, sem poder de longe). Só golpes e esquiva; sem poderes. No fim: "Não eram bichos. O senhor tinha razão." A luz volta e vai para a cabana.

**6. Cabana.** A porta abre sozinha quando a luz entra e as velas acendem (`jornada.acender_velas(true, 2.0)`). Lio: "Outra casa vazia. E as mesmas letras da minha." Examinar mesa, estante, baú (moedas e ervas) e o **manual**: mostra o terceiro gesto, que falta no mural destruído, e a frase "Primeiro acalme o peito. Depois dê forma. Só então solte." Voz: "Eu vou lhe ajudar."

**7. Templo** (`templo.gd`, hora "templo"). Subida com a luz. Os dois murais ensinam o 1º gesto (mão no peito) e o 2º (mãos em volta de um círculo); o terceiro está destruído e está no manual.
- Voz: "Se concentre! Você verá o que ainda não vê." Segurar o botão direito: a respiração fica leve e aparecem os cinco magos dourados treinando nos bonecos.
- "Como pode? Como eles fazem isso?" / "Todo aquele que encontra a sua potência interior, consegue conjurar feitiços." / "Eu consigo conjurar feitiços?" / "Somente quem conjura feitiços, pode me ver e ter essas visões."
- Teclas 1, 2 e 3 fazem os gestos. Ordem errada, ou rápido demais: só fumaça e o gesto queimou. Duas falhas são da história; na terceira tentativa certa sai o feixe de fogo pelas mãos e acerta o boneco. "Você conseguiu!"
- O boneco continua queimando e o fogo cresce: ele tem 12 s para apagar (E, quatro vezes, gesto abafa). Fim do Capítulo 1.

**8. Sonho jogável** (por último): menino segue a mãe pela aldeia em chamas até o carvalho.

## Cutscenes para filmar no PC de casa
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
