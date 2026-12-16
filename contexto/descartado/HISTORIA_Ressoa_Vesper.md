# Eco do Grimório — História (rascunho 1)

## A premissa
Todo som, palavra e lembrança do mundo de **Ressoa** deixa um *eco*. Os ecos não somem: viajam até o
**Grimório**, um livro vivo guardado na Torre de Lio, que os escreve como páginas. Enquanto o Grimório
existe, o mundo lembra de si mesmo.

**Lio** é o velho guardião do Grimório — barbudo, distraído, de bom coração. Ele não é um herói: é um
bibliotecário que sabe alguns truques.

Na noite do Eclipse Mudo, uma presença chamada **o Silêncio** atravessa a torre. O Grimório se rasga,
as páginas se espalham pelo mundo e, onde cada página cai, as pessoas começam a **esquecer**: nomes,
canções, o caminho de casa. O Silêncio vai atrás das páginas para apagá-las de vez.

**Objetivo do jogador:** recuperar as páginas antes do Silêncio. Cada página devolve a memória de uma
região **e ensina a Lio um feitiço novo** — a história e a progressão andam juntas.

## O mistério (o que move o jogador)
Ao longo do jogo, Lio encontra *ecos antigos* (coletáveis opcionais) com a voz de alguém que conhece:
**Vesper**, sua aprendiz de muitos anos atrás, que "desapareceu num experimento". O jogador desconfia
cedo de que o Silêncio é Vesper; a verdade é mais triste:

> Vesper tentou escrever no Grimório o eco de alguém que perdeu. O livro recusou — ecos só podem ser
> *lembrados*, não criados. Lio, para proteger o livro, **apagou a página dela**. Vesper não morreu:
> foi esquecida por todos, inclusive por Lio. O Silêncio é o que sobra de quem ninguém lembra.

## Estrutura (5 atos, cada um numa região do mapa)
> Os nomes das regiões são provisórios: serão trocados pelos do esboço do mapa.

| Ato | Região | Problema (o esquecimento) | Página / Feitiço ganho |
|---|---|---|---|
| Prólogo | Torre de Lio | O Grimório se rasga; tutorial de movimento | **Faísca** (projétil básico) |
| I | Vila de Brumaria | Os moradores esqueceram os próprios nomes; o sino da vila não toca | **Luz** (ilumina, revela caminhos ocultos, atordoa) |
| II | Floresta Sussurrante | As árvores esqueceram que são árvores e andam como sombras | **Vento** (empurra, cruza abismos planando) |
| III | Lago das Vozes | O lago engoliu todas as canções; a ponte submergiu | **Gelo** (congela água, cria plataformas) |
| IV | Picos de Cinza | Os ferreiros esqueceram o fogo; a forja está fria | **Trovão** (ataque em área, ativa mecanismos) |
| Final | Torre do Silêncio | O Silêncio reúne as páginas apagadas | **Eco** (repete o último feitiço) |

## O final (escolha do jogador)
No topo da Torre do Silêncio, Lio tem todas as páginas e uma em branco. Duas opções:
1. **Selar** — escrever o Silêncio no Grimório como prisão. O mundo volta ao normal; Vesper some para sempre.
   Lio termina sozinho na torre, ouvindo um eco que não reconhece. (Final agridoce)
2. **Lembrar** — usar a página em branco para escrever o nome de Vesper. Só é possível se o jogador
   coletou ecos suficientes de Vesper (missões secundárias). Vesper volta; o Grimório passa a aceitar
   ecos novos. (Final verdadeiro)

## Personagens
- **Lio** — protagonista, o mago. Humor leve, fala com o Grimório como se fosse um gato.
- **Grimório (Pagi)** — o livro, sem a maioria das páginas; flutua ao lado de Lio, dá dicas e reage aos lugares.
- **Vesper / o Silêncio** — antagonista trágica. Aparece como uma silhueta sem som; o áudio do jogo abafa quando ela está perto.
- **Dona Brisa** — padeira de Brumaria, a primeira a esquecer o nome; guia do Ato I.
- **Tóbi** — menino-lenhador na Floresta, quer ser aprendiz de Lio (eco do passado de Vesper).
- **Mestre Ferro** — ferreiro dos Picos, rabugento; o último a esquecer e o primeiro a lembrar.

## Missões
Detalhadas (com objetivos, recompensas e condições) em `jogo\dados\missoes.json`.
- **Principais:** levam a história de ato em ato; cada uma termina com uma página.
- **Secundárias:** ajudar moradores a recuperar lembranças; dão ecos de Vesper, vida máxima e mana.
- **Ecos de Vesper (12 coletáveis):** pequenas falas; 8 ou mais liberam o final verdadeiro.
