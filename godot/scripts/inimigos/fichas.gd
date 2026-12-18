# Fichas de ataque: poucos inimigos batem ao mesmo tempo, os outros cercam. É o que deixa a luta justa.
class_name Fichas

const MAXIMO := {"corpo": 2, "longe": 1}
static var _donos := {"corpo": [], "longe": []}

static func livre(tipo: String) -> bool:
	_donos[tipo] = _donos[tipo].filter(func(e): return is_instance_valid(e) and e.state == "ataque")
	return _donos[tipo].size() < MAXIMO[tipo]

static func pegar(e: Node, tipo: String) -> bool:
	if not livre(tipo):
		return false
	_donos[tipo].append(e)
	return true
