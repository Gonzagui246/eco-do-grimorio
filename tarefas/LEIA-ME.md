# Fila de tarefas do Lio

O Claude pensa: divide o trabalho, escreve a tarefa e a prova, e revisa. Um modelo gratuito, no OpenCode, executa no PC de casa. Os testes rodam sem IA.

- `fila/`: esperando, em ordem de número. `prontas/`: passaram nas provas e esperam a revisão do Claude. `travadas/`: não passaram depois de três tentativas, com o último erro no fim do arquivo.
- `parar.txt` nesta pasta (ou `parar_trabalhador.cmd`) faz o trabalhador terminar depois da tarefa atual.
- `relatorio.md`: uma linha por tarefa. `base_quebrada.md`: o jogo já chegou com falhas e a fila espera conserto. `saude.md`: testes e FPS da última versão.

## Escrever uma tarefa

```
---
titulo: Experiência e compra de combos
arquivos: lio/scripts/systems/experiencia.gd
prova: lio/testes/auto/experiencia.gd
---
O que fazer, em frases curtas, com nomes exatos de classe, função e sinal.
```

- `arquivos`: tudo que pode mudar, separado por vírgula. Aceita `*`. O resto é recusado.
- `prova`: teste escrito pelo Claude em `lio/testes/auto/`, que sai com código 0 quando está certo. O operário não pode mudá-la.
- Uma tarefa cabe em um ou dois arquivos e não pede gosto visual. Cenário, luz, animação, história e luta fina ficam com o Claude.

## Revisar (Claude)

Uma vez por dia, ou quando houver umas cinco prontas: leia `relatorio.md`, veja `git diff origin/lio/equipe...origin/lio/operario`, junte em `lio/equipe` o que ficou bom e escreva as próximas tarefas em `fila/`. Tarefa travada: divida em duas ou faça você mesmo.
