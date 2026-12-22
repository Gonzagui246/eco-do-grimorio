---
titulo: Opções do jogador guardadas em arquivo
arquivos: lio/scripts/systems/opcoes.gd
prova: lio/testes/auto/opcoes.gd
---
Crie `lio/scripts/systems/opcoes.gd`, com `class_name Opcoes` e `extends RefCounted`. É só a lógica; a tela vem em outra tarefa.

- `const PADRAO := {"sensibilidade": 1.0, "inverter_y": false, "volume": 1.0, "legenda": 1.0}`.
- `const LIMITES := {"sensibilidade": [0.2, 3.0], "volume": [0.0, 1.0], "legenda": [0.8, 1.6]}`.
- Sinal: `mudou(nome: String, valor: Variant)`.
- `func ler(nome: String) -> Variant`: valor atual, ou o padrão. Nome desconhecido devolve `null`.
- `func mudar(nome: String, valor: Variant) -> bool`: nome desconhecido devolve `false`. Número fora do limite é trazido para o limite. Emite `mudou` só se o valor final for diferente do atual. Devolve `true`.
- `func gravar(caminho: String = "user://opcoes.cfg") -> bool`: grava com `ConfigFile`, na seção `opcoes`. Devolve se deu certo.
- `func abrir(caminho: String = "user://opcoes.cfg") -> bool`: lê o arquivo. Se ele não existe, devolve `false` e fica tudo no padrão. Valor de tipo errado no arquivo é ignorado e vale o padrão. Números respeitam os limites.
- `func restaurar() -> void`: volta tudo ao padrão, emitindo `mudou` para cada opção que mudou.
