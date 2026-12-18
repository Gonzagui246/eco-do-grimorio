# Decide o que o inimigo quer fazer. O corpo (InimigoBase) só obedece.
# Para ligar uma IA no futuro: estenda esta classe, troque decidir() e ponha em InimigoBase.cerebro.
# Recebe uma percepção simples e devolve {"acao": "atacar" | "mover", "dir": Vector3, "vel": 0 a 1}.
class_name CerebroInimigo
extends RefCounted

func decidir(p: Dictionary) -> Dictionary:
	var ate: Vector3 = p.rumo.normalized()
	match p.papel:
		"longe":
			if p.pronto and p.ve_jogador and p.dist < p.alcance_ataque and p.ficha_livre:
				return {"acao": "atacar"}
			return {"acao": "mover", "dir": ate, "vel": 0.0}
		_:
			if p.pronto and p.dist < p.alcance_ataque and p.ficha_livre:
				return {"acao": "atacar"}
			if p.pronto and p.ficha_livre:
				return {"acao": "mover", "dir": ate, "vel": 1.0}
			# sem vez: cerca o jogador, andando de lado
			var lado: Vector3 = ate.cross(Vector3.UP) * p.sentido
			var raio: float = p.dist - p.distancia_cerco
			if absf(raio) > 1.2:
				return {"acao": "mover", "dir": (ate * signf(raio) + lado * 0.5).normalized(), "vel": 0.8}
			return {"acao": "mover", "dir": lado, "vel": 0.45}
