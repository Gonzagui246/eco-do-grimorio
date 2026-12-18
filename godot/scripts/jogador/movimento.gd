# Movimento do Lio: aceleração, gravidade e pulo. Não sabe nada de câmera, magia ou animação.
class_name Movimento
extends Node

signal pulou
signal aterrissou

var corpo: CharacterBody3D
var dados: JogadorData
var peso := 1.0           # multiplica a gravidade (golpes no ar flutuam)
var no_ar := 0.0          # há quanto tempo está sem chão
var _pulo_pedido := 0.0   # guarda o botão por um instante, para não perder pulos

func preparar(c: CharacterBody3D, d: JogadorData) -> void:
	corpo = c; dados = d

# Direção pedida pelo teclado, relativa à câmera.
func direcao(yaw: float) -> Vector3:
	var i := Input.get_vector("mover_esq", "mover_dir", "mover_frente", "mover_tras")
	return (Basis(Vector3.UP, yaw) * Vector3(i.x, 0, i.y)).limit_length(1.0)

func andar(alvo: Vector3, dt: float, aceleracao := 10.0) -> void:
	var k := minf(1.0, dt * aceleracao * (0.45 if no_ar > 0.0 else 1.0))
	corpo.velocity.x = lerpf(corpo.velocity.x, alvo.x, k)
	corpo.velocity.z = lerpf(corpo.velocity.z, alvo.z, k)

func pedir_pulo() -> void:
	_pulo_pedido = 0.12

func aplicar(dt: float, pode_pular: bool) -> void:
	_pulo_pedido -= dt
	if pode_pular and _pulo_pedido > 0.0 and no_ar <= dados.tolerancia_pulo:
		_pulo_pedido = 0.0
		no_ar = dados.tolerancia_pulo + 0.01
		corpo.velocity.y = dados.pulo
		pulou.emit()
	elif corpo.is_on_floor() and corpo.velocity.y <= 0.0:
		corpo.velocity.y = -1.0
	else:
		corpo.velocity.y -= dados.gravidade * peso * dt
	corpo.move_and_slide()
	if corpo.is_on_floor():
		if no_ar > 0.25:
			aterrissou.emit()
		no_ar = 0.0
	else:
		no_ar += dt
