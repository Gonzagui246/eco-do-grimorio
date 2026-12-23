## Quanto o corpo anda em cada instante de um gesto, tirado da própria animação (blender/lio_captura.py): assim o pé não escorrega.
class_name Deslocamento
extends RefCounted

const ARQUIVO := "res://resources/player/deslocamento.json"
static var _d := {}


static func tem(gesto: String) -> bool:
	if _d.is_empty():
		_d = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO))
	return _d.gestos.has(gesto)


## m/s no instante `t` (segundos do gesto).
static func rapidez(gesto: String, t: float) -> float:
	if not tem(gesto):
		return 0.0
	var pts: Array = _d.gestos[gesto]
	var i := int(t * _d.qps)
	if i < 0 or i + 1 >= pts.size():
		return 0.0
	return Vector2(pts[i + 1][0] - pts[i][0], pts[i + 1][1] - pts[i][1]).length() * _d.qps
