## Fichas dos monstros. Um monstro novo com o mesmo esqueleto é só uma ficha; `corpo` diz qual malha usa.
## fraco = a arma que ele teme, e dá para ver no corpo:
##   "maos"   = casca de pedra: o cajado resvala; os punhos racham as placas, elas caem e aí o cajado castiga.
##   "cajado" = corpo que vira fumaça nas pontas: o punho atravessa; o cajado corta.
class_name FichasMonstros
extends RefCounted

## ritmo = velocidade das animações de ataque; golpes = [golpe, peso no sorteio]; braco = quantas vezes mais longe as garras chegam;
## casca = quanto as placas aguentam; esvai = quanto do corpo já é fumaça; deixa = [item, chance].
const BASE := {"corpo": "caminhante", "vida": 200.0, "postura": 60.0, "dano": 1.0, "ritmo": 1.0, "tamanho": 1.0, "braco": 1.0, "casca": 0.0, "esvai": 0.0,
	"capsula": Vector2(0.36, 1.9), "golpes": [["garra_1", 0.72], ["esmaga", 0.28]], "poderes": [], "cor": Color(0.70, 0.28, 1.0), "corre": 1.0, "experiencia": 35, "deixa": []}
const FICHAS := {
	"caminhante": {"nome": "Caminhante Sombrio", "vida": 190.0, "fraco": "cajado", "esvai": 0.85,
		"poderes": ["seta"], "deixa": [["cinza", 1.0], ["erva", 0.45]]},
	"caminhante_casca": {"nome": "Caminhante de Casca", "vida": 220.0, "postura": 70.0, "fraco": "maos", "casca": 62.0, "ritmo": 0.95, "corre": 0.85, "cor": Color(0.62, 0.34, 1.0),
		"golpes": [["garra_1", 0.5], ["esmaga", 0.3], ["investe", 0.2]], "experiencia": 45, "deixa": [["cinza", 1.0], ["erva", 0.45]]},
	"caminhante_velho": {"nome": "Caminhante Antigo", "vida": 320.0, "postura": 85.0, "fraco": "maos", "casca": 84.0, "dano": 1.25, "ritmo": 1.08, "tamanho": 1.10, "cor": Color(0.86, 0.20, 0.95),
		"poderes": ["seta", "espinhos", "passo"], "experiencia": 70, "deixa": [["cinza", 1.0], ["erva", 0.6], ["raiz", 0.5]]},
	"vulto": {"nome": "Vulto", "vida": 130.0, "postura": 40.0, "fraco": "cajado", "esvai": 1.35, "dano": 0.85, "ritmo": 1.18, "tamanho": 0.94, "corre": 1.2, "cor": Color(0.45, 0.42, 1.0),
		"poderes": ["seta", "passo"], "experiencia": 40, "deixa": [["cinza", 1.0], ["erva", 0.35]]},
	# quem ficou no lago: lento, pingando, sem poder de longe
	"afogado": {"nome": "Afogado", "vida": 120.0, "postura": 48.0, "fraco": "cajado", "esvai": 0.55, "dano": 0.75, "ritmo": 0.86, "corre": 0.72, "cor": Color(0.36, 0.40, 1.0),
		"golpes": [["garra_1", 0.8], ["esmaga", 0.2]], "experiencia": 20, "deixa": [["cinza", 1.0], ["erva", 0.4]]},
	"afogado_lama": {"nome": "Afogado de Lama", "vida": 130.0, "postura": 52.0, "fraco": "maos", "casca": 40.0, "dano": 0.8, "ritmo": 0.84, "corre": 0.68, "cor": Color(0.42, 0.36, 1.0),
		"golpes": [["garra_1", 0.7], ["esmaga", 0.3]], "experiencia": 25, "deixa": [["cinza", 1.0], ["erva", 0.4]]},
	# o mais antigo do lago: só se levanta quando a água acaba
	"afogado_velho": {"nome": "O Primeiro Afogado", "vida": 430.0, "postura": 105.0, "fraco": "maos", "casca": 92.0, "esvai": 0.4, "dano": 1.1, "ritmo": 0.88, "tamanho": 1.20, "braco": 1.12, "corre": 0.78, "cor": Color(0.30, 0.52, 1.0),
		"golpes": [["garra_1", 0.5], ["esmaga", 0.35], ["investe", 0.15]], "poderes": ["espinhos"], "experiencia": 90, "deixa": [["cinza", 1.0], ["erva", 1.0], ["raiz", 1.0]]},
	# quem vigiava as medas: a terra que as cobria queimou nele
	"carvoeiro": {"nome": "O Vigia das Medas", "vida": 470.0, "postura": 110.0, "fraco": "maos", "casca": 96.0, "esvai": 0.5, "dano": 1.1, "ritmo": 0.94, "tamanho": 1.20, "braco": 1.12, "corre": 0.86, "cor": Color(1.0, 0.46, 0.16),
		"golpes": [["garra_1", 0.45], ["esmaga", 0.35], ["investe", 0.2]], "poderes": ["seta", "espinhos"], "experiencia": 90, "deixa": [["cinza", 1.0], ["erva", 1.0], ["raiz", 0.6]]},
	"bruto": {"nome": "Bruto das Sombras", "corpo": "bruto", "vida": 560.0, "postura": 150.0, "fraco": "maos", "casca": 150.0, "dano": 1.45, "ritmo": 0.84, "tamanho": 1.30, "braco": 1.55, "corre": 0.82,
		"capsula": Vector2(0.62, 2.1), "golpes": [["garra_1", 0.42], ["esmaga", 0.33], ["investe", 0.25]], "cor": Color(0.80, 0.24, 1.0),
		"poderes": ["espinhos"], "experiencia": 160, "deixa": [["cinza", 1.0], ["erva", 1.0], ["raiz", 1.0]]},
	# o mestre do Fogo (forjador.gd): ferro em brasa que as mãos racham; aberto, o cajado castiga
	"forjador": {"nome": "Brás, o mago do fogo", "corpo": "forjador", "vida": 860.0, "postura": 165.0, "fraco": "maos", "casca": 150.0, "dano": 1.2, "ritmo": 0.92, "tamanho": 1.24, "braco": 1.75, "corre": 0.86, "firme": true,
		"capsula": Vector2(0.56, 2.1), "golpes": [["garra_1", 0.36], ["esmaga", 0.38], ["investe", 0.26]], "cor": Color(1.0, 0.40, 0.10),
		"poderes": ["fenda", "chuva"], "experiencia": 400, "deixa": [["erva", 1.0], ["raiz", 1.0]]},
}
## Poderes de sombra. de/ate = distância em que servem; anim = animação que os carrega; solta = instante em que saem; descanso = segundos até usar outro.
const PODERES := {
	"seta": {"de": 4.0, "ate": 14.0, "anim": "garra_1", "solta": 0.74, "fim": 1.15, "descanso": 5.0, "dano": 13},
	"espinhos": {"de": 2.6, "ate": 9.0, "anim": "esmaga", "solta": 1.26, "fim": 1.95, "descanso": 8.0, "dano": 22},
	"fenda": {"de": 3.0, "ate": 13.0, "anim": "esmaga", "solta": 1.26, "fim": 1.95, "descanso": 6.5, "dano": 20},
	"chuva": {"de": 2.0, "ate": 16.0, "anim": "ruge", "solta": 0.80, "fim": 1.70, "descanso": 9.0, "dano": 13},
	"passo": {"de": 3.0, "ate": 12.0, "anim": "", "solta": 0.45, "fim": 0.62, "descanso": 7.0, "dano": 0},
}


static func ficha(tipo: String) -> Dictionary:
	return BASE.merged(FICHAS[tipo], true)
