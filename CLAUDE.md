# Lio — A Verdade Esquecida

O jogo atual é o **Lio**, em `lio/` (Godot 4.8 + Blender). O Eco do Grimório (`godot/`, `index.html`) está parado: não mexa nele.

## Antes de qualquer tarefa

Leia `lio/LEIA-ME.md`, os adendos no fim de `docs/LIO_BIBLIA_NARRATIVA.md` e de `docs/LIO_DIRECAO_TECNICA.md`, e o fim de `contexto/PEDIDOS.md` e `contexto/DECISOES.md`. Os adendos e as decisões mais novas valem sobre o texto antigo.
As imagens-alvo estão em `contexto/referencias/`. Olhe a que serve para a sua tarefa antes de começar.

## Regras do Guilherme

- Respostas curtas, em português. Ele não programa: diga o que mudou no jogo e como ver.
- Economize créditos: nada de testes ou fotos sem necessidade. Não abra subagentes sem ele pedir.
- Nada está pronto só porque funciona. Precisa ter visual coerente e combinar com o resto.
- Só ele aprova visual e história. "Aguardando avaliação dele" não é aprovado.
- Procure primeiro uma ferramenta ou peça aberta que resolva (`docs/FERRAMENTAS_ABERTAS.md`), antes de fazer do zero.

## História: o que não pode errar

- Lio tem uns 50 anos, é calado, sobrevivente experiente, e não sabe que é mago. Não parece mago no começo.
- **Segredos até perto do final:** o avô era um dos maiores magos da ordem e o cajado era dele. O diário do capítulo 1 mostra só um avô que sabia do perigo e deixou um mapa. Nenhum texto, nome de item, placa, legenda ou objeto pode adiantar mais.
- A luz e o velho são manifestações misteriosas. Não explicar.
- A origem das criaturas é descoberta aos poucos, em documentos.
- Primeiro feitiço: fogo pelas mãos, pequeno e instável. Poderes enormes vêm depois.
- Mestres das aldeias derrotados soltam runas que entram no cajado e viram poderes selecionáveis. Combos são comprados pelo jogador com experiência. Fugir do elemental comum.
- A ordem do capítulo 1 é a de 22/12 (`contexto/PEDIDOS.md`, 13:07), não a das cenas 1 a 5 da bíblia.
- Nomes das aldeias e das artes são proposta, ainda sem o ok dele.

## Visual

- Realismo cinematográfico, fantasia sombria, noite azul fria com névoa (referência: Resident Evil 4 Remake). Só a magia é saturada: fogo laranja, arcano azul, natureza verde, corrupção roxa, ancestral dourado.
- Receita aprovada: partir da arte, usar peças escaneadas (Poly Haven), relevo de verdade, luz rebatida calculada no Blender, comparar com a arte antes de mostrar. Cenário de blocos ou ruído ele rejeita.
- O interior da casa do Lio está aprovado: não mude.
- O modelo do Lio fica para depois, por decisão dele. O foco é o cenário.
- O jogador precisa conseguir ler caminho e inimigo mesmo no escuro.
- God of War, Resident Evil e outros são só referência de clima e ritmo. Nada deles entra no jogo: nem arquivo, nem nome, nem cópia de personagem.

## Técnica

- Um sistema por arquivo, nas pastas de `docs/LIO_DIRECAO_TECNICA.md` (seção 8). Números que ele possa querer mudar ficam em `resources/` ou em `@export`. Falas ficam em `lio/textos/`.
- Tudo que sai do Blender vem de script em `lio/blender/`, para poder refazer.
- Meta: 60 quadros por segundo em 1600x900 na GTX 1660 (6 GB), com 45 no pior ponto. O modo leve (`jogar_lio.bat leve`) não pode quebrar.
- Limite as luzes com sombra, repita objetos com MultiMesh, use LOD.

## Licenças

O jogo será vendido.
- **No jogo entra:** CC0, domínio público, MIT, BSD, Apache 2.0, zlib, OFL (fontes). CC-BY só se não houver alternativa.
- **Não entra:** nada NC (não comercial), ND, SA/GPL, "editorial", "pesquisa" ou sem licença escrita.
- Programa GPL (Blender, FFmpeg) pode ser usado para produzir; o código dele não vai dentro do jogo.
- Leia a licença na página de origem de cada peça e registre em `docs/LICENCAS.md` no mesmo commit.

## Equipe no PC de casa

Cinco agentes, definidos em `.claude/agents/`. Cada um tem a própria cópia de trabalho em `D:\Jogo Mago\agentes\` e o próprio ramo, então podem trabalhar juntos.

| Agente | Pasta | Ramo |
| --- | --- | --- |
| cenario-e-luz | `agentes\cenario` | `lio/cenario` |
| combate-e-poderes | `agentes\combate` | `lio/combate` |
| criaturas-e-chefes | `agentes\criaturas` | `lio/criaturas` |
| historia-e-cutscenes | `agentes\historia` | `lio/historia` |
| teste-e-desempenho | `agentes\equipe` | `lio/equipe` |

- Trabalhe só na sua pasta. `D:\Jogo Mago\EcoDoGrimorio` é a cópia que o Guilherme joga: só o agente de teste a atualiza.
- Exceção (22/12): a sessão do Claude Code que o Guilherme abre em `EcoDoGrimorio`, no ramo `claude/project-thread-7kzhe8`, faz a luz do mapa e as cenas ali mesmo. Só uma sessão por vez nessa pasta. Enquanto ela trabalha, os agentes não mexem em `scripts/historia/cenas`, no modelo do senhor nem na luz da jornada, e o de teste não atualiza a pasta.
- Comece com `git fetch origin` e `git merge origin/lio/equipe`. Termine com commit e `git push origin <seu ramo>`.
- Quem junta os ramos em `lio/equipe` é o agente de teste. Ninguém junta em `main` nem mexe no PR 1 sem o Guilherme pedir. Nunca use `--force`.
- Precisa mudar arquivo de outra área? Faça a menor mudança possível e avise no commit.
- Só há uma placa de vídeo. Render no Blender, filmagem e medição de FPS passam por `ferramentas\agentes\com_placa.ps1`, que faz fila.
- Não feche o jogo nem programa que você não abriu: pode ser ele jogando.
- Os caminhos do Godot, Blender, EffectCraft e FFmpeg estão em `D:\Jogo Mago\Ferramentas\ambiente.ps1` (ou `ambiente.sh` no Git Bash).
- Não rode `git clean -x`: apaga peças baixadas que são compartilhadas.

## Operário gratuito

Para poupar o Claude, tarefa pequena, fechada e testável vai para `tarefas/fila/` (como escrever: `tarefas/LEIA-ME.md`). Um modelo gratuito a executa no PC de casa, em `agentes\operario`, ramo `lio/operario`. O Claude escreve a prova antes, revisa em lote e só então junta em `lio/equipe`. Testes e FPS: `ferramentas\agentes\conferir.ps1`, sem IA.

## Registro

- Pedido novo dele: `contexto/PEDIDOS.md` (data, pedido, status). Decisão: `contexto/DECISOES.md`. Só acrescente linhas no fim.
- Antes de mudança grande em algo que ele aprovou, copie para `backup/<data>_<motivo>/`.
