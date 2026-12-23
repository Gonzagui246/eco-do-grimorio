## Opções do jogador: sensibilidade, inverter o eixo, volume e tamanho da legenda. Ficam salvas em arquivo.
class_name Opcoes
extends RefCounted

signal mudou(nome: String, valor: Variant)

const PADRAO := {"sensibilidade": 1.0, "inverter_y": false, "volume": 1.0, "legenda": 1.0}
const LIMITES := {"sensibilidade": [0.2, 3.0], "volume": [0.0, 1.0], "legenda": [0.8, 1.6]}
const SECAO := "opcoes"

var _valores: Dictionary = PADRAO.duplicate()


func ler(nome: String) -> Variant:
	if not PADRAO.has(nome):
		return null
	return _valores.get(nome, PADRAO[nome])


func mudar(nome: String, valor: Variant) -> bool:
	if not PADRAO.has(nome):
		return false
	var novo: Variant = _conferir(nome, valor)
	if novo == null:
		return false
	var atual: Variant = _valores.get(nome, PADRAO[nome])
	if novo != atual:
		_valores[nome] = novo
		mudou.emit(nome, novo)
	return true


func gravar(caminho: String = "user://opcoes.cfg") -> bool:
	var cfg := ConfigFile.new()
	for nome in PADRAO:
		cfg.set_value(SECAO, nome, _valores.get(nome, PADRAO[nome]))
	return cfg.save(caminho) == OK


func abrir(caminho: String = "user://opcoes.cfg") -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(caminho) != OK:
		_valores = PADRAO.duplicate()
		return false
	for nome in PADRAO:
		var valor: Variant = cfg.get_value(SECAO, nome, PADRAO[nome])
		var novo: Variant = _conferir(nome, valor)
		if novo == null:
			novo = PADRAO[nome]
		var atual: Variant = _valores.get(nome, PADRAO[nome])
		if novo != atual:
			_valores[nome] = novo
			mudou.emit(nome, novo)
	return true


func restaurar() -> void:
	for nome in PADRAO:
		mudar(nome, PADRAO[nome])


## Confere o tipo e traz números para dentro dos limites. Tipo errado devolve null.
func _conferir(nome: String, valor: Variant) -> Variant:
	var padrao: Variant = PADRAO[nome]
	if padrao is bool:
		return valor if valor is bool else null
	if padrao is float:
		if not (valor is int or valor is float):
			return null
		var n: float = float(valor)
		if LIMITES.has(nome):
			var lim: Array = LIMITES[nome]
			n = clampf(n, float(lim[0]), float(lim[1]))
		return n
	return null
