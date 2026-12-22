---
titulo: Experiência e compra de combos
arquivos: lio/scripts/systems/experiencia.gd
prova: lio/testes/auto/experiencia.gd
---
Crie `lio/scripts/systems/experiencia.gd`, com `class_name Experiencia` e `extends RefCounted`. É só a lógica, sem tela.

O Lio ganha pontos ao derrotar criaturas, e o jogador gasta esses pontos para liberar os combos que escolher, na ordem que quiser.

- Sinais: `mudou(pontos: int)` e `liberou(id: String)`.
- `var pontos: int = 0`.
- `var combos: Dictionary = {}`: a chave é o id do combo; o valor é um dicionário com `custo` (int) e, se houver, `precisa` (Array de ids que têm de estar liberados antes).
- `func ganhar(quanto: int) -> void`: soma e emite `mudou`. Ignora zero e negativo, sem emitir.
- `func tem(id: String) -> bool`: se o combo já foi liberado.
- `func pode(id: String) -> bool`: verdadeiro só se o combo existe, não foi liberado, os pontos bastam e tudo de `precisa` já foi liberado.
- `func liberar(id: String) -> bool`: se `pode(id)`, desconta o custo, guarda o id, emite `liberou` e depois `mudou`, e devolve `true`. Senão devolve `false` e não muda nada.
- `func salvar() -> Dictionary`: devolve `{"pontos": ..., "liberados": [...]}`, com uma cópia da lista.
- `func carregar(d: Dictionary) -> void`: lê o que `salvar` devolve. Aceita dicionário vazio (zera tudo) e números que vieram de JSON como float. Ignora ids que não existem em `combos`. Emite `mudou` uma vez no fim.
