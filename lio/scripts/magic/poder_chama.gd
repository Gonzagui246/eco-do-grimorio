## Chama: a bola de fogo do cajado, três vezes maior que a da mão.
extends RefCounted


static func soltar(m: MagicComponent) -> void:
	var de := m.ponta()
	FeiticoFogo.lancar(m.lio.get_parent(), de, m.ponto, m.lio, m.mira, 2.1, 62)
	EfeitosGolpe.clarao(m.lio.get_parent(), de, BolaFogo.COR, 2.2, 8.0, 0.35)
	EfeitosGolpe.ar(m.lio.get_parent(), de, 2.6, BolaFogo.COR)
	Sons.tocar("fogo_lanca", de, 4.0, 0.8)
	m.lio.camera.tremer(0.03)
	m.lio.camera.empurrar(-0.10)
