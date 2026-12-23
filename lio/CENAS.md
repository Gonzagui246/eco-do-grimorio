# Cenas do Capítulo 1: guia para criar no PC de casa

**Por último (Guilherme, 22/12, 21h30).** Antes vêm a jogabilidade e o cenário. O modelo do Lio também vai mudar antes das cenas, então planos e pegas serão revistos com ele: `SONDA` mede as mãos em cada gesto e `CAMERAS` fotografa vários enquadramentos do mesmo instante (as duas em `testes/filma_cena.gd`, com `-- --cena=comida`).

Pedido do Guilherme (22/12, 20h04): **a criação das cenas roda no PC dele** (`D:\Jogo Mago`). A nuvem escreve só o que se joga. Falas e intenção de cada cena: `docs/LIO_ROTEIRO_CAPITULO_1.md`.

## Regras
- **Sem som por enquanto** ("Vou fazer o audiovisual no final", 19h). Nada de trilha, voz ou efeito novo.
- Atmosfera de RE4 remake: noite azul fria, névoa, pouca luz, tudo dessaturado; só a magia é saturada (dourado). O interior da casa do Lio está aprovado e **não muda**.
- O Lio ainda não parece mago, e a palavra "mago" só sai da boca do senhor. O avô continua um segredo.
- Cena curta e com respiro: cada plano mostra uma coisa. Câmera lenta, com começo e fim macios (`cena.plano`), nunca parada nem girando à toa. Enter pula.
- Legendas pelo `cena.fala(texto, pausa, da_luz, do_senhor)`; os textos ficam em `textos/capitulo1.json`.

## Como se faz
- Cada cena é um arquivo em `scripts/historia/cenas/`, com `static func tocar(cap: Capitulo1)`. Já existem `comida.gd` (vazia) e `conversa.gd` (provisória, só legendas). O jogo já as chama na hora certa.
- `cap.cena`: `comeca()`, `plano(de, olha_de, para, olha_para, segundos, campo_ini, campo_fim)`, `acompanha(nó, altura, de, para, segundos)`, `espera(s)`, `fala(...)`, `termina()`. `cap.tela.escurecer(alfa, segundos)`.
- `cap.lio`: `teleportar(ponto, rumo)`, `animador.tocar(gesto)`, `animador.duracao(gesto)`, `sentar(true)`, `na_mao(peça)`, `empunhar(peça)`, `caminho = [pontos]`. Peças soltas: `PecasLenha.criar("tigela_cheia")` (nomes no próprio arquivo).
- Rodar só um trecho: `ETAPA=1 ULTIMA=1 godot --path lio -- --historia` (etapas em `Capitulo1.Etapa`). Fotos: `FOTO_CADA=1 FOTO_DE=0 FOTO_ATE=60 FOTO_PASTA=pasta`. Vídeo: `--write-movie pasta/q.avi --fixed-fps 60 --resolution 1920x1080`.
- **Olhe as fotos em tamanho cheio antes de dar por pronta.** Procure: mão atravessando objeto, pé fora do chão, cabeça cortada, rosto no escuro, câmera dentro de móvel, objeto que some ou pula entre planos.
- O modelo do Lio tem 80 mil triângulos no rosto e cabelo em fios: ele aguenta plano fechado.

## Ordem
### 0. Luz final do mapa
`python blender/casa/jornada.py -- 48` (a nuvem fez com 4 amostras e a sombra está granulada). Antes, copie `lio/assets/environments/jornada/` para `backup\2026-12-22_jornada_48\`. O `jornada.glb` tem de ficar abaixo de 100 MB. Depois, fotos de cada lugar: `FOTO=campo,acampamento,lago,cabana,templo godot --path lio -- --jornada --fotos=pasta`.

### 1. A comida (cena 3) · `cenas/comida.gd` · 37 segundos
**Montada e tocando no jogo (22/12).** Falta ele avaliar, gravar o vídeo mudo e rever com o Lio novo.
Dentro de casa, fogo alto, velas acesas, azul só na janela. Gestos prontos: `cortar` (3,6 s), `mexer` (9 s, prova e faz careta), `comer` (13 s, sentado). Peças: caldeirao, tabua, raizes, faca, tigela, tigela_cheia, colher.
1. Bem perto: as mãos cortando raízes na tábua, o fogo desfocado atrás.
2. De baixo, com o caldeirão na frente: ele mexe, prova, faz careta. O vapor passa na luz.
3. Aberto, do lado da janela: a mesa com dois lugares. Ele senta sozinho.
4. Perto da mesa: ele serve uma tigela, estica a mão para a segunda, para no meio do caminho e desiste.
5. De perfil, com o lugar vazio em primeiro plano: ele come. "Falta sal. Sempre falta sal."
6. A câmera recua devagar até caber o lugar vazio inteiro. Escurece.

### 2. A conversa (cena 8) · `cenas/conversa.gd` · uns três minutos, com o texto inteiro do roteiro
**O senhor.** Modelo novo no molde de `blender/familia.py` (mesmo esqueleto e animações do Lio), saída em `assets/characters/senhor/`. Uns 80 anos, magro, encurvado, barba branca curta e malfeita, casaco de lã pesado e remendado, luvas sem dedos, olhos muito claros. Não pode lembrar o avô do retrato (barba comprida, coque, contas no pescoço).
**Como ele aparece.** Aos poucos: primeiro as mãos no braço da cadeira de balanço, depois a silhueta contra o fogo, só então o rosto, meio na sombra. Nunca de corpo inteiro na luz.
**Marcação.** Lio entra, olha as duas tigelas e senta no banquinho perto da porta (`BANQUINHO`). O senhor não levanta. A colher do Lio para no ar em "Veio procurar alguém". A câmera chega mais perto dele em "Encontre o seu sentido, Lio" (ele não disse o nome). Em "Você passou a vida pisando na resposta", Lio abaixa a cabeça e a câmera desce para as mãos dele.
**O sumiço.** O fogo morre (`mundo.arredores.acender_velho(false)`). Lio levanta a cabeça: a cadeira ainda balança, vazia; tudo tem pó; só a tigela dele solta vapor. A cadeira é parte da casa (`velho.glb`): separe-a num nó próprio, como `blender/casa/porta.py` fez com a porta.

### 3. As outras, quando a nuvem entregar o trecho jogável delas
Fogueira (assa a lebre, come olhando o fogo, dorme, a luz volta), cabana (a porta abre sozinha, as velas acendem uma a uma) e templo (as visões e o primeiro fogo).

## Quem mexe em quê
| PC de casa | Nuvem |
| --- | --- |
| `scripts/historia/cenas/`, `assets/characters/senhor/`, `blender/senhor.py`, luz de `assets/environments/jornada/` | `scripts/historia/*.gd`, `textos/`, `shaders/`, geometria do mapa, combate |

As falas novas das cenas entram em `textos/capitulo1.json` numa chave própria (`cena_comida`, `cena_conversa`). Antes de cada commit: `git pull --rebase origin claude/project-thread-7kzhe8`, depois `git push` para o mesmo ramo. Não juntar o PR 1.

Ao terminar cada cena: vídeo mudo em `D:\Jogo Mago\videos\`, commit, push e um aviso curto com o que ficou bom e o que ainda incomoda.
