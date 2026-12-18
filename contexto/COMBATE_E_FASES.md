# Combate e modo história (proposta de 18/12/2026)

Pedido do Guilherme: jogabilidade no estilo God of War, formas diferentes de matar, inimigos com características próprias, fases fechadas como em Resident Evil 4, ondas que combinam com a fase e história rica. As referências valem como ideia de funcionamento; nada é copiado.

## O que aprendemos das referências
- **Botões por força:** em GoW o botão leve é rápido, o pesado é forte e os especiais atingem vários. Finalização de inimigo comum é curta; de inimigo raro pode ser longa. ([entrevista sobre o combate](https://www.gamedeveloper.com/design/the-secrets-of-brutality-i-god-of-war-i-s-combat-design))
- **Resposta rápida:** o comando fica guardado e sai na hora certa, e a esquiva interrompe o golpe quase sempre. ([artigo de um designer de combate de GoW](https://www.gamedeveloper.com/pc/combat-canceled-i-god-of-war-i-action-game-design))
- **RE4:** deixar o inimigo tonto abre um golpe corpo a corpo, e cada espaço fechado é pensado para os inimigos dele. (conhecimento geral; os artigos que busquei não abriram)

## Comandos
| Comando | Golpe |
|---|---|
| Esquerdo, esquerdo, esquerdo | Sequência: o terceiro empurra longe |
| Direito | Pesado: quebra escudo |
| Esquerdo, direito | Lança o inimigo ao ar |
| ...depois esquerdo, esquerdo, direito | Combo no ar e crava no chão |
| Esquerdo, esquerdo, direito | Giro: derruba todos em volta |
| E, com o inimigo tonto | Finalização |
| Shift | Esquiva; interrompe qualquer golpe |
| Q / R | Explosão Arcana / Projétil Arcano |

A magia é apoio: acertar golpes devolve mana. Magia sozinha não sustenta a luta.

## Formas de matar e prêmio
| Forma | Prêmio extra |
|---|---|
| Finalização (E) | vida |
| Combo no ar | mana |
| Cenário: cristais e paredões | mais orbes |
| Devolver a semente da Cuspidora com um golpe | mais orbes |
| Estourar a Gosma Corrompida perto das outras | mata em cadeia |

## Inimigos
| Inimigo | Característica | Resposta |
|---|---|---|
| Gosma do Musgo | vem em bando, avisa o pulo | qualquer combo |
| Gosma Corrompida | explode ao morrer | matar perto das outras, ou finalizar para não explodir |
| Cascudo | escudo barra golpe leve e projétil | golpe pesado quebra o escudo |
| Cuspidora | fica longe e cospe sementes | rebater a semente ou chegar perto |
| Bruto de Raiz | não recua com golpe leve, investe | esquivar para ele bater no paredão e ficar tonto |

No máximo dois atacam de perto ao mesmo tempo; os outros cercam. A decisão de cada inimigo fica em `cerebro_inimigo.gd`, separada do corpo: é ali que a IA futura entra.

## Modo história
Cada fase é um caminho fechado com começo, lutas, descoberta e cena final. As saídas se fecham com raízes durante a luta.

| Fase | Lugar | O que acontece |
|---|---|---|
| 1 (pronta para teste) | Garganta da Cratera | Lio acorda, aprende a lutar, acha o altar do Vigia e enfrenta o Bruto |
| 2 | Brumafolha | a vila doente; Aurélia conta quem foi Morvath; defesa da vila |
| 3 | Moinho do Lenhador | primeiro fragmento do cajado |
| 4 | Bosque Antigo | segundo fragmento; matilha de lobos |
| 5 | Garganta Sombria | terceiro fragmento, cajado de volta e chefe Ancião Raiz |

As fases 2 a 5 só começam depois que o Guilherme aprovar o combate da fase 1.
