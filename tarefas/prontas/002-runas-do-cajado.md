---
titulo: Runas do cajado e poder escolhido
arquivos: lio/scripts/magic/runas_cajado.gd
prova: lio/testes/auto/runas_cajado.gd
---
Crie `lio/scripts/magic/runas_cajado.gd`, com `class_name RunasCajado` e `extends RefCounted`. É só a lógica, sem efeito visual.

Cada mestre derrotado solta uma runa que entra no cajado e vira um poder. O jogador troca de poder durante a luta.

- Sinais: `entrou(id: String)` e `escolheu(id: String)`.
- `func receber(id: String) -> bool`: guarda a runa no fim da lista e emite `entrou`. Se for a primeira, ela também vira a escolhida e emite `escolheu` depois de `entrou`. Id vazio ou repetido: devolve `false` e não muda nada.
- `func lista() -> Array[String]`: cópia das runas, na ordem em que entraram.
- `func atual() -> String`: a escolhida, ou `""` se não há nenhuma.
- `func escolher(id: String) -> bool`: escolhe uma runa que já está no cajado e emite `escolheu`. Devolve `false` se ela não está lá. Se já era a escolhida, devolve `true` sem emitir.
- `func proxima(passo: int = 1) -> String`: anda `passo` posições na lista, dando a volta nos dois sentidos (`-1` volta), emite `escolheu` se mudou, e devolve a escolhida. Com zero runas devolve `""`.
- `func salvar() -> Dictionary`: `{"runas": [...], "atual": "..."}`, com uma cópia da lista.
- `func carregar(d: Dictionary) -> void`: lê o que `salvar` devolve, sem emitir sinais. Aceita dicionário vazio. Se `atual` não estiver na lista, escolhe a primeira.
