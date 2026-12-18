# Corpo a corpo do Lio: guarda o botão apertado, anda pelo grafo de golpes (GolpeData), escolhe o alvo e acerta.
# Regras: o próximo golpe sai em "emenda"; a esquiva interrompe sempre; magia e pulo só depois do acerto.
class_name Combate
extends Node

signal combo_mudou(n: int)

const IDS := ["leve1", "leve2", "leve3", "pesado", "lancar", "giro", "ar1", "ar2", "cravar"]
const GUARDA := 0.28            # segundos que um botão fica esperando a hora

var dono: CharacterBody3D
var mundo: Node3D
var golpes := {}
var atual: GolpeData
var t := 0.0
var acertou := false
var alvo: InimigoBase
var combo := 0
var usou_ar := false            # um combo aéreo por pulo
var _combo_t := 0.0
var _botao := ""
var _botao_t := 0.0

func preparar(d: CharacterBody3D, w: Node3D) -> void:
	dono = d; mundo = w
	for id in IDS:
		golpes[id] = load("res://resources/golpes/%s.tres" % id)

func ouvir(dt: float, ctrl: bool) -> void:
	_botao_t -= dt
	if _botao_t <= 0.0:
		_botao = ""
	if ctrl:
		for b in ["leve", "pesado"]:
			if Input.is_action_just_pressed(b):
				_botao = b; _botao_t = GUARDA
	if combo > 0:
		_combo_t -= dt
		if _combo_t <= 0.0:
			combo = 0
			combo_mudou.emit(0)
	if dono.is_on_floor() and dono.state != "golpe":
		usou_ar = false

# Chamado quando o Lio está livre. Devolve true se um golpe começou.
func tentar(dir: Vector3) -> bool:
	if _botao == "":
		return false
	var id := "leve1" if _botao == "leve" else "pesado"
	if dono.movimento.no_ar > 0.1:
		if usou_ar:
			return false
		id = "ar1" if _botao == "leve" else "cravar"
	iniciar(id, dir)
	return true

func iniciar(id: String, dir: Vector3) -> void:
	atual = golpes[id]
	t = 0.0; acertou = false; _botao = ""
	dono.state = "golpe"; dono.state_t = 0.0
	alvo = _escolher(dir)
	if alvo:
		dono._face(_no_chao(alvo.global_position - dono.global_position), 1.0)
	elif dir.length() > 0.1:
		dono._face(dir, 1.0)
	if atual.aereo:
		usou_ar = true
		if atual.sobe > 0.0:
			dono.velocity.y = atual.sobe
		dono.movimento.no_ar = maxf(dono.movimento.no_ar, 0.2)
	dono.movimento.peso = 0.45 if atual.aereo and not atual.mergulho else 1.0
	dono.cur_anim = ""
	dono._play(atual.anim, 0.05, atual.anim_velocidade)
	Som.em(dono, atual.som, dono.global_position, -7.0)

func processar(dir: Vector3, dt: float, ctrl: bool) -> void:
	t += dt
	if atual.gira:
		dono.model.rotation.y = PI + TAU * clampf(t / (atual.duracao * 0.75), 0.0, 1.0)
	_mover(dt)
	if not acertou and _hora():
		acertou = true
		_acertar()
	if ctrl and Input.is_action_just_pressed("esquiva") and dono.movimento.no_ar < 0.1:
		parar()
		dono._start_dodge(dir)
		return
	if not acertou:
		return
	if ctrl and dono._tentar_magia():       # magia emenda depois do acerto
		parar()
		return
	if t >= atual.emenda and _botao != "":
		var prox := atual.segue_leve if _botao == "leve" else atual.segue_pesado
		if prox != "":
			iniciar(prox, dir)
			return
	if t >= atual.duracao:
		parar()
		dono._livre()

func pode_pular() -> bool:
	return atual != null and acertou and not atual.aereo

func parar() -> void:
	dono.model.rotation.y = PI
	dono.movimento.peso = 1.0
	atual = null

func _hora() -> bool:
	if atual.mergulho:
		return t > 0.1 and (dono.is_on_floor() or t > 1.2)
	return t >= atual.acerta

func _mover(dt: float) -> void:
	if atual.mergulho and not acertou:
		if t < atual.acerta:
			dono.velocity = Vector3(0, 1.5, 0)
		else:
			dono.velocity = Vector3(0, -26.0, 0)
			if is_instance_valid(alvo) and alvo.state == "ar":
				alvo.velocity.y = -26.0
		return
	var v := Vector3.ZERO
	if t < atual.acerta:
		if is_instance_valid(alvo):     # fecha a distância até o alvo, sem atropelar
			var d := _no_chao(alvo.global_position - dono.global_position)
			var falta := d.length() - alvo.dados.corpo - 1.0
			v = d.normalized() * clampf(falta / maxf(atual.acerta - t, 0.03), 0.0, 15.0)
		else:
			v = dono._fwd() * atual.avanco
	dono.movimento.andar(v, dt, 26.0)

# Alvo: o mais perto da direção pedida (tecla) ou da câmera.
func _escolher(dir: Vector3) -> InimigoBase:
	var olhar: Vector3 = dir if dir.length() > 0.1 else dono.camera.frente()
	var melhor: InimigoBase = null
	var nota := 1e9
	for e in get_tree().get_nodes_in_group("inimigo"):
		var d: Vector3 = e.global_position - dono.global_position
		var chao := _no_chao(d)
		var dist := chao.length()
		if dist > 5.5 or absf(d.y) > 3.5:
			continue
		var ang := olhar.angle_to(chao) if dist > 0.3 else 0.0
		if ang > 1.75 and dist > 2.5:
			continue
		var n := dist + ang * 2.2
		if e.state == "ar" and atual.aereo: n -= 4.0
		if e.state == "caido": n += 1.5
		if n < nota:
			nota = n; melhor = e
	return melhor

func _acertar() -> void:
	var n := 0
	var fonte := "ar" if atual.aereo else "golpe"
	var frente: Vector3 = dono._fwd()
	for e in get_tree().get_nodes_in_group("inimigo"):
		var d: Vector3 = e.global_position - dono.global_position
		var chao := _no_chao(d)
		if absf(d.y) > 2.3 or chao.length() > atual.alcance + e.dados.corpo:
			continue
		if atual.arco < 359.0 and chao.length() > 0.8 and frente.angle_to(chao) > deg_to_rad(atual.arco * 0.5):
			continue
		n += 1
		var bonus: float = 1.0 + 0.12 * (Game.skills.golpe.nivel - 1)
		e.receber(Impacto.novo(atual.dano * bonus, atual.postura, dono.global_position, atual.empurrao, atual.reacao, fonte))
	for p in get_tree().get_nodes_in_group("devolvivel"):
		if p.global_position.distance_to(dono.global_position + Vector3(0, 1, 0)) < atual.alcance + 1.0:
			p.devolver(); n += 1
	Rastro.cortar(dono, atual, frente)
	if n == 0:
		return
	Game.add_mana(atual.mana * n)
	combo += n; _combo_t = 2.4
	combo_mudou.emit(combo)
	if combo >= 10 and (combo - n) / 10 != combo / 10:      # a cada 10 acertos seguidos, orbes
		Game.orbs += 2; Game.stats_changed.emit()
	dono.camera.tremor = maxf(dono.camera.tremor, atual.pausa * 4.0)
	dono.get_parent().hitstop(atual.pausa)

func _no_chao(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)
