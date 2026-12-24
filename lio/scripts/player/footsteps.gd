## Som dos passos: volume pela velocidade, tom levemente diferente a cada passo.
extends AudioStreamPlayer3D

@export var animador: PlayerAnimator


func _ready() -> void:
	animador.pisou.connect(func(forca: float) -> void:
		volume_db = linear_to_db(forca) - 8.0
		pitch_scale = randf_range(0.78, 0.95)
		play())
