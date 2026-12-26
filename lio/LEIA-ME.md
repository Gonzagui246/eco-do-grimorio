# Lio — A Verdade Esquecida

Projeto Godot 4.8 do jogo novo. O antigo (Eco do Grimório) continua em `godot/`, sem mudanças.

| Para | Use |
| --- | --- |
| Jogar | `jogar_lio.bat` (vídeo integrado: `jogar_lio.bat leve`) |
| Conferir se tudo funciona | `testar_lio.bat` |
| Refazer a casa | `construir_casa.bat` (baixa as texturas na primeira vez) |
| Refazer o personagem | `construir_lio.bat` (só animações: `--so-animacao`) |

## Onde ajustar sem programar

- Velocidade, peso e giro do Lio: `resources/player/movimento_lio.tres`
- Enquadramento da câmera: `resources/camera/` (`casa`, `exploracao`, `foco`, `agachado`)
- Força do fogo, das velas, da lua e da luz rebatida: nó `CasaLio` em `scenes/environments/CasaLio.tscn`
- Sensibilidade e limites da câmera: nó `CameraPivot` em `scenes/player/Player.tscn`

## Blender → Godot

`blender/lio.py` monta tudo: `lio_modelo.py` (corpo), `lio_roupas.py`, `lio_pelos.py`, `lio_textura.py` (texturas PBR), `lio_animacao.py`.
`blender/cajado.py` gera o cajado. A saída vai para `assets/characters/lio/`. O `lio.blend` fica em `blender/` para abrir e editar à mão.

O corpo parte da malha do MakeHuman, cujos recursos gráficos são CC0 (domínio público). Rosto, roupas, cabelo, cajado, texturas e a maior parte dos gestos são próprios. Andar, correr, disparar, passos de lado e para trás, descanso e esquivas vêm da biblioteca [Mesh2Motion](https://github.com/Mesh2Motion/mesh2motion-app), cujos modelos, esqueletos e animações são CC0; cópias em `blender/dados/movimentos/`, convertidas por `blender/lio_captura.py`.
`prepara_base.py` só é necessário para mudar o corpo ou o rosto.

## Casa do Lio

`blender/casa/casa.py` monta a casa seguindo as duas artes em `contexto/referencias/`; `exporta.py` calcula a luz rebatida (guardada na cor dos vértices) e grava `assets/environments/casa/`.
`scripts/environments/casa_lio.gd` põe materiais, luzes, chamas, floresta e colisões. O pátio antigo (`PatioTeste.tscn`) ficou só para o teste automático.

Texturas e objetos escaneados: [Poly Haven](https://polyhaven.com), CC0 (domínio público, sem obrigação de crédito). Lista em `blender/casa/baixa_polyhaven.py`.

O lado de fora é `blender/casa/arredores.py` (casa, quintal, trilha, casa do velho, clareira do carvalho); o interior já aprovado não muda.

O interior da cabana do velho é `blender/casa/velho.py` (`python casa/velho.py 96`, uns 6 minutos; com 4 sai um rascunho em 45 s) e, no Godot, `scripts/environments/casa_velho.gd`. `acender(true/false)` liga e apaga fogo, velas e a luz guardada na malha.
O que enfeita a trilha está em `blender/casa/detalhes.py`; os símbolos da magia, em `blender/runas.py`.
A mãe e o Lio criança são de `blender/familia.py`; os sons, de `blender/sons.py`.

## Sombras leves

Cada luz desenha o cenário de novo só para a sombra. `blender/sombras/sombras.py casa arredores velho jornada aldeia` (15 s) grava em `assets/environments/<lugar>/sombra.dat` uma malha simples para cada peça pesada, e `scripts/systems/sombra_leve.gd` a usa no lugar da peça. **Rode de novo sempre que o GLB do lugar mudar**; se esquecer, o jogo avisa no registro e volta a usar a peça inteira.
`godot --headless --path . res://testes/ContaMalhas.tscn` conta, em 6 segundos, quantos triângulos vão para a tela e para cada luz; `testes/Quadros.tscn` mede os quadros por segundo com a câmera de jogo; `testes/Custo.tscn` e `testes/CustoLio.tscn`, o tempo de cada parte na placa de vídeo.

## Capítulo 1

`scenes/environments/Capitulo1.tscn` é a cena principal; `scripts/historia/capitulo1.gd` conduz as etapas (lenha, lareira, descanso, sonho, luz, casa vazia, volta com as pegadas, despedida, bonecos, partida, fogueira, lebre, lago…) e `textos/capitulo1.json` guarda todas as falas, para mudar sem programar.
As três primeiras etapas ficam em `scripts/historia/inverno.gd`; a conversa, a casa vazia, a volta e a partida, em `scripts/historia/volta.gd`. A tora, a braçada, o machado e o lampião são de `blender/casa/lenha.py`; no Godot, `PecasLenha.criar("machado")`. `lio.na_mao(peça)` troca o cajado, `lio.carregar(peça)` enche os braços e `lio.cajado_visivel(false)` solta o braço direito.
Fotos da história: `FOTO_CADA=2 FOTO_DE=10 FOTO_ATE=30 FOTO_PASTA=pasta ETAPA=1 godot --path . --fixed-fps 20 -- --historia`.
Cenas ao vivo usam `scripts/historia/cutscene.gd`; Enter pula.
Conferir só algumas etapas: `ETAPA=5 ULTIMA=6 godot --headless --path . --fixed-fps 30 -- --historia --pula`.

**Papéis.** `textos/escritos.json` guarda o que está escrito em cada um (folhas do senhor, diário e mapa); `Folha.abrir(pai, "carta")` mostra na tela e guarda na aba Escritos do caderno. Os desenhos são de `blender/escritos.py` (`nomes`, `criaturas`, `diario`, `mapa` ou `retrato`) e do mapa em `docs/mapas/mapa_do_avo.html`. Letras: La Belle Aurore (senhor, OFL) e Homemade Apple (avô, Apache), com as licenças em `assets/fontes/`.
**Objetos vistos de perto.** `Exame.abrir(pai, PecasLenha.criar("retrato"), "Um retrato", 0.84)`; o mouse gira. Embrulho, retrato, diário, folha e vela são de `blender/casa/achados.py`.
Fotos dos dois, sem carregar o mundo: `FOTO=carta,retrato_perto godot --path . res://testes/Papeis.tscn -- --fotos=pasta`.
**Porta da casa.** `mundo.casa.porta(graus, segundos)`: 0 é fechada, 54 é como ela costuma ficar; `porta_ao_vento()` a deixa solta. Quem a separa da casa é `blender/casa/porta.py`.

## Combate

Controles: botão esquerdo = golpe rápido (L), Q ou botão do meio = golpe forte (P), F = poder, 1 a 4 ou a roda do mouse = escolher o poder, espaço = esquiva, X = mago gigante de luz (com o aro dourado cheio; gigante, F = chuva de luz e X = clarão), R = erva, Tab = caderno. Mirar (botão direito) e clicar solta o fogo da mão.

| Novo | Onde |
| --- | --- |
| Golpe | animação em `blender/lio_combate.py`, ficha e sequência em `scripts/combat/golpes.gd`, nome em `GESTOS` de `player_animator.gd` |
| Poder do cajado | ficha em `scripts/magic/poderes.gd` e um arquivo `poder_*.gd` com `soltar(magia)` |
| Monstro | ficha em `scripts/enemies/fichas_monstros.gd` (vida, dano, poderes, experiência, o que deixa) |
| Pertence | `PERTENCES` em `scripts/systems/progresso.gd` |

- `combat_component.gd` lê os botões e as sequências; `efeitos_golpe.gd` tem as peças dos efeitos (selo no chão, poeira, pedras, faíscas, ar que entorta, colunas); `rastro_cajado.gd` é a lâmina de luz do cajado.
- `scripts/enemies/diretor.gd` regula a força da luta pelo desempenho do jogador.
- `scripts/ui/painel.gd` (barras) e `scripts/ui/caderno.gd` (golpes, poderes e pertences).
- Conferir poses: `ANIMA="giro,queda" SAIDA=/tmp/t.png godot --path . res://testes/Tira.tscn`. Fotografar lances: `FOTO=giro,peso godot --path . --fixed-fps 30 -- --luta --fotos=pasta`.

## Magia e criaturas

- `scripts/magic/aneis_magia.gd` (anéis de símbolos) e `fitas_luz.gd` (fitas) são as peças de toda magia; a luz-guia e o fogo (`bola_fogo.gd`, `feitico_fogo.gd`, `impacto_fogo.gd`) só mudam cor, tamanho e ritmo.
- `scripts/magic/magic_component.gd`: mira, preparo e disparo do fogo da mão e dos poderes. Fica desligado até a história liberar.
- Caminhante Sombrio: modelo e movimentos em `blender/caminhante.py`, comportamento e números (vida, dano, tempo de cada golpe) no começo de `scripts/enemies/caminhante.gd`.
- Campo de prova: opção no menu inicial (`scripts/historia/campo_prova.gd`). Teste: `godot --headless --fixed-fps 60 --path . -- --campo --teste`.

## Conjurações feitas no Blender

Tudo o que se mexe vem pronto do Blender; o Godot só toca. Fontes em `blender/conjuracoes/`, saída em `assets/conjuracoes/`.

| Passo | Arquivo | Roda com |
| --- | --- | --- |
| Corpo, mãos e dedos (`chama`, `peso`, `cheia`, `voz`, `mago`; as `_luta` são as curtas) | `lio_conjuras.py <.blend com o Esqueleto>` | bpy |
| Anéis de letras, selo, fitas, pedras e comandos (`Ctl_`) da Chama | `chama_malhas.py` | bpy |
| Placas do chão, onda, coroa de água, frentes de som, asas | `conjuras_malhas.py [peça]` | bpy |
| Letras e selo em campo de distância | `texturas_magia.py` | Python comum |
| Fogo e poeira: simular, filmar e juntar em folhas | `fogo_simula.py`, `fogo_filma.py`, `folha_de_quadros.py` | Blender, bpy, Python comum |

- No jogo: `scripts/magic/conjuracoes/` (`PecaConjurada` toca o arquivo e lê os comandos; `FogoFolha` mostra o fogo; `MaoConjurada` é o que nasce na mão ou na boca; `ChamaVoo`, `ChamaEstouro`, `PesoCampo`, `CheiaOnda`, `CheiaQuebra`, `VozGrito` e `MagoSobe` são o que acontece no mundo). Quem fere e quanto continua em `scripts/magic/feiticos/` e, no especial, em `especial_luz.gd`. Shaders `fogo_folha`, `magia_linha`, `agua_magica` e `ar_som`.
- Qualidade: `PecaConjurada.qualidade` (BAIXA ou ULTRA).
- Conferir sem carregar o mundo: `FOTOS=1.4,2.1 CAMS=perto,voo PASTA=/tmp godot --path . --fixed-fps 30 res://testes/PalcoChama.tscn` (`CONJURA=peso|cheia|voz|mago` troca a conjuração; `BAIXA=1` mostra a leve; `MEDE=1 ATE=4` escreve o tempo por quadro). Na trilha do jogo: `PLANO=perto|voo|jogo` com `-- --chama`.
- `PreparaConjuracoes` lê e desenha tudo uma vez durante a tela inicial, num mundo à parte, para o primeiro uso não travar. Peça nova entra na lista `PECAS` dela.
- Conjuração nova: uma ficha em `lio_conjuras.py`, uma função em `conjuras_malhas.py`, o gesto em `GESTOS` (`player_animator.gd`) e a ficha em `poderes.gd`.

## Cutscenes em vídeo

1. `testes/filma_sonho.gd` filma a cena no Godot: `godot --path . --fixed-fps 24 --write-movie pasta/q_.png -- --sonho`.
2. `finalizacao/sonho.jsx` e `titulo.jsx` são scripts do After Effects, abertos no [EffectCraft](https://github.com/storytold/effectcraft) (livre, MIT/Apache): cor, halo, fumaça, brasas, foco e transições.
3. `finalizacao/junta.sh sonho` monta tudo e grava `assets/filmes/sonho.ogv`. O som sai de `finalizacao/som_sonho.py`.

## Versão para celular

O capítulo inteiro, desde a lenha, abre no navegador do iPhone. `celular/monta.py` reduz as malhas, monta um projeto pequeno e exporta a página (uso no começo do arquivo). A página começa com cerca de 150 MB; cada lugar vem num arquivo próprio (`lugar_<nome>.bin`, 84 MB ao todo) e é baixado por `celular/celular.gd` quando chega a vez dele.

- `celular/toque.gd`: os botões na tela. `Interface.toque` tira das telas as dicas de tecla.
- `celular/usados.txt`: a lista do que entra no pacote. Se o capítulo passar a usar um arquivo novo, ele precisa entrar aqui (`--rastros`, explicado no começo do `monta.py`).
- O progresso fica no navegador. Usa o Lio antigo.

## Modo leve

Para vídeo integrado: `scripts/systems/leveza.gd` (resolução automática, limites no começo do arquivo) e os trechos com `MateriaisCenario.leve`. Nos shaders, `LEVE` e `FORA` ligam as versões simples. Se nem na menor imagem o PC passar de 27 quadros, o jogo sobe o `aperto` (0 a 2: malhas mais simples, menos mato de longe, imagem menor) e guarda em `user://leveza.cfg`; as malhas do cenário só mudam na próxima vez que o lugar for montado. `APERTO=2` no ambiente força. Para ver o que pesa sem placa de vídeo: `PESO=1` com `--regiao=<nome> --fotos=<pasta>` e `--rendering-method gl_compatibility`.
Para medir o peso de cada lugar: `godot --path . --rendering-method gl_compatibility -- --mede`. Jogando, os quadros por segundo ficam no registro do Godot (`user://logs`).

## Etapas (docs/LIO_DIRECAO_TECNICA.md)

1. Personagem e movimentação: movimentação pronta; o modelo do Lio será trocado por um gerado da arte
2. Câmera: feita, aguardando avaliação do Guilherme na casa
3. Combate físico: 13 golpes em 17 sequências, aguardando avaliação; o básico é liberado no treino com os bonecos
4. Magia: fogo da mão e quatro poderes do cajado no campo de prova, aguardando avaliação
5. Inimigos: Caminhante Sombrio (duas fichas, três poderes) no campo de prova, aguardando avaliação
6. Cenário: interior da casa aprovado; exterior refeito, aguardando avaliação
7. Narrativa: capítulo 1 do sonho até a casa do velho, mais rotina e treino
