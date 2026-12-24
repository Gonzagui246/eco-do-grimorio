## O Feitiço do Lio (F): um para a arma que está na mão, com a sua recarga; as magias que saem nos combos; e as do gigante.
## As fichas estão em poderes.gd; o que cada um faz, em feiticos/. Saem no toque: não há barra a gastar nem botão a segurar.
class_name MagicComponent
extends Node

signal conjurou(qual: String)
signal ainda_nao                        ## pediu antes de a recarga acabar

const S := PlayerStateMachine.State
const LEMBRA := 0.40
const NO_COMBO := 0.5

var liberado: bool:                     ## a magia das mãos: só depois do mestre do Fogo
	get: return Progresso.maos
	set(v): Progresso.maos = v
var mira: Node3D                        ## quem vai receber
var ponto := Vector3.ZERO               ## onde vai bater
var recargas := {}                      ## feitiço -> segundos que ainda faltam
var _bola := BolaFogo.new()             ## a chama na palma, nos feitiços das mãos
var _do_combo := {}                     ## magia -> até quando (ms) ela conta como saída de um combo
var _pedido := ""
var _pedido_ha := INF
var _avanca := 1.0                      ## quanto do caminho do gesto o corpo anda
var _lancou := false
var _qual := ""
var _ficha := {}

@onready var lio: PlayerController = get_parent()
@onready var combate: CombatComponent = lio.get_node("CombatComponent")


func _ready() -> void:
	lio.add_to_group("lio")
	var e: Skeleton3D = lio.get_node("VisualRoot/CharacterModel").find_child("Skeleton3D", true, false)
	var b := BoneAttachment3D.new()
	e.add_child(b)
	b.bone_name = "LeftMiddleProximal"
	b.add_child(_bola)


## O que o botão do Feitiço solta agora; vazio se a arma na mão ainda não tem magia.
func qual() -> String:
	if combate.especial.ativo:
		return "juizo"                      # gigante, a magia é outra
	if combate.arma == "maos" and not liberado:
		return ""
	return Poderes.da_arma(combate.arma).get("feitico", "")


func ficha(f: String) -> Dictionary:
	return Poderes.GIGANTE[f] if Poderes.GIGANTE.has(f) else Poderes.FEITICOS[f]


## Quantos segundos a magia leva para voltar.
func espera(f: String) -> float:
	var s := ficha(f)
	return s.recarga * (Poderes.ESPERA_DA_RUNA[Progresso.forca_da(s.arma) - 1] if Poderes.FICHAS.has(s.get("arma", "")) else 1.0)


## 0 = acabou de sair, 1 = pronto.
func pronto(f: String) -> float:
	var r := espera(f)
	return 1.0 if r <= 0.0 else 1.0 - clampf(recargas.get(f, 0.0) / r, 0.0, 1.0)


## Pede o Feitiço, ou uma magia do gigante pelo nome.
func pedir(o_que := "") -> void:
	var f := o_que if o_que != "" else qual()
	if f == "":
		return
	if recargas.get(f, 0.0) > LEMBRA:
		ainda_nao.emit()
		Sons.tocar("aviso", Vector3.INF, -18.0, 0.6)
		return
	_pedido = f
	_pedido_ha = 0.0


## Quem luta bem recarrega mais depressa: cada golpe que acerta tira um pouco da espera.
func adianta(s: float) -> void:
	for f: String in recargas:
		recargas[f] = maxf(0.0, recargas[f] - s)


## A ponta do cajado, de onde saem os poderes.
func ponta() -> Vector3:
	return combate.rastro.global_transform * RastroCajado.PONTAS[0][0]


## Direção plana até quem vai receber.
func para_o_alvo() -> Vector3:
	var d := (mira.global_position if is_instance_valid(mira) else ponto) - lio.global_position
	d.y = 0.0
	return d.normalized() if d.length() > 0.3 else Feitico.frente(lio)


## O lugar no chão onde o feitiço cai, no máximo a `longe` metros.
func no_chao(longe: float) -> Vector3:
	var d := (mira.global_position if is_instance_valid(mira) else ponto) - lio.global_position
	if not is_instance_valid(mira):
		d = d.limit_length(minf(longe, 6.0))
	return lio.global_position + d.limit_length(longe)


func _physics_process(dt: float) -> void:
	_pedido_ha += dt
	for f: String in recargas:
		recargas[f] = maxf(0.0, recargas[f] - dt)
	if lio.estados.atual == S.CAST:
		_conjurando()
		return
	_bola.forca = move_toward(_bola.forca, 0.0, dt * 6.0)
	if _pedido_ha < LEMBRA and recargas.get(_pedido, 0.0) <= 0.0 and lio.controlavel and not lio.levando and lio.is_on_floor() and _da_para_comecar():
		_comecar()


## Livre, saindo da esquiva ou logo depois de um golpe acertar: o feitiço entra na sequência.
func _da_para_comecar() -> bool:
	if lio.estados.livre():
		return true
	return lio.estados.atual in [S.ATTACK_LIGHT, S.ATTACK_HEAVY] and combate.ja_bateu()


func _comecar() -> void:
	_pedido_ha = INF
	_qual = _pedido
	_ficha = ficha(_qual)
	_lancou = false
	if lio.agachado:
		lio.alternar_agachado()
		if lio.agachado:
			return
	combate.largar_golpe()
	lio.estados.trocar(S.IDLE, true)
	lio.estados.trocar(S.CAST, true)
	lio.animador.tocar(_ficha.anim)
	lio.freio_da_acao = 10.0
	_apontar()
	lio.virar_para(ponto, true)
	if _ficha.has("arquivo") and Deslocamento.tem(_ficha.anim):          # o corpo avança com o gesto, sem atropelar ninguém
		lio.gesto_que_anda = _ficha.anim
		lio.golpe_que_anda = true
		var perto := Vector3(mira.global_position - lio.global_position).slide(Vector3.UP).length() if is_instance_valid(mira) else INF
		_avanca = clampf((perto - 1.3) / maxf(Deslocamento.ate(_ficha.anim, _ficha.fim), 0.2), 0.0, 1.0)
		lio.para_onde = Vector3.ZERO
	if _qual == "mago":
		combate.especial.preparar()
	elif _ficha.has("arquivo"):
		var s: GDScript = load("res://scripts/magic/feiticos/%s.gd" % _ficha.arquivo)
		if s.has_method("juntar"):
			s.juntar(self, Progresso.nivel(_qual))
	if _ficha.som != "":
		Sons.tocar(_ficha.som, lio.global_position + Vector3.UP * 1.3, 0.0, randf_range(0.97, 1.05))


## A mesma magia, sem gesto nem espera, com o último golpe de um combo. Fere menos do que a do Feitiço.
func soltar_no_combo(f: String, em: Node3D) -> void:
	mira = em
	ponto = em.global_position + Vector3.UP * 1.15 if em else lio.global_position + Feitico.frente(lio) * 5.0 + Vector3.UP * 1.15
	_do_combo[f] = Time.get_ticks_msec() + 1800
	load("res://scripts/magic/feiticos/%s.gd" % ficha(f).arquivo).soltar(self, Progresso.nivel(f))


## Quanto o dano de uma magia muda pela força da runa e por ter saído de um combo.
func vezes(f: String) -> float:
	var arma: String = ficha(f).arma
	return (NO_COMBO if Time.get_ticks_msec() < _do_combo.get(f, 0) else 1.0) * (Poderes.FORCA_DA_RUNA[Progresso.forca_da(arma) - 1] if arma != "maos" else 1.0)


func _conjurando() -> void:
	var t := lio.estados.tempo
	if lio.golpe_que_anda:
		lio.para_onde = Feitico.frente(lio) * Deslocamento.frente(_ficha.anim, t) * lio.passo() * _avanca
	if t < _ficha.solta:
		if combate.arma == "maos" and _ficha.has("arquivo"):
			_bola.forca = 0.8 * smoothstep(0.02, _ficha.solta * 0.8, t)
			_bola.abre = lerpf(1.9, 0.75, smoothstep(0.0, 0.5, t))
		_apontar()
		# o corpo não fica preso: até soltar, a esquiva ainda corta o gesto (e não gasta o feitiço)
		if _qual != "mago" and t < _ficha.solta * 0.7 and combate.quer("esquivar"):
			_acaba()
	elif not _lancou:
		_lancou = true
		_bola.forca = 0.0
		recargas[_qual] = espera(_qual)
		if Poderes.GIGANTE.has(_qual):
			combate.especial.soltar(_qual)
		else:
			load("res://scripts/magic/feiticos/%s.gd" % _ficha.arquivo).soltar(self, Progresso.nivel(_qual))
		conjurou.emit(_qual)
	if t >= _ficha.fim or _lancou and t > _ficha.solta + 0.22 and combate.quer(""):
		_acaba()


func _acaba() -> void:
	_bola.forca = 0.0
	lio.gesto_que_anda = ""
	lio.golpe_que_anda = false
	lio.freio_da_acao = 14.0
	lio.estados.trocar(S.IDLE, true)


## Quem está perto do centro da tela; se ninguém estiver, o inimigo que o Lio encara; por fim, o ponto que a câmera olha.
## Com as mãos vazias a magia é de perto: vale quem estiver ao alcance, para onde o jogador aponta.
func _apontar() -> void:
	var cam := lio.camera.cam
	var o := cam.global_position
	var f := -cam.global_basis.z
	var espaco := lio.get_world_3d().direct_space_state
	mira = null
	if combate.arma == "maos" and not combate.especial.ativo:
		var d := lio.comando()
		mira = combate._alvo_perto(d if d.length() > 0.1 else Feitico.frente(lio), 7.0, true)
		ponto = mira.global_position + Vector3.UP * 1.15 if mira else lio.global_position + (d.normalized() if d.length() > 0.1 else Feitico.frente(lio)) * 4.0 + Vector3.UP * 1.15
		lio.virar_para(ponto)
		return
	var nota := INF
	for a: Node3D in get_tree().get_nodes_in_group("alvo"):
		var p := a.global_position + Vector3.UP * 1.15
		var d := p.distance_to(lio.global_position)
		var ang := rad_to_deg((p - o).angle_to(f))
		if d > 22.0 or ang > (28.0 if d < 5.0 else 13.0) or ang + d * 0.4 > nota:
			continue
		var r := PhysicsRayQueryParameters3D.create(lio.global_position + Vector3.UP * 1.5, p, 1)
		var h := espaco.intersect_ray(r)
		if h and h.position.distance_to(p) > 0.7:
			continue
		nota = ang + d * 0.4
		mira = a
	if not mira and is_instance_valid(combate.alvo) and not lio.em_foco() and combate.alvo.global_position.distance_to(lio.global_position) < 9.0:
		mira = combate.alvo
	if mira:
		ponto = mira.global_position + Vector3.UP * 1.15
	else:
		var r := PhysicsRayQueryParameters3D.create(o + f * 2.6, o + f * 30.0, 1 | 4)
		r.exclude = [lio.get_rid()]
		var h := espaco.intersect_ray(r)
		ponto = h.position if h else o + f * 30.0
	lio.virar_para(ponto)
