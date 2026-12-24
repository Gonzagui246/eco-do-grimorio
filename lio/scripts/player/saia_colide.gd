## A saia do Lio novo não deixa a coxa atravessar: cada osso do pano que entraria na perna gira para fora dela.
## É o papel do colisor de pernas do Blender, que o GLB não carrega. Vem depois das pernas, que se ajustam ao chão.
class_name SaiaColide
extends SkeletonModifier3D

const TIRAS := 9                        ## Saia0..Saia8, em volta do quadril; três ossos cada
const FOLGA := 0.034                    ## o pano fica a esta distância da calça
const RAIOS := [0.112, 0.092, 0.064]    ## quadril, joelho e tornozelo, medidos no colisor
const PONTOS := [0.35, 0.7, 1.0]        ## onde cada osso é conferido
const MAIOR := 0.40
const RAIZ := 0.08                      ## quanto a cintura do pano sobe com a coxa erguida
const VOLTA := 9.0                      ## o pano cai devagar, para não tremer

var _ossos: Array[PackedInt32Array] = []
var _compr: Array[PackedFloat32Array] = []
var _fora: PackedVector3Array = []
var _sobra := PackedFloat32Array()
var _raiz: PackedVector3Array = []
var _pernas: Array[PackedInt32Array] = []
var _quadril := -1


func _ready() -> void:
	var e := get_skeleton()
	_quadril = e.find_bone("Hips")
	for l: String in ["Left", "Right"]:
		_pernas.append(PackedInt32Array([e.find_bone(l + "UpperLeg"), e.find_bone(l + "LowerLeg"), e.find_bone(l + "Foot")]))
	var q := e.get_bone_global_rest(_quadril)
	for t in TIRAS:
		var o := PackedInt32Array()
		var c := PackedFloat32Array()
		for j in 3:
			o.append(e.find_bone("Saia%d_%d" % [t, j]))
		for j in 2:
			c.append(e.get_bone_global_rest(o[j]).origin.distance_to(e.get_bone_global_rest(o[j + 1]).origin))
		c.append(c[1])
		_ossos.append(o)
		_compr.append(c)
		var f := e.get_bone_global_rest(o[0]).origin - q.origin
		f.y = 0.0
		_fora.append(q.basis.orthonormalized().inverse() * f.normalized())
	_sobra.resize(TIRAS * 3)
	_raiz.resize(TIRAS)


func _process(_dt: float) -> void:
	if get_index() != get_parent().get_child_count() - 1:
		get_parent().move_child(self, -1)


func _process_modification_with_delta(dt: float) -> void:
	var e := get_skeleton()
	var q := e.get_bone_global_pose(_quadril).basis.orthonormalized()
	var pernas: Array[PackedVector3Array] = []
	for p in _pernas:
		pernas.append(PackedVector3Array([e.get_bone_global_pose(p[0]).origin, e.get_bone_global_pose(p[1]).origin, e.get_bone_global_pose(p[2]).origin]))
	var cai := exp(-VOLTA * dt)
	for t in TIRAS:                                        # com a coxa deitada a cintura do pano ficaria dentro dela
		var p := e.get_bone_global_pose(_ossos[t][0])
		var f := q * _fora[t]
		var sobe := Vector3.ZERO
		for perna in pernas:
			var ergue := smoothstep(0.25, 0.7, f.dot((perna[1] - perna[0]).normalized()))
			if ergue > 0.0:
				var v := _saida(p.origin, perna[0], perna[1], RAIOS[0] + FOLGA, RAIOS[1] + FOLGA, f) * ergue
				if v.length_squared() > sobe.length_squared():
					sobe = v
		sobe = sobe.limit_length(RAIZ)
		var velha := _raiz[t] * cai
		_raiz[t] = sobe if sobe.length_squared() > velha.length_squared() else velha
		if _raiz[t].length_squared() > 0.000001:
			p.origin += _raiz[t]
			e.set_bone_global_pose(_ossos[t][0], p)
	for j in 3:                                            # de cima para baixo: o osso de baixo já parte do lugar novo
		var poses: Array[Transform3D] = []
		var foras: PackedVector3Array = []
		var sai: PackedVector3Array = []
		for t in TIRAS:
			poses.append(e.get_bone_global_pose(_ossos[t][j]))
			foras.append(q * _fora[t])
			sai.append(Vector3.ZERO)
		for t in TIRAS:
			var viz := t + 1 if t + 1 < TIRAS else t      # a frente é aberta: a última tira não se liga à primeira
			for u: float in PONTOS:
				var a := poses[t].origin + poses[t].basis.y.normalized() * _compr[t][j] * u
				var v := _das_pernas(a, foras[t], pernas) / u
				if v.length_squared() > sai[t].length_squared():
					sai[t] = v
				if viz != t:                                 # a coxa também passa entre uma tira e a outra
					var b := poses[viz].origin + poses[viz].basis.y.normalized() * _compr[viz][j] * u
					v = _das_pernas((a + b) * 0.5, (foras[t] + foras[viz]).normalized(), pernas) / u
					if v.length_squared() > sai[t].length_squared():
						sai[t] = v
					if v.length_squared() > sai[viz].length_squared():
						sai[viz] = v
		for t in TIRAS:
			var i := t * 3 + j
			var quanto := minf(sai[t].length(), MAIOR)
			var alvo := maxf(quanto, _sobra[i] * cai)
			_sobra[i] = alvo
			if alvo < 0.001:
				continue
			var eixo := poses[t].basis.y.normalized()          # o osso aponta para +Y, como no Blender
			var dir := sai[t].normalized() if quanto > 0.001 else foras[t]
			var novo := (eixo * _compr[t][j] + dir * alvo).normalized()
			poses[t].basis = Basis(Quaternion(eixo, novo)) * poses[t].basis
			e.set_bone_global_pose(_ossos[t][j], poses[t])


static func _das_pernas(p: Vector3, fora: Vector3, pernas: Array[PackedVector3Array]) -> Vector3:
	var melhor := Vector3.ZERO
	for perna in pernas:
		for k in 2:
			var v := _saida(p, perna[k], perna[k + 1], RAIOS[k] + FOLGA, RAIOS[k + 1] + FOLGA, fora)
			if v.length_squared() > melhor.length_squared():
				melhor = v
	return melhor


## Quanto o ponto precisa andar para sair da perna pelo lado de fora do pano. Com a coxa erguida, o pano da frente sobe por cima dela.
static func _saida(p: Vector3, a: Vector3, b: Vector3, ra: float, rb: float, fora: Vector3) -> Vector3:
	var ab := b - a
	var u := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	var d := ab.normalized()
	var para := fora + Vector3.UP * maxf(0.0, fora.dot(d))
	para -= d * para.dot(d)
	if para.length_squared() < 0.01:
		return Vector3.ZERO
	para = para.normalized()
	var q := p - (a + ab * u)
	var r := lerpf(ra, rb, u)
	var l := q.dot(para)
	var dentro := l * l - q.length_squared() + r * r
	if dentro <= 0.0 or l > 0.0 and q.length_squared() >= r * r:
		return Vector3.ZERO
	return para * (sqrt(dentro) - l)
