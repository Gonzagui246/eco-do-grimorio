## Fichas dos monstros. Um monstro novo com o mesmo corpo é só uma ficha; com outro corpo, muda `corpo` e os tempos dos golpes.
class_name FichasMonstros
extends RefCounted

## ritmo = velocidade das animações de ataque; poderes = o que ele sabe além das garras; deixa = [item, chance].
const FICHAS := {
	"caminhante": {"nome": "Caminhante Sombrio", "vida": 210.0, "postura": 60.0, "dano": 1.0, "ritmo": 1.0, "tamanho": 1.0, "cor": Color(0.70, 0.28, 1.0),
		"poderes": ["seta"], "experiencia": 35, "deixa": [["cinza", 1.0], ["erva", 0.45]]},
	"caminhante_velho": {"nome": "Caminhante Antigo", "vida": 320.0, "postura": 85.0, "dano": 1.25, "ritmo": 1.08, "tamanho": 1.10, "cor": Color(0.86, 0.20, 0.95),
		"poderes": ["seta", "espinhos", "passo"], "experiencia": 70, "deixa": [["cinza", 1.0], ["erva", 0.6], ["raiz", 0.5]]},
}
## Poderes de sombra. de/ate = distância em que servem; anim = animação que os carrega; solta = instante em que saem; descanso = segundos até usar outro.
const PODERES := {
	"seta": {"de": 4.0, "ate": 14.0, "anim": "garra_1", "solta": 0.74, "fim": 1.15, "descanso": 5.0, "dano": 13},
	"espinhos": {"de": 2.6, "ate": 9.0, "anim": "esmaga", "solta": 1.26, "fim": 1.95, "descanso": 8.0, "dano": 22},
	"passo": {"de": 3.0, "ate": 12.0, "anim": "", "solta": 0.45, "fim": 0.62, "descanso": 7.0, "dano": 0},
}
