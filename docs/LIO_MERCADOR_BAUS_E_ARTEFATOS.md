# Lio: mercador, baús e artefatos

Pedido do Guilherme em 24/12/2026. O que ele definiu está marcado; o resto é proposta do Claude, a confirmar. Resident Evil e God of War são só referência de função: nada de nome, visual ou fala copiados.

**Definido por ele**
- Um mercador, de quem se compram equipamentos que ajudam nos atributos e na vida.
- Artefatos perdidos pelo mapa, que complementam a história.
- Baús com experiência, poções de cura ou runas que aumentam a vida ou a barra de especial.
- O mercador entra a partir do Capítulo 2.
- Os baús entram já no Capítulo 1.
- As runas ficam espalhadas pelo jogo inteiro: cerca de 6 para a vida e 6 para o especial; 3 aumentam uma parte da barra, as outras 3 aumentam o restante. (Leitura do Claude da frase dele: 6 para cada barra, 12 no total.)
- Tudo precisa estar equilibrado.
- De 22/12: o mercador é recorrente e misterioso, aparece em lugares improváveis, traz mercadoria de outras regiões e aceita as moedas dos baús.

## Para que serve cada coisa

| O que se acha | Onde | Para quê |
| --- | --- | --- |
| Experiência | lutas e baús | subir o nível do cajado, das mãos e do Mago de Luz, no caderno (já existe) |
| Moedas das sete aldeias | baús e gavetas das casas mortas, a partir do Capítulo 2 | comprar do mercador |
| Cinza de sombra | criaturas vencidas (já existe, ainda sem uso) | reforçar um equipamento |
| Poção de cura | baús e mercador | cura forte, no frasco verde do cinto; a erva seca continua sendo a cura pequena |
| Runa da Vida (6 no jogo) | baús escondidos | a cada 3, a barra de vida cresce |
| Runa do Clarão (6 no jogo) | baús escondidos, a partir do Capítulo 3 | a cada 3, a barra de especial cresce |
| Artefato | fora do caminho | um pedaço da história |

As moedas combinam com a fala do senhor: "O ouro, na gaveta. Aquilo não veio tomar nada."

**Runas pequenas e runas dos mestres.** As dos mestres são os poderes do cajado. As dos baús são pedras de rio gravadas, do tamanho da palma: Lio fecha a mão, a pedra se desfaz e o risco sobe pelo braço. Só aparecem depois do templo, quando a magia dele já acordou. O caderno mostra quantas faltam ("1 de 3"). Isto substitui a ideia de a barra crescer com escritos de concentração (22/12).

## O mercador

- Chapéu largo, rosto meio coberto por um pano, uma armação de vime nas costas mais alta do que ele, com tudo amarrado para não fazer barulho.
- Um saquinho de sal pendurado num galho avisa que ele está por perto. Ali nenhuma criatura entra. A saudação é sempre a mesma: "Trouxe sal."
- **Ele nunca bate em porta.** Espera do lado de fora, até na casa do Lio. Na última cena do jogo, alguém bate: é ele. "Trouxe sal."
- Não explica quem é nem como sobrevive.
- Reconhece os artefatos. Lio mostra, ele conta de quem era e paga pela história; a peça continua com Lio.

## Equipamentos

Peças pequenas, presas à roupa que Lio já usa, para não trocar o traje. Três lugares, cinco atributos: Vida, Fôlego, Força, Defesa e Foco (volta dos feitiços).

| Lugar | Primeira peça | Efeito |
| --- | --- | --- |
| Cinto | Cinto de couro cru | +15 de vida |
| Faixas dos braços | Linho grosso | os golpes das mãos quebram mais a postura |
| Amuleto | Contas de osso | os feitiços voltam mais depressa |

Cada peça pode ser reforçada duas vezes, com cinza.

## Artefatos do Carvalhal

Seis por região, giráveis na mão, guardados no caderno. Uma frase cada; o conjunto conta a última noite da aldeia.

1. **Cavalinho de madeira** (já existe, na ruína): a peça principal da região.
2. **Boneca de pano** (já existe, no baú do atalho): capuz costurado e mãos abertas, como a figura do mural.
3. **Cachimbo do vizinho** (já tem texto; falta pôr na ruína): ainda cheira a fumo.
4. **Candeia da festa**: sete furos para a luz sair, um deles tapado com cera.
5. **Dedal com linha azul**: a linha não desbotou.
6. **Aldrava de porta**: arrancada, o ferro gasto de tanto bater. O mercador: "Essa eu não compro. Já ouvi bater demais."

Conjunto completo: a página inteira da última noite no caderno e um amuleto que não está à venda.

## Equilíbrio

Números de hoje, lidos no jogo em 24/12, e a proposta. Tudo a conferir com o robô jogando: golpes levados, poções gastas e experiência que sobra em cada luta.

**Onde ficam as runas**

| Região | Vida | Especial |
| --- | --- | --- |
| Carvalhal (Capítulo 1) | 1 | 0 |
| Moinho (Capítulo 2) | 1 | 0 |
| Vau (Capítulo 3, onde o especial desperta) | 1, fecha a primeira parte | 1 |
| Ribeira | 1 | 2, fecha a primeira parte |
| Alta | 1 | 1 |
| Olmo | 1, fecha o restante | 1 |
| Santa Pedra e castelo | 0 | 1, fecha o restante |

**Quanto cada parte dá**

| | Começo | Com 3 runas | Com 6 runas |
| --- | --- | --- | --- |
| Vida | 100 | 125 | 150 |
| Golpes de garra do Caminhante até cair | 8 | 9 | 11 |
| Pancadas do Bruto até cair | 3 | 3 | 4 |
| Tempo como mago de luz | 18 s | 24 s | 30 s |

- O dano das criaturas sobe cerca de 5% por região. Quem acha as runas termina um pouco à frente; quem não acha, ainda consegue passar.
- A barra de especial maior também demora mais para encher (20 acertos hoje, 34 com as 6 runas), então ela não vira golpe de toda hora.
- O jogo já aperta mais quem domina a luta e alivia quem sofre (`diretor.gd`); isso continua.

**Dois desequilíbrios de hoje, a corrigir junto com os baús**
- **Experiência:** o Capítulo 1 dá cerca de 1.150 (lutas e baús). Desde 24/12 ela sobe o nível das armas: 300 para o nível 2 e 900 para o 3, no cajado e nas mãos. No fim do capítulo dá para ter os dois no nível 2 e metade do caminho do 3. **O mercador** fortalece as runas com cinza de sombra: 25 e depois 70.
- **Cura:** caem ou se acham umas 15 ervas para 12 criaturas. Proposta: erva cura pouco, com limite de 5 no bolso; a poção enche a vida, com limite de 2, e só vem de baú e do mercador.

## No Capítulo 1

- **Baús:** já existem cinco (cabana, barraco, encosta, atalho e forja), e entra mais um no lugar de luta do lago quando ele for aberto.

| Baú | O que guarda |
| --- | --- |
| Cabana | 1 poção, 2 ervas |
| Lago (novo) | 60 de experiência |
| Barraco | a folha do portão, 1 erva |
| Encosta | 60 de experiência, 1 raiz |
| Atalho, o mais escondido | a primeira Runa da Vida (1 de 3) e a boneca de pano |
| Forja, antes do mestre | 120 de experiência, 1 poção |

- **Artefatos:** Lio já acha os do Carvalhal; o mercador os reconhece quando aparecer, no Capítulo 2. (Proposta, ele ainda não respondeu sobre isso.)
- **Mercador:** só no Capítulo 2. No primeiro, a pista é um saquinho de sal pendurado na carroça quebrada da trilha. As moedas também começam no Capítulo 2; a cinza das criaturas, que já se junta desde o começo, é o primeiro pagamento.
- **Quando fazer:** junto com o cenário, para marcar os lugares no mapa uma vez só.
- **Já pronto no jogo:** baús, experiência, pertences no caderno, exame de objeto na mão, cinza e `vida_extra` em `progresso.gd` (sem uso). **Falta no Capítulo 1:** poção, limites de cura, runa e contagem no caderno, preços novos dos combos, três artefatos.
- **Especial:** desperta no Capítulo 3, com a relíquia do avô (Guilherme, 24/12). A tabela das runas já segue isso.
