## Fichas dos golpes de cajado e as sequências de botões que levam a cada um.
## Para criar um golpe: uma animação em blender/lio_combate.py, uma ficha aqui e a sequência em CADEIAS.
class_name Golpes
extends RefCounted

## Tempos em segundos. acertos = quando o cajado pega; emenda = a partir de quando o próximo botão entra; passos = [instante, m/s para a frente].
## alcance em metros, abre em graus para cada lado; postura = quanto desequilibra (vezes o dano); ergue = joga para o alto (m/s).
## efeito: "onda" (o chão responde), "runas" (as runas se abrem no chão), "" (só o rastro). preco = experiência para aprender.
const FICHAS := {
	"golpe_1": {"nome": "Corte do cajado", "acertos": [0.31], "emenda": 0.40, "fim": 0.62, "alcance": 2.1, "abre": 72.0, "passos": [[0.12, 3.6]], "dano": 10, "postura": 1.0, "pausa": 0.05, "tremor": 0.014, "som": "assobio_1", "efeito": "", "preco": 0},
	"golpe_2": {"nome": "Revés", "acertos": [0.30], "emenda": 0.40, "fim": 0.64, "alcance": 2.1, "abre": 78.0, "passos": [[0.10, 3.6]], "dano": 11, "postura": 1.0, "pausa": 0.05, "tremor": 0.014, "som": "assobio_2", "efeito": "", "preco": 0},
	"golpe_3": {"nome": "Machado de lenha", "acertos": [0.50], "emenda": 0.68, "fim": 0.90, "alcance": 2.3, "abre": 42.0, "passos": [[0.22, 4.6]], "dano": 20, "postura": 1.3, "pausa": 0.09, "tremor": 0.030, "som": "assobio_1", "efeito": "onda", "raio": 1.5, "preco": 0},
	"golpe_forte": {"nome": "Varredura", "acertos": [0.67], "emenda": 0.82, "fim": 1.04, "alcance": 2.5, "abre": 92.0, "passos": [[0.46, 5.0]], "dano": 30, "postura": 1.6, "pausa": 0.11, "tremor": 0.036, "som": "assobio_forte", "efeito": "", "preco": 0},
	"giro": {"nome": "Roda de brasas", "acertos": [0.30, 0.48, 0.66], "emenda": 0.82, "fim": 1.00, "alcance": 2.5, "abre": 180.0, "passos": [[0.18, 3.4], [0.48, 3.0]], "dano": 13, "postura": 1.1, "pausa": 0.04, "tremor": 0.020, "som": "assobio_forte", "efeito": "", "preco": 60},
	"ascende": {"nome": "Raiz que sobe", "acertos": [0.42], "emenda": 0.56, "fim": 0.80, "alcance": 2.2, "abre": 50.0, "passos": [[0.26, 3.6]], "dano": 16, "postura": 1.2, "ergue": 5.4, "pausa": 0.09, "tremor": 0.028, "som": "assobio_forte", "efeito": "sobe", "preco": 90},
	"queda": {"nome": "Queda do carvalho", "acertos": [0.91], "emenda": 1.10, "fim": 1.24, "alcance": 3.2, "abre": 180.0, "passos": [[0.30, 4.4], [0.62, 3.0]], "dano": 38, "postura": 1.8, "pausa": 0.13, "tremor": 0.070, "som": "assobio_forte", "efeito": "onda", "raio": 3.2, "preco": 160},
	"finca": {"nome": "Selo no chão", "acertos": [0.65], "emenda": 1.02, "fim": 1.18, "alcance": 3.7, "abre": 180.0, "passos": [], "dano": 34, "postura": 2.0, "ergue": 2.6, "pausa": 0.11, "tremor": 0.060, "som": "assobio_forte", "efeito": "runas", "raio": 3.7, "preco": 140},
	"estocada": {"nome": "Estocada", "acertos": [0.31], "emenda": 0.44, "fim": 0.68, "alcance": 2.9, "abre": 24.0, "passos": [[0.22, 6.4]], "dano": 17, "postura": 1.2, "pausa": 0.07, "tremor": 0.020, "som": "assobio_2", "efeito": "ponta", "preco": 60},
	"agulhas": {"nome": "Três agulhas", "acertos": [0.16, 0.46, 0.78], "emenda": 0.92, "fim": 1.04, "alcance": 2.8, "abre": 26.0, "passos": [[0.08, 2.6], [0.38, 2.6], [0.70, 5.4]], "dano": 13, "postura": 1.0, "pausa": 0.05, "tremor": 0.016, "som": "assobio_2", "efeito": "ponta", "preco": 120},
	"moinho": {"nome": "Moinho", "acertos": [0.30, 0.46, 0.62, 0.78, 1.02], "emenda": 1.08, "fim": 1.20, "alcance": 2.2, "abre": 55.0, "passos": [[0.20, 3.2], [0.44, 3.2], [0.68, 3.2], [0.92, 3.6]], "dano": 9, "postura": 1.0, "pausa": 0.03, "tremor": 0.014, "som": "assobio_1", "efeito": "", "preco": 140},
	"investida": {"nome": "Investida", "acertos": [0.34], "emenda": 0.46, "fim": 0.70, "alcance": 2.4, "abre": 64.0, "passos": [[0.02, 7.0], [0.20, 5.0]], "dano": 20, "postura": 1.4, "pausa": 0.08, "tremor": 0.028, "som": "assobio_forte", "efeito": "", "preco": 50},
	"contra": {"nome": "Resposta", "acertos": [0.36], "emenda": 0.48, "fim": 0.72, "alcance": 2.4, "abre": 110.0, "passos": [[0.10, 4.2]], "dano": 24, "postura": 1.6, "pausa": 0.09, "tremor": 0.030, "som": "assobio_forte", "efeito": "", "preco": 80},
	"palma": {"nome": "Palma de fogo", "acertos": [0.32], "emenda": 0.50, "fim": 0.68, "alcance": 3.0, "abre": 38.0, "passos": [[0.18, 5.6]], "dano": 26, "postura": 1.8, "empurra": 7.0, "pausa": 0.12, "tremor": 0.045, "som": "fogo_lanca", "efeito": "palma", "preco": 100},
}
## L = golpe rápido, P = golpe forte, F = magia. A sequência recomeça quando não há continuação.
const CADEIAS := {
	"L": "golpe_1", "LL": "golpe_2", "LLL": "golpe_3", "LLP": "giro",
	"LP": "ascende", "LPL": "golpe_1", "LPP": "queda",
	"P": "golpe_forte", "PP": "finca", "PL": "estocada", "PLL": "agulhas", "PLP": "moinho",
	"LF": "palma", "LLF": "palma", "PF": "palma", "PLF": "palma", "LPF": "palma",
}
## Como cada golpe aparece no caderno, com os botões e o que ele faz.
const LISTA := [
	["LLL", "Três golpes que terminam no chão."],
	["LLP", "Uma volta inteira. Abre espaço quando cercam o Lio."],
	["LP", "Raspa o chão e joga o inimigo para o alto."],
	["LPP", "Salta atrás dele e desce com o corpo todo."],
	["PP", "Crava o cajado. As runas sobem em volta."],
	["PL", "Estica o corpo e fura de longe."],
	["PLL", "Três furos em alturas diferentes."],
	["PLP", "O cajado gira na palma enquanto ele avança."],
	["LLF", "Fecha qualquer sequência com a palma acesa. Pede o fogo da mão."],
	["corre", "Correndo, golpe rápido: entra raspando."],
	["esquiva", "Logo depois de esquivar, golpe rápido: devolve em dobro."],
]


static func de(sequencia: String) -> String:
	return {"corre": "investida", "esquiva": "contra"}.get(sequencia, CADEIAS.get(sequencia, ""))


## Qual golpe sai de `sequencia` + `botao`, só entre os que o Lio aprendeu. Devolve [golpe, nova sequência].
static func proximo(sequencia: String, botao: String, sabe: Callable) -> Array:
	var s := sequencia + botao
	if CADEIAS.has(s) and sabe.call(CADEIAS[s]):
		return [CADEIAS[s], s]
	if botao == "F":
		return ["", ""]
	return [CADEIAS[botao], botao]


static func duracao_util(g: String) -> float:
	return FICHAS[g].fim
