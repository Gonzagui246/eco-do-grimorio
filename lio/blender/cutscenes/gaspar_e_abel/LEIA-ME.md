# Cutscene de Gaspar e Abel

Roteiro (13 planos, 106 s, mudo): https://claude.ai/artifact/WT9x9rfChgBi8N2wk2QKLH. Ok do Guilherme em 24/12.
Visual aprovado em 25/12 pela prova do plano 4: `prova_a_mao_desce.mp4`, em `lio/cutscenes/gaspar_e_abel_24-12/` da pasta do projeto. **Manter esta cara em todos os planos.**

## Fábrica de cenas (25/12)

Uma cena é um arquivo em `cenas/` (JSON curto: duração, pessoas, tempos da atuação, câmera). As regras estão em `GUIA_CENA.md`. Na pasta, no Windows:

1. `1_LIGAR_FABRICA.bat`: fica ligada. Simula o pano, tira a foto de cada cena nova, espera o ok e faz o vídeo final. Espera a placa ficar livre e continua de onde parou.
2. `2_NOVA_CENA.bat`: Guilherme descreve, um modelo gratuito do OpenCode escreve o arquivo, a conferência recusa o que estiver errado.
3. `3_VER_E_APROVAR.bat` e `4_MUDAR_CENA.bat`.

Resultados e `diario.txt` em `saida/`. Cena que falhou deixa `erro_*.txt` na pasta do plano: apagar o arquivo faz tentar de novo. Os quadros soltos são apagados quando o vídeo sai.

O modelo só devolve texto; quem grava e roda é a `fabrica.py`. Ele só usa o que `plano.py` aceita. **Peça nova (andar, cajado, sala) é trabalho do Claude**: construir em `gente.py`/`cena.py`, aceitar em `plano.py`, explicar em `GUIA_CENA.md`. Depois disso os agentes a usam sozinhos.

Metade dos quadros: `camada=base passo=2` (cenário e gente) e `camada=magia` (todos os quadros), unidas por `junta.py`. Testado na prova: gente e cenário interpolam bem, os fios da magia não.

## O que foi aprendido

- **Dia à esquerda, Noite à direita**, em céu, chão, névoa e luz. Gaspar ocre, Abel roxo-escuro.
- A luz de Gaspar são anéis finos em volta de um núcleo, com faíscas que sobem. A sombra de Abel são fios escuros e fumaça que escorre; a fumaça é pintada no `acaba.py` (volume no Cycles ficou claro e caro).
- Erguer a mão é abaixar ao contrário (`solto` em `gente.py`).
- `trama=0`: a textura de tecido fazia anéis no capuz.
- A capa colide com a túnica (`gente.py`); sem isso ela rasga no ombro.
- A névoa também é do `acaba.py`, pela distância. As distâncias saem sozinhas da câmera de cada cena (`LONJURA` em `plano.py`).
- Dois rostos diferentes saem do mesmo corpo (`cena.py`, trecho "traços de cada um").

## Cajado (28/12)

- Modelo: `dados/cajado.glb`, cópia do cajado do Lio (ramo 7kzhe8). Em `cena.py`, `faz_cajado` refaz o braço partido: aqui ele ainda está inteiro, com dois braços.
- Mãos: `atua_cajado` em `gente.py`. Os dedos fecham sozinhos até encostar na madeira, pelo raio do cajado em cada altura. Alturas das mãos em `altura_mao` (`plano.py`). Se o braço não alcança, a simulação escreve AVISO.
- Rachadura: `racha` em `cena.py`, corte de verdade na malha, só do lado da câmera (y negativo).

## Falta

| Plano | Segundos | Reaproveita | Peças novas |
| --- | --- | --- | --- |
| 1 vale partido | 8 | céu, chão, serra | duas multidões ao longe (silhuetas instanciadas) |
| 2 porta | 6 | porta e casa do jogo | um homem de costas, a tranca |
| 3 frente a frente | 9 | tudo | andar até o lugar (erguer a mão já existe) |
| 4 a mão desce | 8 | pronto em `cenas/plano04.json` | render final |
| 5 o cajado | 9 | pronto em `cenas/plano05.json` | foto e render final |
| 6 cinco luzes | 8 | vale, porta | cinco luzes, janelas que acendem |
| 7 o tio | 9 | os dois | sala com três cadeiras, Inês (`base_menino.npz` como ponto de partida) |
| 8 o aprendiz | 9 | Abel, magia | rapaz deitado, luz que sai do peito |
| 9 quem viu | 6 | os dois, sala | sombra maior que Abel |
| 10 presentes | 8 | fumaça | cinco caixas, carroça, só mãos |
| 11 a pergunta | 13 | pronto em `cenas/plano11.json` | foto e render final |
| 12 a rachadura | 7 | pronto em `cenas/plano12.json` | foto e render final |
| 13 cada um para um lado | 6 | roda | câmera de cima, andar, noite que cobre |

Ordem sugerida: 4, 3, 5, 11, 12 e 13 (mesmo cenário), depois 1 e 6, depois 2, 7, 8, 9 e 10. Antes do render final, uma prévia pequena do vídeo inteiro para ele aprovar o ritmo. Texto sem nomes na Parte 1: os rostos ficam de perfil, contra a luz ou virados.
