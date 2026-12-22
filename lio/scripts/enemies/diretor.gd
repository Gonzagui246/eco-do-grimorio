## Quem regula a força da luta. Observa o jogador e decide o quanto os monstros apertam: mais para quem domina, menos para quem sofre.
## Também decora os golpes repetidos: quem usa sempre a mesma sequência passa a ser lido.
class_name Diretor
extends RefCounted

const PISO := 0.12
const TETO := 1.0
const LEMBRA := 9                       ## quantos golpes ele guarda na memória

static var forca := 0.35                ## 0 = piedoso, 1 = sem descanso
static var _golpes: Array[String] = []
static var _atacando := {}              ## quem está no meio de um ataque


static func recomecar() -> void:
	_golpes.clear()
	_atacando.clear()


static func _muda(d: float) -> void:
	forca = clampf(forca + d, PISO, TETO)


# ---------------- o que o jogador faz

static func acertou(golpe: String) -> void:
	_golpes.append(golpe)
	if _golpes.size() > LEMBRA:
		_golpes.pop_front()
	_muda(0.005)


static func levou(dano: int) -> void:
	_muda(-0.035 - dano * 0.0018)


static func esquivou_bem() -> void:
	_muda(0.035)


static func matou() -> void:
	_muda(0.07)


static func caiu() -> void:
	_muda(-0.22)


# ---------------- o que os monstros perguntam

## Entre o valor de quem está sofrendo e o de quem domina.
static func entre(facil: float, dificil: float) -> float:
	return lerpf(facil, dificil, forca)


## De 0 a 1: quanto este golpe já ficou previsível.
static func previsto(golpe: String) -> float:
	return clampf((_golpes.count(golpe) - 2) / 4.0, 0.0, 1.0)


## Poucos atacam ao mesmo tempo; os outros cercam e esperam a vez.
static func pode_atacar(quem: Node) -> bool:
	for k: int in _atacando.keys():
		if not is_instance_id_valid(k):
			_atacando.erase(k)
	return _atacando.has(quem.get_instance_id()) or _atacando.size() < (1 if forca < 0.6 else 2)


static func ataca(quem: Node, sim: bool) -> void:
	if sim:
		_atacando[quem.get_instance_id()] = true
	else:
		_atacando.erase(quem.get_instance_id())
