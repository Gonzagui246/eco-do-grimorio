# Lio, Capítulo 1: roteiro de filmagem revisado (23/12/2026)

Revisão dos roteiros que já existiam (`docs/LIO_ROTEIRO_CAPITULO_1.md`, `lio/CENAS.md` e as falas do jogo), escrita na nuvem com o PC de casa desligado. **É proposta: nada foi montado nem testado no jogo.** Onde este texto e o roteiro antigo divergirem, vale este depois do ok do Guilherme.

- Falas prontas para juntar: `capitulo1_mudancas.json`. Escrituras: `ESCRITURAS.md` e `escritos_mudancas.json`.
- Falas marcadas com ★ são novas ou mudaram. As outras já estão no jogo ou no roteiro antigo.

## Regras de todas as cenas

1. **Sem som.** Tudo tem de se entender só com imagem e legenda. Os sons entram no fim, com o Guilherme.
2. **O segredo do cajado.** Nenhum plano junta o cajado e o retrato, nem corta de um para o outro. Lio nunca olha para o cajado logo depois de ler "Seu avô". Nas pinturas do templo, o rosto de quem segura o cajado fica gasto ou estourado de luz, para ninguém reconhecer o retrato.
3. **O rosto da mãe nunca aparece inteiro.** Lio diz que não lembra dele.
4. **A palavra "mago" só sai da boca do senhor.** A luz diz "feitiços".
5. Um plano, uma informação. Corte no gesto, não no meio da fala. A câmera se move devagar e para antes de cortar.
6. Noite azul fria e névoa. Quente só o que é fogo. Dourado só o que é magia.
7. Legenda com até 92 letras, para caber no tempo de leitura do jogo.

**Lentes** (sensor de 36 mm, o padrão do Blender, em 16:9) e o `fov` vertical igual no Godot: 24 mm = 46 · 28 mm = 40 · 35 mm = 32 · 50 mm = 23 · 65 mm = 18 · 85 mm = 14.

**O fio que liga as cenas.** Três imagens voltam ao longo do capítulo, e é isso que substitui explicação:
- *O segundo lugar:* a tigela vazia (comida), a mesa para dois (senhor), a segunda tigela de pó, a cadeira virada (partida), o pedaço de carne separado (fogueira).
- *A porta encostada:* "Ninguém trancava a porta", a porta aberta na volta, a que Lio deixa encostada ao partir, a da cabana.
- *A mão:* a da mãe puxando a dele, as mãos dele na conversa, a palma do manual, o primeiro fogo.

## Ordem de trabalho sugerida

| Ordem | Cena | Como fazer | Duração |
| --- | --- | --- | --- |
| 1 | Primeiro fogo | vídeo no Blender (já começado) | 48 s |
| 2 | Conversa com o senhor | vídeo no Blender | 3 min 54 s |
| 3 | O que a casa guardava | no jogo, planos novos | 60 s, fora a leitura |
| 4 | Visões do templo | no jogo ou vídeo | 40 s |
| 5 | Fogueira | no jogo | 50 s |
| 6 | Lago | no jogo | 26 s e 14 s |
| 7 | Partida | no jogo | 24 s |
| 8 | Cabana | no jogo | 30 s |
| 9 | Lebre | no jogo | 16 s |
| 10 | Sonho jogável | por último, como combinado | 90 s jogáveis e o filme de 39 s |

---

## 1. A conversa com o senhor (cena 8)

**Lugar:** sala do senhor, noite, fogo alto. **Duração:** 3 min 54 s (183 s de falas, pela conta de leitura do jogo).
**O que a cena faz:** Lio entra para ajudar e sai sabendo que a pergunta é ele.
**O que mudou:** a versão do jogo tinha 15 falas e perdera a frase central da bíblia ("Você tem potencial para se tornar um grande mago"). Ela voltou, junto com "Talvez até consiga enfrentar aquilo que destruiu este mundo". O "bobo" vem logo depois, como o Guilherme pediu. "As sete caíram antes do amanhecer" virou "Foi quando elas começaram a cair", porque o registro do forjador conta 16 dias de cerco.

**O senhor** aparece aos poucos: mãos, silhueta, meio rosto. Nunca de corpo inteiro na luz, nunca de pé. Ele não come, não toca na tigela dele e não faz sombra na parede (o detalhe não é apontado; quem rever a cena percebe).

| # | s | Lente | Plano | Falas |
| --- | --- | --- | --- | --- |
| 1 | 8 | 28 mm | De dentro, atrás da cadeira de balanço vazia de luz. A porta abre e Lio é só um recorte azul no batente. A câmera avança um palmo. | |
| 2 | 8 | 50 mm | Lio da cintura para cima, mão ainda na porta. Os olhos vão ao fogo, à mesa, à cadeira. | **Lio:** Ouvi alguém pedir socorro. O senhor está ferido? |
| 3 | 7 | 65 mm | Só as mãos do senhor no braço da cadeira, luvas sem dedos. A cadeira para de balançar quando ele fala. | **Senhor:** Entre. Feche a porta, a noite é curiosa. |
| 4 | 11 | 35 mm | Por cima do ombro do senhor, ele em silhueta contra o fogo. Lio dá dois passos. | **Lio:** O senhor precisa de ajuda? **Senhor:** Não sou eu quem precisa de ajuda. É você. |
| 5 | 9 | 50 mm | De cima da mesa: duas tigelas, uma solta vapor, a outra não. Lio entra no quadro e senta na ponta do banquinho, perto da porta. | **Lio:** Acho que há um engano. **Senhor:** Há vários. Sente-se. A sopa esfria. |
| 6 | 25 | 65 mm | Meio rosto do senhor, a outra metade no escuro. A câmera chega bem devagar. Corta para Lio, incrédulo, em "Histórias de criança". | **Senhor:** Este vale teve sete aldeias. Da janela de uma se via a luz da outra. / ★ Ninguém trancava a porta. Havia quem cuidasse disso. Protetores. / Curavam febre com a palma da mão. Acendiam o fogo sem pederneira. **Lio:** Histórias de criança. **Senhor:** Também achei. Até ver. |
| 7 | 15 | 35 mm | O fogo, com os dois recortados nas bordas. As chamas baixam quando ele fala da noite. | **Senhor:** ★ Depois veio uma noite em que o céu mudou de cor. Foi quando elas começaram a cair. / Andei por lá depois. O trigo no celeiro. O gado, vivo. O ouro, na gaveta. |
| 8 | 13 | 85 mm | A colher do Lio subindo. Para no ar em "procurar". | **Senhor:** Aquilo não veio tomar nada. Veio procurar alguém. **Lio:** Procurar quem? **Senhor:** Coma. Você está magro. |
| 9 | 26 | 50 mm | Campo e contracampo, os dois na mesma altura. Lio fala olhando para a tigela. Em "Eu sobrevivo" fica nele dois segundos a mais. | **Senhor:** ★ Quase não vejo você por estas bandas. Como leva a vida? **Lio:** Corto lenha. Caço. Durmo. **Senhor:** Isso é o que você faz. Perguntei como vive. **Lio:** Não vejo sentido neste mundo. Nunca mais tive ninguém da minha família. / Eu sobrevivo até quando conseguir. |
| 10 | 39 | 65 mm | O senhor se inclina para a luz: é o máximo que se vê dele. Os olhos claros não refletem o fogo. Volta para Lio em "camponês"; ele quase ri. | **Senhor:** E como achou esta casa? Ela não fica no caminho de nada. **Lio:** Segui uma luz. Ela falava. **Senhor:** Os protetores também viam o que os outros não viam. É assim que começa. / Você tem potencial para se tornar um grande mago. / ★ Talvez até consiga enfrentar aquilo que destruiu este mundo. **Lio:** Eu sou um camponês. Nunca fiz nada além de sobreviver. **Senhor:** Então é um bobo. Guardou uma casa a vida toda e nunca perguntou o que ela guardava. |
| 11 | 9 | 85 mm | Rosto do Lio. Ele não disse o nome dele. Os olhos sobem devagar. **Nenhuma fala explica.** | **Senhor:** Encontre o seu sentido, Lio. Os seus teriam orgulho de ver você procurar. |
| 12 | 34 | 50 mm | A câmera dá um quarto de volta em torno do Lio. A cada resposta há menos do senhor no quadro: ombro, mão, só o encosto da cadeira. | **Lio:** ★ Eu sonho com a minha mãe. Ela corre comigo e me deixa numa árvore. **Senhor:** E nunca se perguntou por que ela correu de volta para o fogo? **Lio:** Eu não falei de fogo nenhum. **Senhor:** ★ A mata cheia daquilo, e nenhuma olhou dentro do oco. Acha que foi sorte? **Lio:** Sempre achei. **Senhor:** Um oco daquele tamanho não nasce. Alguém o cavou, semanas antes. **Lio:** Quem? |
| 13 | 12 | 65 mm | Lio abaixa a cabeça. A câmera desce com ela até as mãos, em volta da tigela. A luz quente nas mãos vai ficando azul enquanto ele pergunta. | **Senhor:** Você passou a vida pisando na resposta. **Lio:** O senhor conheceu a minha família? O que aconteceu com ela? |
| 14 | 12 | 28 mm | Ele levanta a cabeça. O mesmo quadro do plano 1, agora por trás do Lio: lareira morta, pó, teias. A cadeira ainda balança. Duas balançadas e para. | |
| 15 | 6 | 50 mm | O mesmo quadro do plano 5: duas tigelas. A dele solta vapor. A outra está cheia de pó. Escurece. | |

**Como acertar o sumiço:** os planos 1 e 14, e 5 e 15, usam a mesma câmera. O olho compara sozinho. O apagar da luz acontece no plano das mãos, sem corte.

---

## 2. O que a casa guardava (cena 10)

A busca pelas tábuas continua jogável, como está. A mudança é na mesa.

**Lugar:** casa do Lio, amanhecer, vela acesa e porta aberta. **Duração:** 60 s, fora o tempo de leitura.
**O que mudou:** o desenho do cajado inteiro sai do diário e a frase "O cajado fica. Está partido, mas madeira boa não esquece" também. As duas entregavam de quem ele era. Agora o cajado fica **encostado na parede, fora do quadro**, desde que Lio senta. Hoje ele está encostado na mesa, junto do retrato.

| # | s | Lente | Plano | Falas |
| --- | --- | --- | --- | --- |
| 1 | 7 | 35 mm | Da porta para dentro. Lio de costas, a vela pequena, o dia atrás da câmera. Na mesa: o diário, a folha do senhor, o retrato virado de lado. | |
| | | | *O jogador lê o diário.* | |
| 2 | 6 | 65 mm | As mãos dele põem a folha do senhor ao lado do diário. O círculo partido se repete nas duas. | |
| 3 | 13 | 85 mm | Rosto, luz de vela. Na segunda fala ele fecha os olhos. | **Lio:** Foi ele quem cavou o oco. / E ela não me deixou. Ela levou aquilo embora. |
| 4 | 9 | 50 mm | O polegar corre pela capa e para onde ela engrossa. A faca entra, a capa se abre. | **Lio:** Esta capa é grossa demais. |
| | | | *O jogador vê o mapa e se concentra para o caminho aparecer.* | |
| 5 | 6 | 65 mm | A vela se apaga sozinha. A fumaça sobe reta e entra num raio de sol. | |
| 6 | 19 | 28 mm | Por trás dele, a porta aberta e a estrada. Ele se levanta e vai até o batente. A sombra dele chega até a segunda cadeira. | **Lio:** Trinta e cinco invernos esperando que ela voltasse. / Ninguém me contou que era eu quem tinha de ir. |

"Trinta e cinco" é o número que vale: Lio tem uns 40 anos. O roteiro antigo dizia quarenta.

### Abertura da manhã (as quatro frases antes do treino)

As imagens ficam as mesmas. As frases antigas eram de quem ainda não tinha lido o diário.

1. Ruína: ★ "Esta mata já teve vozes."
2. Poço: ★ "Havia um poço. A gente disputava quem puxava o balde."
3. Cavalinho: ★ "Depois vieram as criaturas. Eu não vi nada. Só ouvi."
4. A casa: ★ "A vida inteira lembrei dos gritos. Hoje sei para onde eles iam."

---

## 3. A partida

**Lugar:** casa e portão, fim da tarde. **Duração:** 24 s. **Hoje** a tela só escurece e mostra o mapa. A despedida da casa faltava.

| # | s | Lente | Plano | Falas |
| --- | --- | --- | --- | --- |
| 1 | 5 | 50 mm | A lareira apagada. A mão dele espalha a cinza. | |
| 2 | 6 | 35 mm | A mesa com duas cadeiras. Ele encaixa a dele. Olha a outra e a deixa virada para a porta. | |
| 3 | 8 | 65 mm | Do lado de fora, a mão no trinco. Vai fechar, para e só encosta a porta. | **Lio:** ★ Se ela voltar antes de mim, está aberta. |
| 4 | 5 | 24 mm | Do alto da trilha: a casa pequena, uma pessoa saindo pelo portão, a mata sem fim. Funde com o mapa, que já existe. | |

Texto novo na chave `porta_encostada`. Gesto: `alcancar` serve para o trinco.

---

## 4. A lebre

**Lugar:** campo de capim. **Duração:** 16 s, depois do acerto. A caça em si não muda.

| # | s | Lente | Plano | Falas |
| --- | --- | --- | --- | --- |
| 1 | 4 | 35 mm | Capim alto, vento. A lança em pé, sozinha, no meio do campo. Lio entra por trás dela. | |
| 2 | 5 | 50 mm | Ele se ajoelha. A lebre fica escondida pelo capim: vê-se só a mão descendo. Nada de sangue. | |
| 3 | 7 | 65 mm | Rosto baixo, a mão parada sobre o bicho. Espera um instante antes de falar. | **Lio:** Obrigado. Hoje eu como por sua causa. |

Corta no gesto de erguer. A lebre já aparece na cintura dele.

---

## 5. A fogueira

**Lugar:** acampamento, do anoitecer à madrugada. **Duração:** 50 s.
**O que mudou:** hoje ele senta, fala e dorme. Entraram a carne, o pedaço separado e a carta relida, que lembra por que ele está ali.

| # | s | Lente | Plano | Falas |
| --- | --- | --- | --- | --- |
| 1 | 6 | 50 mm | A lebre no espeto, as mãos girando (`assa`). A gordura cai e o fogo sobe. | |
| 2 | 7 | 35 mm | Ele come (`come_carne`). Corta um segundo pedaço, põe numa pedra limpa do outro lado do fogo e só então percebe o que fez. | |
| 3 | 10 | 50 mm | De perfil, o fogo entre a câmera e ele, a pedra com a carne em primeiro plano, fora de foco. | **Lio:** Primeira noite longe de casa. / Ninguém no mundo sabe que eu estou aqui. |
| 4 | 6 | 85 mm | A folha do senhor na mão, contra a luz do fogo. A sombra dos dedos cobre a letra. Ele a dobra. | |
| 5 | 4 | 28 mm | Aberto. Ele deitado, o fogo é um ponto na mata. Escurece. | |
| 6 | 10 | 35 mm | Horas depois, na altura do chão: brasa em primeiro plano, árvores azuis atrás. Entre elas uma claridade dourada que cresce sem fazer barulho. | |
| 7 | 7 | 65 mm | Os olhos dele já estavam abertos. O dourado chega neles antes de a gente ver a luz. Ele não se assusta. | **Lio:** Você de novo. |

---

## 6. O lago

**Chegada, 26 s.** O jogador já vem seguindo a luz.

| # | s | Lente | Plano | Falas |
| --- | --- | --- | --- | --- |
| 1 | 7 | 24 mm | O lago inteiro, liso. A luz desliza pelo píer e o reflexo vai embaixo dela, igual. | |
| 2 | 6 | 50 mm | Na ponta do píer a luz apaga. **O reflexo continua na água mais um segundo**, e então afunda. | |
| 3 | 4 | 65 mm | Lio na praia. O ar da respiração aparece. | **Lio:** Os grilos pararam. |
| 4 | 5 | 35 mm | Rente à água. Um anel, outro, um terceiro mais perto. Nada à vista. | |
| 5 | 4 | 50 mm | Uma mão escura pousa na madeira do píer, devagar, como quem sai do banho. Os veios roxos acendem. Devolve o controle. | |

A luta é a que já existe.

**Depois da luta, 14 s.**

| # | s | Lente | Plano | Falas |
| --- | --- | --- | --- | --- |
| 1 | 8 | 50 mm | Lio de pé na água rasa, ofegante (`cansado`). A fumaça da última criatura sai pela água, no sentido contrário ao do vento. | **Lio:** Não eram bichos. O senhor tinha razão. |
| 2 | 6 | 28 mm | O reflexo dourado acende primeiro, no fundo. Depois a luz, em cima. Ela já vai para a outra margem. | |

---

## 7. A cabana

**Duração:** 30 s, em dois pedaços.

| # | s | Lente | Plano | Falas |
| --- | --- | --- | --- | --- |
| 1 | 5 | 35 mm | A porta está encostada, como a dele. A luz passa pela fresta e ela abre sozinha. | |
| 2 | 8 | 28 mm | De dentro, escuro. As velas acendem uma a uma, da porta para o fundo. A última é a que está em cima do livro. | |
| 3 | 8 | 50 mm | Lio no batente, o mesmo recorte de quando entrou na casa do senhor. | **Lio:** Outra casa vazia. / E as mesmas letras da minha. |
| | | | *O jogador vasculha e lê o manual.* | |
| 4 | 9 | 65 mm | A mão dele sobre o desenho da mão aberta, do mesmo tamanho. A luz chega por cima do ombro e a página fica dourada. | **Lio:** ★ A letra do senhor. E isto não é reza. É instrução. **Voz:** Eu vou lhe ajudar. |

**O que mudou:** a letra do manual já é a mesma das folhas do senhor. Agora Lio repara nisso, e a última folha dele avisa que existe uma cabana. As duas casas viram uma história só: ele subiu procurando a mãe do Lio e parou ali.

---

## 8. O templo

### 8a. As visões, 40 s

A luz já disse "Se concentre! Você verá o que ainda não vê." e o jogador segurou o botão direito.

| # | s | Lente | Plano | Falas |
| --- | --- | --- | --- | --- |
| 1 | 6 | 65 mm | Rosto do Lio de olhos fechados. O vento no cabelo para. Folhas param no ar. | |
| 2 | 8 | 28 mm | Atrás dele, o pátio vazio. Uma linha dourada desenha uma mão, um braço, um corpo. Depois outro. São cinco. Eles não olham para ele. | |
| 3 | 7 | 50 mm | Um dos corpos de luz passa por Lio como se ele não estivesse ali. Ele recua meio passo. | **Lio:** Como pode? Como eles fazem isso? |
| 4 | 8 | 35 mm | Os cinco fazem os três gestos juntos. A luz para ao lado do rosto do Lio. | **Voz:** Todo aquele que encontra a sua potência interior consegue conjurar feitiços. |
| 5 | 11 | 85 mm | Lio olha as próprias mãos: calo, corte, fuligem. | **Lio:** Eu consigo conjurar feitiços? **Voz:** Somente quem conjura feitiços pode me ver e ter essas visões. |

Um dos cinco é bem menor que os outros, da altura do boneco pequeno do quintal. Ninguém comenta.

### 8b. O primeiro fogo, 48 s (vídeo)

Entra depois da segunda sequência certa, como já está no jogo. **O tamanho importa:** é um fogo pequeno, torto, que ele quase não segura. O exagero das magias vem depois, quando ele aprende.

| # | s | Lente | Plano | Falas |
| --- | --- | --- | --- | --- |
| 1 | 6 | 50 mm | De frente, da cintura para cima. Mão no peito. O peito sobe, desce e para. (`fogo_peito`) | |
| 2 | 6 | 85 mm | As mãos em círculo. Entre elas o ar treme, como sobre uma pedra quente. Nada ainda. (`fogo_circulo`) | |
| 3 | 5 | 85 mm | Uma faísca. Some. Outra. Fica. É do tamanho de uma semente e tem dourado por dentro. | |
| 4 | 5 | 65 mm | Os olhos dele, com o ponto dourado dentro. Primeiro o susto; ele não solta. | |
| 5 | 4 | 35 mm | De lado. A palma abre e o feixe sai torto, comprido, irregular. O braço dele vai para trás com o tranco. (`fogo_palma`) | |
| 6 | 3 | 28 mm | De trás do boneco. O feixe vem na direção da câmera e bate na madeira. | |
| 7 | 7 | 35 mm | Aberto, de trás do Lio. O boneco queima. Os cinco corpos de luz viram o rosto para ele, todos juntos, e se desfazem. | |
| 8 | 6 | 65 mm | Lio olha a palma. Não há queimadura. A luz gira em volta dele, depressa, pela primeira vez alegre. | **Voz:** Você conseguiu! |
| 9 | 6 | 50 mm | Ele quase sorri. A claridade no rosto cresce demais. Ele vira a cabeça: o fogo passou para o segundo boneco. Devolve o controle. | **Lio:** O boneco. Vai pegar no resto! |

No plano 9 o segundo boneco só chamusca. No jogo continua um fogo só para apagar.

**Depois de apagar** ficam as falas que já existem ("Isso saiu de mim. / E fogo nenhum tem essa cor.") e a fumaça lá embaixo.

---

## 9. O sonho jogável (por último)

**Duração:** 90 s de jogo mais o filme de 39 s que já existe. Câmera a 1 metro do chão. Só se anda; não há como perder.
**De onde ele sai:** um punhado de casas na beira da mata, perto da ruína dos vizinhos. O Carvalhal queima ao longe, do outro lado da montanha, só um clarão no céu.

| Momento | O que o jogador faz | O que se vê | Falas |
| --- | --- | --- | --- |
| 1. Acordar, 12 s | nada | Tela preta. Uma mão com luz de fogo por trás entra e puxa. Da mãe se vê a mão, a manga, a trança. | **Mãe:** Lio! Lio, acorda! / Minha mão. Não solta a minha mão. |
| 2. A porta, 18 s | segue a mãe | Faíscas passam **contra** o vento que dobra o capim. | **Menino:** O fogo está indo contra o vento. **Mãe:** ★ Eu sei. Desse fogo você não precisa ter medo. |
| 3. O vulto, 20 s | segue | Entre duas casas, na fumaça, algo grande acompanha sem pressa. Se o jogador vira a câmera para lá, a mão da mãe puxa e o olhar volta. | **Menino:** Mãe, o que é aquilo? **Mãe:** Não olha. Olha para mim. Só para mim. |
| 4. O telhado, 20 s | desvia por baixo de uma viga | O telhado cai atrás deles e fecha a volta. O cavalinho de madeira fica no chão. | **Menino:** E o vovô? **Mãe:** Ele já fez a parte dele. Corre. |
| 5. A mata, 20 s | segue | O fogo vai ficando para trás e tudo escurece. O carvalho aparece. Emenda no filme. | |

**Se ele fica para trás,** ela volta até ele: "Aqui! Comigo!" ou ★ "Só mais um pouco, meu amor." Nunca é bronca.
**"Olha para mim":** quando o jogador obedece, o rosto dela está contra o fogo, só recorte. É por isso que ele não lembra.
Falas na chave nova `sonho_jogavel`.

---

## Onde mexer no jogo (para o Claude Code do PC)

| Cena | Arquivo |
| --- | --- |
| Conversa | `scripts/historia/cenas/conversa.gd`. As falas novas mantêm os seis `corta`, então a versão provisória continua rodando. Os movimentos de câmera dela têm de 9 a 16 s e os trechos agora têm cerca de 26, 25, 25, 62 e 45 s: até o vídeo ficar pronto, aumentar os segundos. |
| Mesa e partida | `scripts/historia/volta.gd`: em `_na_mesa`, tirar o cajado de junto da mesa; em `partida`, a despedida antes do mapa |
| Lebre e fogueira | `scripts/historia/cacada.gd`: `_agradece`, `_noite` |
| Lago e cabana | `scripts/historia/lago_luta.gd`: `_apaga`, `_volta`, `cabana` |
| Templo | `scripts/historia/templo.gd`: `_visoes`, `_o_primeiro_fogo` |
| Sonho | `scripts/historia/sonho.gd` fica como está; o trecho jogável é novo |
