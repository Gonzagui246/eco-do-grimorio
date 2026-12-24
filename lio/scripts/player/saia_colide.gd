## O pano da saia do Lio novo: nove tiras presas ao cinto que caem com o peso, deitam na coxa erguida, abrem com a passada
## e ficam um pouco para trás na corrida. As animações gravadas viravam a frente da saia para cima, e por isso não entram na conta.
## Vem depois das pernas, que se ajustam ao chão.
class_name SaiaColide
extends SkeletonModifier3D

const TIRAS := 9                                     ## Saia0..Saia8, em volta do quadril, da frente esquerda à frente direita; três ossos cada
const ALTURAS := [0.975, 0.80, 0.625, 0.47]          ## a cintura do pano e a ponta de cada osso, em repouso
## Do meio do corpo até o pano, em cada tira e altura, medido na malha: os ossos correm até 10 cm por fora dele.
const PANO := [[0.163, 0.165, 0.177, 0.190], [0.191, 0.204, 0.181, 0.184], [0.177, 0.174, 0.198, 0.222], [0.143, 0.106, 0.110, 0.125],
	[0.100, 0.095, 0.097, 0.106], [0.141, 0.132, 0.146, 0.159], [0.179, 0.178, 0.200, 0.230], [0.230, 0.210, 0.189, 0.194], [0.164, 0.173, 0.194, 0.212]]
## Cada perna são dois tubos, coxa e canela: [raio em cima, raio embaixo]. O meio da perna não passa bem pelos ossos.
const COXA := [0.070, 0.074]
const CANELA := [0.088, 0.078]
const MEIO_COXA := Vector3(-0.018, 0.0, 0.022)       ## na perna esquerda; na direita o x troca de lado
const MEIO_PE := Vector3(0.008, -0.05, -0.012)       ## a canela vai até o calcanhar
const BACIA := 0.085
const FOLGA := 0.012                                 ## o pano fica a esta distância da calça

const RAIZ := 0.08                                   ## quanto a cintura do pano sobe com a coxa erguida
const SEGUE := 15.0                                  ## o pano é pesado: cai depressa e não balança sozinho
const DOBRA := 0.3                                   ## quanto cada osso continua a linha do osso de cima
const VENTO := 0.05                                  ## quanto a corrida empurra o pano para trás
const TRANCO := 0.018                                ## e quanto ele sente a partida e a parada
const ESTICA := 1.05                                 ## até onde duas tiras vizinhas se afastam, com as dobras abertas
const AMASSA := 0.4                                  ## e até onde se juntam
const TORCE := 1.1                                   ## quanto uma tira pode virar de lado
const VOLTAS := 2
const PONTAS := TIRAS * 3

var _ossos := PackedInt32Array()                     # [tira * 3 + osso], como tudo o que vem a seguir
var _base: Array[Basis] = []                         # como o osso está virado em repouso
var _longe := PackedVector3Array()                   # do pano até o osso
var _compr := PackedFloat32Array()
var _reto := PackedVector3Array()                    # para onde o pano desce em repouso
var _lado := PackedVector3Array()                    # e para onde ficam as tiras vizinhas
var _largo := PackedFloat32Array()                   # o pano que há entre uma tira e a seguinte, medido nos ossos, que correm pelas dobras de fora
var _junto := PackedFloat32Array()                   # e a distância entre as duas em repouso
var _limite := PackedFloat32Array()                  # [(ponta * 3 + lugar) * 5 + tubo]: até onde o pano já chega da perna em repouso
var _topo := PackedVector3Array()                    # a cintura de cada tira
var _fora := PackedVector3Array()
var _raiz := PackedVector3Array()
var _p := PackedVector3Array()                       # as pontas agora, no espaço do esqueleto
var _pernas := PackedInt32Array()
var _quadril := -1
var _quadril_solto := Transform3D.IDENTITY

# o que muda a cada quadro
var _de: PackedVector3Array = []                     # cada tubo: de onde sai, para onde vai e o quanto engrossa
var _ate: PackedVector3Array = []
const ALCANCE := [-0.6, -0.6, -0.35, -0.35, -2.0]    # a perna que vai para o outro lado não encosta na tira
const GROSSO := [COXA[0] + FOLGA, COXA[0] + FOLGA, CANELA[0] + FOLGA, CANELA[0] + FOLGA, BACIA]
const AFINA := [COXA[1] - COXA[0], COXA[1] - COXA[0], CANELA[1] - CANELA[0], CANELA[1] - CANELA[0], 0.0]
var _saida := PackedVector3Array()                   # [tira * 5 + tubo]: por onde o pano daquela tira sai dele
var _lugar := Transform3D.IDENTITY
var _vel := Vector3.ZERO
var _hora := 0.0
var _parado := true                                  # ainda sem forma: começa pronto, sem cair do nada


func _ready() -> void:
	var e := get_skeleton()
	_quadril = e.find_bone("Hips")
	var q := e.get_bone_global_rest(_quadril)
	_quadril_solto = q.affine_inverse()
	for l: String in ["Left", "Right"]:
		for o: String in ["UpperLeg", "LowerLeg", "Foot"]:
			_pernas.append(e.find_bone(l + o))
	for t in TIRAS:
		var f := e.get_bone_global_rest(e.find_bone("Saia%d_0" % t)).origin - q.origin
		f.y = 0.0
		f = f.normalized()
		_fora.append(f)
		var pano := PackedVector3Array()
		for j in 4:
			pano.append(Vector3(q.origin.x, ALTURAS[j], q.origin.z) + f * PANO[t][j])
		_topo.append(pano[0])
		for j in 3:
			var o := e.find_bone("Saia%d_%d" % [t, j])
			var r := e.get_bone_global_rest(o)
			_ossos.append(o)
			_base.append(r.basis)
			_longe.append(r.origin - pano[j])
			_compr.append(pano[j].distance_to(pano[j + 1]))
			_reto.append(pano[j].direction_to(pano[j + 1]))
			_p.append(pano[j + 1])
	for i in PONTAS:
		_lado.append(_vizinhas(i))
		if i + 3 < PONTAS:
			_junto.append(_p[i].distance_to(_p[i + 3]))
			_largo.append(maxf(_junto[i], (_p[i] + _longe[mini(i + 1, i - i % 3 + 2)]).distance_to(_p[i + 3] + _longe[mini(i + 4, i - i % 3 + 5)])))
	_raiz.resize(TIRAS)
	_de.resize(5)
	_ate.resize(5)
	_mede_pernas(e, true)
	for i in PONTAS:
		for lugar in 3:
			var p := _ponto(i, lugar, _topo[i / 3])
			for k in 5:
				_limite.append(p.distance_to(Geometry3D.get_closest_point_to_segment(p, _de[k], _de[k] + _ate[k])) + 0.006)


func _process(_dt: float) -> void:
	if get_index() != get_parent().get_child_count() - 1:
		get_parent().move_child(self, -1)


func _process_modification_with_delta(dt: float) -> void:
	var e := get_skeleton()
	var quadril := e.get_bone_global_pose(_quadril) * _quadril_solto
	var q := quadril.basis.orthonormalized()
	var lugar := e.get_global_transform_interpolated()
	var volta := lugar.basis.inverse()
	var cima := (volta * Vector3.UP).normalized()
	# de pé o pano cai a prumo, para onde quer que o quadril se incline; rolando no chão ele acompanha o corpo
	var de_pe := smoothstep(-0.2, 0.3, q.y.dot(cima))
	var frente := q.z - cima * q.z.dot(cima)
	var forma := q
	if frente.length_squared() > 0.05:
		frente = frente.normalized()
		forma = Basis(cima.cross(frente), cima, frente).slerp(q, 1.0 - 0.8 * de_pe)
	_mede_pernas(e, false)
	var foras := PackedVector3Array()
	_saida.clear()
	var agachou := e.get_bone_global_pose(_quadril).origin.y < 0.72
	for t in TIRAS:
		foras.append(q * _fora[t])
		for k in 5:
			var d := _ate[k].normalized()
			var c := foras[t].dot(d)
			if c < ALCANCE[k] or agachou and c > 0.35 and (k == 2 or k == 3):
				_saida.append(Vector3.ZERO)                       # de cócoras, o pano cobre o calcanhar em vez de subir na canela
			else:
				_saida.append(_por_onde(foras[t], d, cima if k < 4 else Vector3.ZERO))
	var topo := _cintura(quadril, foras, dt)

	if dt > 0.0:                                             # na vez da física o tempo não anda: só veste o que já está pronto
		var andou := volta * (lugar.origin - _lugar.origin)
		if _parado or dt > 0.2 or andou.length() > 0.6:        # apareceu ou foi levado para outro lugar
			for t in TIRAS:
				var de := topo[t]
				for j in 3:
					de += forma * _reto[t * 3 + j] * _compr[t * 3 + j]
					_p[t * 3 + j] = de
			_vel = Vector3.ZERO
			for vez in 24:
				_anda(0.02, forma, topo, foras, Vector3.ZERO, Vector3.ZERO)
			_parado = false
		else:
			dt = minf(dt, 0.04)
			var antes := _vel
			_vel = _vel.lerp((andou / dt).limit_length(9.0), 1.0 - exp(-12.0 * dt))
			var sopra := -_vel * VENTO - ((_vel - antes) / dt).limit_length(10.0) * TRANCO
			var gira := (_lugar.basis.inverse() * lugar.basis).orthonormalized().get_euler().y / dt
			_anda(dt, forma, topo, foras, cima * clampf(gira, -8.0, 8.0), sopra)
		_lugar = lugar

	for t in TIRAS:
		var de := topo[t]
		for j in 3:
			var i := t * 3 + j
			var desce := de.direction_to(_p[i])
			var vira := Basis(Quaternion(forma * _reto[i], desce)) * forma
			var quer := _vizinhas(i)                             # o pano entre duas tiras só fica liso se cada osso encara as vizinhas
			var tem := vira * _lado[i]
			quer -= desce * quer.dot(desce)
			tem -= desce * tem.dot(desce)
			if quer.length_squared() > 0.0004 and tem.length_squared() > 0.0004:
				vira = Basis(desce, clampf(tem.signed_angle_to(quer, desce), -TORCE, TORCE)) * vira
			e.set_bone_global_pose(_ossos[i], Transform3D(vira * _base[i], de + vira * _longe[i]))
			de += desce * _compr[i]


## Onde estão as coxas, as canelas e a bacia agora (ou em repouso).
func _mede_pernas(e: Skeleton3D, repouso: bool) -> void:
	for k in 2:
		var t: Array[Transform3D] = []
		for o in 3:
			var solto := e.get_bone_global_rest(_pernas[k * 3 + o])
			var agora := solto if repouso else e.get_bone_global_pose(_pernas[k * 3 + o])
			t.append(Transform3D(agora.basis * solto.basis.inverse(), agora.origin))
		var lado := Vector3(1.0 if k == 0 else -1.0, 1.0, 1.0)
		_de[k] = t[0] * (MEIO_COXA * lado)
		_ate[k] = t[1].origin - _de[k]
		_de[k + 2] = t[1].origin
		_ate[k + 2] = t[2].origin + t[1].basis * (MEIO_PE * lado) - t[1].origin
	_de[4] = _de[0]
	_ate[4] = _de[1] - _de[0]


## Com a coxa deitada, a cintura do pano ficaria dentro da perna: ela sobe, e desce devagar.
func _cintura(quadril: Transform3D, foras: PackedVector3Array, dt: float) -> PackedVector3Array:
	var topo := PackedVector3Array()
	var cai := exp(-9.0 * dt)
	for t in TIRAS:
		var o := quadril * _topo[t]
		var sobe := Vector3.ZERO
		for k in 2:
			var ergue := smoothstep(0.25, 0.7, foras[t].dot(_ate[k].normalized()))
			if ergue > 0.0:
				var v := _sai(o, k, _saida[t * 5 + k], 1.0) * ergue
				if v.length_squared() > sobe.length_squared():
					sobe = v
		var velha := _raiz[t] * cai
		_raiz[t] = sobe.limit_length(RAIZ)
		if _raiz[t].length_squared() < velha.length_squared():
			_raiz[t] = velha
		topo.append(o + _raiz[t])
	return topo


## Um passo do pano: cada ponta procura cair do osso de cima; depois os vizinhos, os comprimentos e as pernas corrigem.
func _anda(dt: float, forma: Basis, topo: PackedVector3Array, foras: PackedVector3Array, gira: Vector3, sopra: Vector3) -> void:
	_hora += dt
	var segue := 1.0 - exp(-SEGUE * dt)
	for t in TIRAS:
		var de := topo[t]
		var torce := Quaternion.IDENTITY
		var ar := sopra - gira.cross(foras[t]) * 0.3 * VENTO + foras[t] * sin(_hora * 1.7 + t * 0.9) * 0.02       # nunca fica parado de todo
		for j in 3:
			var i := t * 3 + j
			var reto := (forma * _reto[i] + ar * (0.6 + 0.4 * j)).normalized()
			var desce := de.direction_to(_p[i]).slerp(reto.slerp(torce * reto, DOBRA), segue)      # girando, e não em linha reta: dobrado para cima ele também cai
			_p[i] = de + desce * _compr[i]
			torce = Quaternion(reto, desce)
			de = _p[i]
	for volta in VOLTAS:
		for i in PONTAS - 3:                                   # as tiras vizinhas são o mesmo pano; a frente é aberta
			var l := _p[i + 3] - _p[i]
			var d := l.length()
			var c := clampf(d, _junto[i] * AMASSA, _largo[i] * ESTICA)
			if c != d and d > 0.001:
				l *= 0.5 * (d - c) / d
				_p[i] += l
				_p[i + 3] -= l
		for t in TIRAS:
			var de := topo[t]
			for j in 3:
				var i := t * 3 + j
				_p[i] = de + de.direction_to(_p[i]) * _compr[i]
				for lugar in (3 if t + 1 < TIRAS else 2):
					var v := _das_pernas(_ponto(i, lugar, de), t, (i * 3 + lugar) * 5)
					if v != Vector3.ZERO:
						if lugar == 2:                              # a coxa também passa entre uma tira e a outra
							_p[i + 3] += v
						_p[i] = de + de.direction_to(_p[i] + v * (1.6 if lugar == 1 else 1.0)) * _compr[i]
				_p[i].y = maxf(_p[i].y, 0.03)
				de = _p[i]


## Os lugares do pano que são conferidos em cada osso: a ponta, o meio e o meio do caminho até a tira seguinte.
func _ponto(i: int, lugar: int, de: Vector3) -> Vector3:
	match lugar:
		1: return (de + _p[i]) * 0.5
		2: return (_p[i] + _p[i + 3]) * 0.5 if i + 3 < PONTAS else _p[i]
	return _p[i]


func _vizinhas(i: int) -> Vector3:
	return _p[mini(i + 3, PONTAS - 3 + i % 3)] - _p[maxi(i - 3, i % 3)]


func _das_pernas(p: Vector3, t: int, limite: int) -> Vector3:
	var melhor := Vector3.ZERO
	for k in 5:
		var v := _sai(p, k, _saida[t * 5 + k], _limite[limite + k])
		if v.length_squared() > melhor.length_squared():
			melhor = v
	return melhor


## O pano sai da perna pelo lado de fora do corpo; com a coxa erguida, o da frente sai por cima dela.
static func _por_onde(fora: Vector3, d: Vector3, cima: Vector3) -> Vector3:
	var para := fora + cima * maxf(0.0, fora.dot(d))
	para -= d * para.dot(d)
	return para.normalized() if para.length_squared() > 0.01 else Vector3.ZERO


## Quanto o ponto precisa andar por ali para sair do tubo.
func _sai(p: Vector3, k: int, para: Vector3, limite: float) -> Vector3:
	if para == Vector3.ZERO:
		return para
	var ab := _ate[k]
	var u := clampf((p - _de[k]).dot(ab) / ab.length_squared(), 0.0, 1.0)
	var q := p - _de[k] - ab * u
	var r := minf(GROSSO[k] + AFINA[k] * u, limite)
	var l := q.dot(para)
	var longe := q.length_squared()
	var dentro := l * l - longe + r * r
	if dentro <= 0.0 or l > 0.0 and longe >= r * r or l < -1.6 * r and (k == 2 or k == 3):       # o que está longe atrás da canela não a atravessa
		return Vector3.ZERO
	return para * (sqrt(dentro) - l)
