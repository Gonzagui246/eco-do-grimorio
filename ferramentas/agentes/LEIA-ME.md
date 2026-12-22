# Equipe do Lio no PC de casa

**Como funciona:** o Claude é o cérebro. Ele escreve tarefas com prova em `tarefas/fila/` e revisa o que volta. O trabalhador (`trabalhador.ps1`) roda no PC de casa com modelos gratuitos do OpenCode, sem gastar o Claude, e os testes e o FPS rodam sem IA. Os cinco agentes do Claude, abaixo, ficam para o que pede olho e gosto: cenário, luz, animação, chefes e história.

| Para | Use |
| --- | --- |
| Ligar o trabalhador | dois cliques em `agentes\operario\ferramentas\agentes\ligar_trabalhador.cmd` |
| Parar | `parar_trabalhador.cmd`, na mesma pasta |
| Testar uma cópia sem IA | `conferir.ps1` (com `-Medir` para o FPS) |
| Escrever e revisar tarefas | `tarefas/LEIA-ME.md` |
| Abrir junto com o Windows | `preparar_pc.ps1 -AoLigar` (cria um atalho em Inicializar; apague-o para desfazer) |

## Preparar (uma vez)

Na conversa aberta em `D:\Jogo Mago` (Remote Control), no PowerShell:

```powershell
git -C "D:\Jogo Mago\EcoDoGrimorio" fetch origin
cmd /c 'git -C "D:\Jogo Mago\EcoDoGrimorio" show origin/claude/project-thread-youvqw:ferramentas/agentes/preparar_pc.ps1 > "D:\Jogo Mago\preparar_pc.ps1"'
powershell -NoProfile -ExecutionPolicy Bypass -File "D:\Jogo Mago\preparar_pc.ps1" -AoLigar
```

Rode em segundo plano: são uns 600 MB de download, mais a importação do Godot em seis pastas. O script não toca em `EcoDoGrimorio` além do `git fetch` e das cópias de trabalho, e pode ser repetido. Se algo aparecer como `FALHOU`, rode de novo antes de investigar. Se parar no `git merge`, resolva o conflito em `agentes\equipe`, faça o commit e rode de novo.

## Abrir um agente

Cada agente é uma conversa própria em `D:\Jogo Mago`. Texto de partida, trocando o nome e a pasta:

> Você é o agente `cenario-e-luz` do jogo Lio. Leia `D:\Jogo Mago\agentes\cenario\.claude\agents\cenario-e-luz.md` e o `CLAUDE.md` da mesma pasta, e siga os dois. Carregue `D:\Jogo Mago\Ferramentas\ambiente.ps1`. Tarefa: ...

| Agente | Pasta | Primeira tarefa sugerida |
| --- | --- | --- |
| teste-e-desempenho | `equipe` | medir o FPS na frente da casa, na trilha nova e no Campo de prova; apontar o que mais pesa |
| cenario-e-luz | `cenario` | quintal, galpão e lenha para o começo novo do capítulo 1 |
| historia-e-cutscenes | `historia` | rotina da abertura (lenha, lareira, comida, dormir), já aprovada |
| combate-e-poderes | `combate` | peso dos golpes no treino e no Campo de prova |
| criaturas-e-chefes | `criaturas` | Rastreador das Sombras no Campo de prova |

Antes de dar a tarefa, veja em `contexto/PEDIDOS.md` se ela já foi feita ou se espera uma resposta do Guilherme.

## Ritmo

- O trabalhador gratuito fica ligado o tempo todo. Dos agentes do Claude, abra um ou dois por vez, começando pelo cenário. Cinco conversas ao mesmo tempo gastam o limite do plano cinco vezes mais rápido.
- O teste junta tudo em `lio/equipe` e atualiza a cópia que o Guilherme joga. `main` e o PR 1 esperam o ok dele.
- Trabalho que ainda chegar em `claude/project-thread-7kzhe8` é juntado em `lio/equipe` pelo agente de teste, até a nuvem parar.
