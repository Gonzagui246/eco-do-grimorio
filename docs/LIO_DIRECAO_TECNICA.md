# DOCUMENTO DE DIREÇÃO TÉCNICA E VISUAL

**Projeto Lio — Blender e Godot**

## 1. IDENTIDADE DO PROJETO

Gênero: Ação e aventura em fantasia sombria.

Estilo visual: Realismo cinematográfico.

Câmera: Terceira pessoa, sobre o ombro, próxima ao protagonista.

Combate: Híbrido, integrando combate corporal, cajado e magia.

Exploração: Investigativa, ambiental e orientada pela percepção do jogador.

Referência de experiência: God of War (2018) e Ragnarök.

O objetivo é criar um jogo em que o jogador tenha controle direto sobre Lio, compreenda os movimentos dos inimigos, observe o ambiente e utilize suas habilidades para superar obstáculos.

A experiência deve transmitir peso nos movimentos, impacto nos golpes e intensidade nos efeitos mágicos.

A estética será predominantemente escura e realista. A magia deverá contrastar com o ambiente por meio de cores saturadas e iluminação própria.

## 2. DIREÇÃO VISUAL

### 2.1. Paleta de cores

O mundo utilizará cores naturais, frias e pouco saturadas.

* Cinza, marrom escuro e preto para construções e ambientes.
* Verde musgo e verde escuro para vegetação.
* Azul acinzentado para ambientes noturnos.
* Tons terrosos para roupas, couro, madeira e equipamentos.
* Cores intensas e luminosas para manifestações mágicas.

A iluminação deverá estabelecer a atmosfera, sem deixar os ambientes completamente ilegíveis.

O escuro deve criar tensão, mas o jogador precisa conseguir identificar caminhos, inimigos e elementos importantes.

### 2.2. Materiais

Todos os materiais principais deverão seguir o fluxo PBR.

Cada objeto poderá utilizar:

* Base Color.
* Roughness.
* Metallic.
* Normal Map.
* Ambient Occlusion, quando apropriado.

Madeira deverá apresentar desgaste, rachaduras e variação natural.

Pedras deverão possuir irregularidades, musgo, sujeira e marcas do tempo.

Metais deverão apresentar riscos, oxidação e diferenças de reflexão.

Couro e tecidos deverão transmitir uso prolongado e desgaste.

Evitar superfícies excessivamente limpas ou materiais com aparência plástica.

### 2.3. Iluminação

A iluminação terá três funções:

1. Criar a atmosfera do ambiente.
2. Direcionar a atenção do jogador.
3. Valorizar as manifestações mágicas.

Utilizar iluminação indireta e ambiental com cuidado, luzes direcionais para iluminação natural e luzes locais para fogueiras, conjurações e objetos especiais.

A magia deverá iluminar o ambiente próximo, inclusive o rosto, as mãos e as roupas de Lio.

## 3. PERSONAGEM — LIO

### 3.1. Conceito visual

Lio será representado como um homem entre 40 e 50 anos de aparência.

Sua aparência deverá transmitir uma vida inteira de sobrevivência.

Características:

* Rosto envelhecido e marcado.
* Barba curta ou média.
* Cabelos levemente compridos e desalinhados.
* Olhar atento e desconfiado.
* Corpo resistente, sem aparência de fisiculturista.
* Roupas funcionais, desgastadas e adequadas à sobrevivência.
* Proteções simples de couro e tecido.
* Cajado de madeira antigo e parcialmente quebrado.

A roupa inicial não deverá transmitir a imagem de um mago tradicional.

Lio ainda não sabe quem é.

### 3.2. Modelagem no Blender

O personagem deverá ser produzido com uma estrutura preparada para animação e integração no Godot.

Etapas:

1. Modelagem do corpo.
2. Modelagem da cabeça e do rosto.
3. Criação das roupas.
4. Criação dos acessórios.
5. Modelagem do cajado.
6. Criação dos materiais.
7. Rig humanoide.
8. Skinning e ajustes de deformação.
9. Animações.
10. Exportação para Godot.

A topologia deverá priorizar deformações adequadas nos ombros, cotovelos, mãos, joelhos e quadril.

O rosto poderá utilizar uma estrutura simplificada de expressões faciais inicialmente, com possibilidade de aprimoramento posterior.

### 3.3. Animações necessárias

Movimentação:

* Idle.
* Caminhada.
* Corrida.
* Corrida acelerada.
* Parada.
* Mudança de direção.
* Agachamento.
* Escalada e transposição de obstáculos.

Combate físico:

* Ataque leve.
* Ataque pesado.
* Sequência de golpes.
* Esquiva.
* Bloqueio.
* Aparar.
* Reação ao impacto.
* Queda e recuperação.

Magia:

* Preparação da conjuração.
* Concentração.
* Conjuração com uma mão.
* Conjuração com as duas mãos.
* Lançamento de feitiço.
* Recuperação após conjuração.
* Reação a falhas mágicas.

Interações:

* Examinar objetos.
* Recolher itens.
* Abrir portas.
* Ler documentos.
* Utilizar mecanismos.
* Interagir com personagens.

As animações deverão transmitir peso e intenção. Evitar movimentos excessivamente rápidos ou exagerados.

## 4. SISTEMA DE COMBATE HÍBRIDO

### 4.1. Conceito

O combate será construído em torno de três possibilidades:

1. Combate corporal.
2. Combate com cajado.
3. Conjuração mágica.

O jogador poderá alternar entre essas possibilidades de acordo com a situação.

A magia não deverá substituir completamente o combate físico.

Lio já possui experiência corporal antes de descobrir seus poderes.

O desenvolvimento do personagem consiste em aprender a integrar essas habilidades.

### 4.2. Combate corporal

O combate físico deverá ser responsivo e baseado na habilidade do jogador.

Ações principais:

* Ataque rápido.
* Ataque pesado.
* Combinações de ataques.
* Esquiva direcional.
* Bloqueio.
* Aparar.
* Contra-ataque.
* Interrupção de ataques inimigos.

Cada ação deverá possuir tempo de execução, recuperação e condições próprias.

O jogador deverá observar os movimentos dos inimigos para identificar oportunidades de ataque.

### 4.3. Cajado

O cajado será uma ferramenta de combate e conjuração.

Inicialmente, Lio possui um cajado quebrado que não consegue realizar conjurações.

Sua utilização inicial poderá ser limitada a movimentos físicos e ações de defesa, caso a condição do objeto permita.

Ao longo da história, sua verdadeira capacidade será descoberta.

O sistema deverá permitir que o cajado receba novas funções sem precisar reconstruir o personagem.

### 4.4. Magia

A magia será integrada à movimentação e ao combate.

O primeiro feitiço aprendido por Lio será o fogo.

A progressão deverá ser gradual.

Possibilidades futuras:

* Projéteis mágicos.
* Explosões elementais.
* Proteções.
* Conjurações de controle.
* Manipulação de elementos.
* Habilidades ancestrais.

Cada habilidade deverá ter custo, tempo de preparação, alcance, comportamento e efeito visual próprios.

### 4.5. Combinação entre combate físico e magia

O sistema deverá permitir sequências como:

* Golpe físico seguido de conjuração.
* Esquiva seguida de contra-ataque mágico.
* Ataque com cajado seguido de explosão elemental.
* Conjuração rápida durante uma abertura do inimigo.
* Uso de magia para interromper ataques.

Nem toda habilidade deverá ser cancelável por outra. As transições precisam respeitar o peso das animações e o equilíbrio do combate.

### 4.6. Comportamento dos inimigos

Cada inimigo deverá possuir estados próprios:

* Patrulha.
* Investigação.
* Percepção de Lio.
* Aproximação.
* Ataque.
* Defesa ou reação.
* Atordoamento.
* Morte.

Os ataques precisam possuir sinais visuais e animações de preparação que permitam ao jogador reagir.

A dificuldade deverá depender da combinação de padrões, posicionamento e quantidade de inimigos, não simplesmente do aumento da vida.

## 5. CÂMERA

### 5.1. Posicionamento

A câmera será próxima, posicionada sobre o ombro de Lio.

Deverá permitir visualizar o protagonista e manter boa leitura do ambiente.

O sistema deverá possuir:

* Distância configurável.
* Altura ajustável.
* Suavização de movimentação.
* Rotação horizontal e vertical.
* Limites de inclinação.
* Colisão com paredes e objetos.
* Ajuste durante combate.
* Ajuste durante exploração.

### 5.2. Combate

Durante confrontos, a câmera deverá manter Lio em destaque sem perder a leitura dos inimigos.

O sistema poderá utilizar enquadramento dinâmico, deslocamento lateral e ajustes suaves de distância.

Não deverá assumir automaticamente o controle da visão do jogador de maneira excessiva.

### 5.3. Exploração

Durante a exploração, a câmera deverá oferecer liberdade para observar os ambientes.

O jogador poderá olhar ao redor, identificar pistas e observar elementos de interesse.

A câmera poderá aproximar-se de objetos em interações específicas, mas sem interromper constantemente a exploração.

## 6. A LUZ E OS EFEITOS MÁGICOS

### 6.1. Identidade visual

A luz deverá ser uma manifestação luminosa reconhecível.

Não deve parecer uma simples esfera estática.

Seu movimento deverá ser orgânico e responsivo.

Características:

* Flutuação.
* Mudanças de intensidade.
* Pequenas partículas.
* Pulsação luminosa.
* Movimento de aproximação e afastamento.
* Reações a acontecimentos importantes.

### 6.2. Sistema de efeitos

Os efeitos mágicos deverão ser desenvolvidos com uma combinação de:

* GPUParticles3D.
* Shaders.
* Texturas emissivas.
* PointLight3D ou OmniLight3D.
* Animações.
* Trails e efeitos de dissipação.

O efeito luminoso deverá possuir uma intensidade visual forte, mas com controle sobre seu impacto no desempenho.

### 6.3. Identidade cromática

As cores iniciais propostas são:

* Fogo: laranja e vermelho intenso.
* Energia arcana: azul elétrico.
* Natureza: verde esmeralda.
* Corrupção: roxo e vermelho escuro.
* Magia ancestral: dourado.

As cores deverão servir como identidade visual, não como substituto de uma explicação narrativa.

## 7. CRIATURAS

### 7.1. Direção de modelagem

As criaturas deverão possuir anatomias próprias e características visuais relacionadas à corrupção mágica.

A aparência deve ser ameaçadora e relativamente realista.

Evitar proporções caricatas.

Os modelos deverão considerar:

* Silhueta identificável.
* Anatomia coerente.
* Materiais orgânicos.
* Deformações específicas.
* Elementos de corrupção mágica.
* Animações de locomoção e combate.

### 7.2. Animações

Cada criatura deverá possuir:

* Idle.
* Caminhada.
* Corrida.
* Investigação.
* Ataque leve.
* Ataque pesado.
* Preparação de ataque.
* Reação a impacto.
* Atordoamento.
* Morte.

As animações deverão comunicar claramente a intenção do inimigo.

### 7.3. IA

A inteligência artificial deverá ser construída por estados e condições.

O inimigo precisa reconhecer a presença de Lio, aproximar-se, atacar e reagir aos acontecimentos.

A percepção deverá considerar distância, campo de visão e obstáculos.

## 8. ARQUITETURA TÉCNICA NO GODOT

A arquitetura deverá ser modular.

Cada sistema terá uma responsabilidade definida, evitando que toda a lógica fique concentrada no personagem principal.

### 8.1. Organização de pastas

res://

* assets/
   * characters/
   * creatures/
   * environments/
   * props/
   * materials/
   * textures/
   * vfx/
   * audio/
* scenes/
   * player/
   * enemies/
   * environments/
   * interactions/
   * ui/
   * cutscenes/
* scripts/
   * player/
   * combat/
   * magic/
   * enemies/
   * camera/
   * interaction/
   * inventory/
   * systems/
* animations/
* resources/
   * abilities/
   * enemies/
   * items/
   * materials/
* shaders/
* audio/

### 8.2. Cena do jogador

### Player.tscn

Estrutura conceitual:

Player (CharacterBody3D)

* CollisionShape3D
* VisualRoot (Node3D)
   * CharacterModel
   * AnimationTree
* Equipment (Node3D)
   * Staff
* CombatComponent (Node)
* MagicComponent (Node)
* InteractionComponent (Node)
* CameraPivot (Node3D)
   * SpringArm3D
      * Camera3D

A estrutura poderá ser ajustada durante a implementação.

### 8.3. Sistemas principais

### PlayerController

Responsável por:

* Movimentação.
* Corrida.
* Esquiva.
* Direção do personagem.
* Integração com câmera.

### CombatComponent

Responsável por:

* Ataques.
* Combos.
* Bloqueio.
* Aparar.
* Detecção de impactos.
* Recuperação após golpes.

### MagicComponent

Responsável por:

* Seleção de habilidades.
* Consumo de energia.
* Preparação.
* Execução das conjurações.
* Recarga e condições de utilização.

### CameraController

Responsável por:

* Rotação.
* Distância.
* Colisão.
* Ajustes durante combate.
* Enquadramento.

### EnemyController

Responsável por:

* Percepção.
* Estados de comportamento.
* Ataques.
* Reações.
* Navegação.

### InteractionComponent

Responsável por:

* Objetos examináveis.
* Documentos.
* Portas.
* Mecanismos.
* Personagens.
* Itens coletáveis.

### 8.4. Máquina de estados do personagem

Estados iniciais:

* IDLE
* WALK
* RUN
* DODGE
* ATTACK_LIGHT
* ATTACK_HEAVY
* BLOCK
* PARRY
* CAST
* HIT
* INTERACT
* DEAD

A máquina de estados deverá controlar transições e impedir ações incompatíveis.

O AnimationTree será utilizado para integrar animações, transições e misturas de movimento.

### 8.5. Sistema de habilidades

Cada magia deverá ser definida como um recurso independente.

Dados necessários:

* Nome.
* Descrição.
* Custo de energia.
* Tempo de conjuração.
* Alcance.
* Dano.
* Tipo de efeito.
* Animação.
* Efeito visual.
* Tempo de recarga, quando aplicável.

Essa abordagem permitirá adicionar habilidades sem alterar toda a lógica do personagem.

## 9. PIPELINE BLENDER → GODOT

O Blender será utilizado para produzir os elementos 3D.

O Godot receberá os modelos, materiais, animações e estruturas de cena.

Fluxo:

1. Modelar.
2. Criar UVs.
3. Aplicar materiais.
4. Criar rig.
5. Produzir animações.
6. Configurar escala e origem.
7. Exportar em glTF/GLB.
8. Importar no Godot.
9. Configurar colisões e recursos.
10. Validar animações e desempenho.

Manter uma escala consistente, preferencialmente utilizando metros como referência.

O personagem deverá possuir proporções compatíveis com a escala dos ambientes e das criaturas.

Os modelos não deverão carregar geometria desnecessária.

## 10. CENÁRIOS

Os cenários serão construídos em módulos sempre que possível.

A ideia é reutilizar elementos sem deixar os ambientes visualmente repetitivos.

Elementos modulares:

* Paredes.
* Portas.
* Janelas.
* Colunas.
* Escadas.
* Rochas.
* Muros.
* Telhados.
* Vegetação.
* Objetos de decoração.

Cada cenário deverá possuir elementos próprios de narrativa ambiental.

Primeiro cenário: casa de Lio

Deve representar muitos anos de isolamento.

Elementos:

* Estrutura de madeira envelhecida.
* Móveis simples.
* Ferramentas.
* Utensílios de sobrevivência.
* Livros antigos.
* Cajado quebrado.
* Pertences da família.
* Tábuas do piso.
* Esconderijo dos documentos.

A casa deverá transmitir que Lio vive ali há muito tempo.

## 11. CUTSCENES

As cenas cinematográficas deverão utilizar o próprio ambiente e os modelos do jogo sempre que possível.

O sistema deverá permitir:

* Controle temporário da câmera.
* Animações específicas.
* Diálogos.
* Movimentação de personagens.
* Efeitos sonoros.
* Iluminação controlada.
* Transição entre cenas e jogabilidade.

A narrativa deverá evitar excesso de cenas longas.

O jogador precisa continuar participando da experiência.

As cutscenes deverão ser planejadas em conjunto com os cenários, para evitar criar ambientes que só existem para uma cena e não possuem utilidade na exploração.

## 12. DESEMPENHO E OTIMIZAÇÃO

A prioridade é alcançar uma estética convincente com recursos controlados.

Recomendações:

* Geometria otimizada.
* Texturas com resolução adequada.
* Uso de LOD em objetos distantes.
* Occlusion Culling.
* Iluminação dinâmica seletiva.
* Quantidade controlada de luzes com sombra.
* Partículas com limites definidos.
* Instanciação de objetos repetidos.
* Colisões simplificadas.
* Reutilização de materiais.

Não depender de efeitos extremamente pesados para alcançar uma boa atmosfera.

A iluminação, a composição, os materiais e a direção artística devem fazer grande parte do trabalho visual.

## 13. ORDEM DE IMPLEMENTAÇÃO

A produção deverá acontecer em etapas.

### ETAPA 1 — PERSONAGEM

* Modelagem de Lio.
* Rig.
* Animações básicas.
* Importação no Godot.
* Movimentação.

### ETAPA 2 — CÂMERA

* Câmera próxima.
* Controle de visão.
* Colisão.
* Ajuste de enquadramento.

### ETAPA 3 — COMBATE FÍSICO

* Ataques.
* Esquiva.
* Bloqueio.
* Combos.
* Detecção de impactos.

### ETAPA 4 — MAGIA

* Primeira conjuração.
* Efeito de fogo.
* Sistema de energia.
* Integração com animações.

### ETAPA 5 — INIMIGO

* Primeiro modelo de criatura.
* Rig.
* Animações.
* IA básica.
* Combate de teste.

### ETAPA 6 — CENÁRIO

* Casa de Lio.
* Floresta.
* Lago.
* Cabana.
* Templo.

### ETAPA 7 — NARRATIVA

* Interações.
* Documentos.
* Diálogos.
* Cutscenes.
* Eventos.

### ETAPA 8 — POLIMENTO

* Iluminação.
* Áudio.
* Partículas.
* Efeitos de impacto.
* Otimização.

## 14. CRITÉRIOS DE QUALIDADE

Cada elemento desenvolvido deverá ser validado antes de avançar.

Lio deverá:

* Movimentar-se naturalmente.
* Responder corretamente aos comandos.
* Possuir animações sem deformações graves.
* Integrar combate e magia.
* Interagir com o ambiente.

A câmera deverá:

* Manter boa leitura.
* Não atravessar paredes.
* Não prejudicar o combate.
* Responder suavemente.

O combate deverá:

* Possuir impacto.
* Respeitar os tempos das animações.
* Permitir reação aos inimigos.
* Evitar ações incompatíveis.

A magia deverá:

* Possuir identidade visual.
* Iluminar o ambiente.
* Ser perceptível no escuro.
* Respeitar custo e condições de uso.

Os cenários deverão:

* Transmitir a história.
* Possuir boa leitura espacial.
* Ser coerentes com a atmosfera.
* Manter desempenho adequado.

Regra de produção: nenhum sistema será considerado concluído apenas porque funciona. Ele deverá funcionar, apresentar-se visualmente de maneira coerente e integrar-se aos demais sistemas.

## ADENDO DE 22/12/2026 — REFERÊNCIAS DO GUILHERME

As imagens estão em `contexto/referencias/`.

### Luz e magia (`lio_luz_magica_22-12.jpg`)

* A luz tem um núcleo claro cercado de anéis finos com símbolos, que giram em eixos diferentes como uma flor.
* Dela saem fitas douradas longas, que ondulam pelo ar, e faíscas soltas.
* Os feitiços do Lio seguem a mesma linguagem, cada um na cor do seu elemento.

### Criaturas (`lio_criaturas_22-12.jpg`)

* Rastreador das Sombras (quadrúpede), Caminhante Sombrio (humanoide com chifres), Aparição Corrompida (encapuzada, conjura) e Bruto das Sombras (grande e pesado).
* Corpo quase preto, veios e olhos roxos acesos, fumaça escura saindo do dorso, raios finos nos membros.

### Luta final (`lio_luta_final_antes_22-12.jpg` e `lio_luta_final_ceu_escuro_22-12.jpg`)

Nas palavras do Guilherme: "O mago sombrio irá escurecer o céu e restará somente os feixes de luz roxo de sua magia."

* Arena: salão de pedra em ruínas dentro de uma caverna aberta para o céu, com castelo ao fundo, chuva, tempestade e piso molhado que reflete as luzes.
* Primeira parte: ainda se vê a arena, com raios roxos no céu e tochas roxas nas paredes.
* Virada: o mago sombrio apaga o céu. Sobram o roxo da magia dele (rosto, cajado, vórtice na mão, raios que caem no chão) e o dourado do Lio, com faíscas azuis. O escuro vira parte da luta: o jogador lê os ataques pela luz.
* Mago sombrio: muito maior que o Lio, coroa de pontas, capuz com rosto de energia roxa, armadura escura, manto rasgado, asas de sombra, cajado com cristal roxo.
* Lio já transformado: chapéu e traje de mago com detalhes dourados e o cajado inteiro e aceso. Esse visual só aparece no fim do jogo; no começo ele continua sem parecer mago.
