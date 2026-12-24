## Fichas dos golpes das duas armas, mãos e cajado, e as sequências de botões que levam a cada um.
## Para criar um golpe: uma animação em blender/lio_combate.py ou lio_captura.py, uma ficha aqui e a sequência em CADEIAS.
class_name Golpes
extends RefCounted

## Tempos em segundos. acertos = quando pega; emenda = a partir de quando o próximo botão entra; passos = [instante, m/s para a frente].
## alcance em metros, abre em graus para cada lado; postura = quanto desequilibra (vezes o dano); ergue = joga para o alto (m/s).
## efeito: "onda" (o chão responde), "runas" (as runas se abrem no chão), "" (só o rastro).
## As mãos ferem pouco e quebram a postura; o cajado alcança longe e castiga quem já está aberto.
const FICHAS := {
	"golpe_1": {"arma": "cajado", "nome": "Corte do cajado", "acertos": [0.31], "emenda": 0.46, "fim": 0.66, "alcance": 2.3, "abre": 72.0, "passos": [[0.12, 3.8]], "dano": 13, "postura": 0.6, "pausa": 0.05, "tremor": 0.014, "som": "assobio_1", "efeito": ""},
	"golpe_2": {"arma": "cajado", "nome": "Revés", "acertos": [0.30], "emenda": 0.47, "fim": 0.68, "alcance": 2.3, "abre": 78.0, "passos": [[0.10, 3.8]], "dano": 14, "postura": 0.6, "pausa": 0.05, "tremor": 0.014, "som": "assobio_2", "efeito": ""},
	"golpe_3": {"arma": "cajado", "nome": "Machado de lenha", "acertos": [0.50], "emenda": 0.7, "fim": 0.92, "perto": 1.6, "alcance": 2.5, "abre": 42.0, "passos": [[0.22, 4.8]], "dano": 26, "postura": 0.9, "empurra": 2.4, "pausa": 0.09, "tremor": 0.030, "som": "assobio_1", "efeito": "onda", "raio": 1.5},
	"golpe_forte": {"arma": "cajado", "nome": "Varredura", "acertos": [0.67], "emenda": 0.84, "fim": 1.08, "perto": 1.7, "alcance": 2.8, "abre": 92.0, "passos": [[0.46, 5.2]], "dano": 36, "postura": 1.0, "empurra": 3.6, "pausa": 0.11, "tremor": 0.036, "som": "assobio_forte", "efeito": ""},
	"giro": {"arma": "cajado", "nome": "Roda de brasas", "acertos": [0.30, 0.48, 0.66], "emenda": 0.82, "fim": 1.00, "alcance": 2.7, "abre": 180.0, "passos": [[0.18, 3.4], [0.48, 3.0]], "dano": 15, "postura": 0.7, "pausa": 0.04, "tremor": 0.020, "som": "assobio_forte", "efeito": ""},
	"ascende": {"arma": "cajado", "nome": "Raiz que sobe", "acertos": [0.42], "emenda": 0.6, "fim": 0.84, "alcance": 2.4, "abre": 50.0, "passos": [[0.26, 3.6]], "dano": 18, "postura": 0.8, "ergue": 5.4, "pausa": 0.09, "tremor": 0.028, "som": "assobio_forte", "efeito": "sobe"},
	"queda": {"arma": "cajado", "nome": "Queda do carvalho", "acertos": [0.91], "emenda": 1.10, "fim": 1.24, "alcance": 3.4, "abre": 180.0, "passos": [[0.30, 4.4], [0.62, 3.0]], "dano": 46, "postura": 1.2, "pausa": 0.13, "tremor": 0.070, "som": "assobio_forte", "efeito": "onda", "raio": 3.2},
	"finca": {"arma": "cajado", "nome": "Selo no chão", "acertos": [0.65], "emenda": 1.02, "fim": 1.18, "alcance": 3.8, "abre": 180.0, "passos": [], "dano": 40, "postura": 1.2, "ergue": 2.6, "pausa": 0.11, "tremor": 0.060, "som": "assobio_forte", "efeito": "runas", "raio": 3.7},
	"estocada": {"arma": "cajado", "nome": "Estocada", "acertos": [0.31], "emenda": 0.46, "fim": 0.7, "perto": 2.1, "alcance": 3.2, "abre": 24.0, "passos": [[0.22, 6.4]], "dano": 21, "postura": 0.7, "empurra": 1.4, "pausa": 0.07, "tremor": 0.020, "som": "assobio_2", "efeito": "ponta"},
	"agulhas": {"arma": "cajado", "nome": "Três agulhas", "acertos": [0.15, 0.48, 0.80], "emenda": 0.94, "fim": 1.08, "perto": 2.0, "alcance": 3.1, "abre": 26.0, "passos": [[0.08, 2.6], [0.38, 2.6], [0.70, 5.4]], "dano": 16, "postura": 0.6, "pausa": 0.05, "tremor": 0.016, "som": "assobio_2", "efeito": "ponta"},
	"moinho": {"arma": "cajado", "nome": "Moinho", "acertos": [0.30, 0.46, 0.62, 0.78, 1.02], "emenda": 1.08, "fim": 1.20, "alcance": 2.4, "abre": 55.0, "passos": [[0.20, 3.2], [0.44, 3.2], [0.68, 3.2], [0.92, 3.6]], "dano": 11, "postura": 0.6, "pausa": 0.03, "tremor": 0.014, "som": "assobio_1", "efeito": ""},
	"investida": {"arma": "cajado", "nome": "Investida", "acertos": [0.34], "emenda": 0.48, "fim": 0.74, "alcance": 2.6, "abre": 64.0, "passos": [[0.02, 7.4], [0.20, 5.4]], "dano": 24, "postura": 0.9, "empurra": 1.6, "pausa": 0.08, "tremor": 0.028, "som": "assobio_forte", "efeito": ""},
	"contra": {"arma": "cajado", "nome": "Resposta", "acertos": [0.36], "emenda": 0.52, "fim": 0.78, "perto": 1.7, "alcance": 2.6, "abre": 110.0, "passos": [[0.10, 4.6]], "dano": 28, "postura": 1.0, "empurra": 2.6, "pausa": 0.09, "tremor": 0.030, "som": "assobio_forte", "efeito": ""},
	"saque": {"arma": "cajado", "nome": "Saque", "acertos": [0.37], "emenda": 0.50, "fim": 0.70, "alcance": 2.6, "abre": 60.0, "passos": [[0.10, 5.6]], "dano": 27, "postura": 0.9, "pausa": 0.09, "tremor": 0.034, "som": "assobio_forte", "efeito": "onda", "raio": 1.7},

	"m_jabe": {"arma": "maos", "nome": "Jabe", "acertos": [0.13], "emenda": 0.21, "fim": 0.42, "alcance": 1.75, "abre": 42.0, "passos": [[0.03, 4.6]], "dano": 6, "postura": 2.0, "pausa": 0.035, "tremor": 0.010, "som": "assobio_2", "efeito": "", "punho": "Left"},
	"m_direto": {"arma": "maos", "nome": "Direto", "acertos": [0.16], "emenda": 0.29, "fim": 0.50, "alcance": 1.85, "abre": 42.0, "passos": [[0.04, 5.0]], "dano": 9, "postura": 2.0, "pausa": 0.045, "tremor": 0.014, "som": "assobio_1", "efeito": "", "punho": "Right"},
	"m_gancho": {"arma": "maos", "nome": "Gancho", "acertos": [0.34], "emenda": 0.5, "fim": 0.74, "alcance": 1.95, "abre": 64.0, "passos": [[0.14, 5.0]], "dano": 16, "postura": 2.4, "empurra": 2.0, "pausa": 0.10, "tremor": 0.034, "som": "assobio_forte", "efeito": "murro", "punho": "Right"},
	"m_chute": {"arma": "maos", "nome": "Chute de porta", "acertos": [0.37], "emenda": 0.54, "fim": 0.80, "alcance": 2.2, "abre": 40.0, "passos": [[0.18, 6.0]], "dano": 16, "postura": 2.6, "empurra": 4.6, "pausa": 0.11, "tremor": 0.036, "som": "assobio_forte", "efeito": "murro", "punho": "RightFoot"},
	"m_giro": {"arma": "maos", "nome": "Chute rodado", "acertos": [0.42], "emenda": 0.60, "fim": 0.84, "alcance": 2.3, "abre": 150.0, "passos": [[0.12, 4.4]], "dano": 19, "postura": 2.3, "empurra": 4.0, "pausa": 0.10, "tremor": 0.034, "som": "assobio_forte", "efeito": "", "punho": "RightFoot"},
	"m_sobe": {"arma": "maos", "nome": "Punho que ergue", "acertos": [0.31], "emenda": 0.44, "fim": 0.66, "alcance": 1.9, "abre": 46.0, "passos": [[0.12, 4.4]], "dano": 13, "postura": 2.0, "ergue": 5.8, "pausa": 0.10, "tremor": 0.032, "som": "assobio_forte", "efeito": "sobe", "punho": "Right"},
	"m_lado": {"arma": "maos", "nome": "Chute de lado", "acertos": [0.26], "emenda": 0.40, "fim": 0.62, "alcance": 2.3, "abre": 38.0, "passos": [[0.02, 7.2], [0.14, 6.0]], "dano": 12, "postura": 2.4, "empurra": 2.0, "pausa": 0.07, "tremor": 0.022, "som": "assobio_1", "efeito": "", "punho": "RightFoot"},
	"m_meia": {"arma": "maos", "nome": "Meia-lua", "acertos": [0.26], "emenda": 0.42, "fim": 0.62, "alcance": 2.2, "abre": 80.0, "passos": [[0.02, 6.6], [0.14, 5.0]], "dano": 14, "postura": 2.6, "empurra": 2.0, "pausa": 0.09, "tremor": 0.028, "som": "assobio_forte", "efeito": "murro", "punho": "RightFoot"},
	"m_chao": {"arma": "maos", "nome": "Dois punhos no chão", "acertos": [0.43], "emenda": 0.66, "fim": 0.94, "perto": 1.2, "alcance": 2.9, "abre": 180.0, "passos": [[0.06, 6.4], [0.24, 6.0]], "dano": 24, "postura": 2.6, "ergue": 2.2, "pausa": 0.12, "tremor": 0.060, "som": "assobio_forte", "efeito": "onda", "raio": 2.7, "punho": "Right"},
	"m_corre": {"arma": "maos", "nome": "Ombrada", "acertos": [0.20], "emenda": 0.42, "fim": 0.62, "alcance": 2.0, "abre": 60.0, "passos": [[0.0, 8.0], [0.16, 6.0]], "dano": 17, "postura": 2.8, "empurra": 6.0, "pausa": 0.10, "tremor": 0.036, "som": "assobio_forte", "efeito": "murro", "punho": "LeftUpper"},
	"m_esquiva": {"arma": "maos", "nome": "Troco", "acertos": [0.29], "emenda": 0.44, "fim": 0.66, "alcance": 2.0, "abre": 90.0, "passos": [[0.06, 6.0]], "dano": 20, "postura": 3.0, "pausa": 0.11, "tremor": 0.036, "som": "assobio_forte", "efeito": "murro", "punho": "Right"},
	"embainha": {"arma": "maos", "nome": "Guarda e chuta", "acertos": [0.29], "emenda": 0.42, "fim": 0.64, "alcance": 2.2, "abre": 44.0, "passos": [[0.12, 5.6]], "dano": 15, "postura": 2.6, "empurra": 4.0, "pausa": 0.09, "tremor": 0.030, "som": "assobio_forte", "efeito": "murro", "punho": "RightFoot"},
}
## L = golpe rápido, P = golpe forte. A sequência recomeça quando não há continuação.
const CADEIAS := {
	"cajado": {
		"L": "golpe_1", "LL": "golpe_2", "LLL": "golpe_3", "LLP": "giro",
		"LP": "ascende", "LPL": "golpe_1", "LPP": "queda",
		"P": "golpe_forte", "PP": "finca", "PL": "estocada", "PLL": "agulhas", "PLP": "moinho",
	},
	"maos": {
		"L": "m_jabe", "LL": "m_direto", "LLL": "m_gancho", "LLP": "m_giro",
		"LP": "m_sobe", "LPL": "m_direto", "LPP": "m_chao",
		"P": "m_chute", "PP": "m_chao", "PL": "m_lado", "PLL": "m_meia", "PLP": "m_giro",
	},
}
## Nível da arma que abre cada sequência; as que não estão aqui ele já sabe.
const NIVEL := {"LLP": 2, "LP": 2, "PP": 2, "LPP": 3, "PLL": 3, "PLP": 3}
## A magia que sai com o último golpe (Arremate): "sopro" = a menor da arma, "feitico" = o próprio Feitiço, "runa" = o chão responde.
const MAGIA := {"LLL": "runa", "LLP": "sopro", "LP": "runa", "PP": "runa", "LPP": "feitico", "PLL": "sopro", "PLP": "runa"}
## Golpes que não saem de uma sequência: correndo, logo depois da esquiva e na troca de arma.
const SOLTOS := {
	"cajado": {"corre": "investida", "esquiva": "contra", "troca": "saque"},
	"maos": {"corre": "m_corre", "esquiva": "m_esquiva", "troca": "embainha"},
}
## Como cada golpe aparece no caderno, com os botões e o que ele faz.
const LISTA := {
	"cajado": [
		["LLL", "Três golpes que terminam no chão."],
		["LLP", "Uma volta inteira. Abre espaço quando cercam o Lio."],
		["LP", "Raspa o chão e joga o inimigo para o alto."],
		["LPP", "Salta atrás dele e desce com o corpo todo."],
		["PP", "Crava o cajado. As runas sobem em volta."],
		["PL", "Estica o corpo e fura de longe."],
		["PLL", "Três furos em alturas diferentes."],
		["PLP", "O cajado gira na palma enquanto ele avança."],
		["corre", "Correndo, golpe rápido: entra raspando."],
		["esquiva", "Logo depois de esquivar, golpe rápido: devolve em dobro."],
		["troca", "De mãos vazias, no meio da luta: o cajado sai das costas já descendo."],
	],
	"maos": [
		["LLL", "Dois socos retos e um gancho com o quadril. Quebra a guarda de quase tudo."],
		["LLP", "Roda o corpo e varre com a perna."],
		["LP", "O punho sobe de baixo e tira o inimigo do chão."],
		["LPP", "Desce com os dois punhos no chão."],
		["P", "Chute de sola, como quem arromba uma porta. Empurra longe."],
		["PL", "Chute de lado, para manter distância."],
		["PLL", "Meia-lua na altura da cabeça."],
		["corre", "Correndo, golpe rápido: entra de ombro."],
		["esquiva", "Logo depois de esquivar, golpe rápido: devolve em dobro."],
		["troca", "Com o cajado na mão, no meio da luta: ele vai para as costas e a perna já sai."],
	],
}


static func de(sequencia: String, arma := "cajado") -> String:
	return SOLTOS[arma].get(sequencia, CADEIAS[arma].get(sequencia, ""))


## Qual golpe sai de `sequencia` + `botao`, só entre os que o nível da arma já abriu. Devolve [golpe, nova sequência].
static func proximo(sequencia: String, botao: String, nivel: int, arma := "cajado") -> Array:
	var s := sequencia + botao
	if CADEIAS[arma].has(s) and NIVEL.get(s, 1) <= nivel:
		return [CADEIAS[arma][s], s]
	return [CADEIAS[arma][botao], botao]


static func duracao_util(g: String) -> float:
	return FICHAS[g].fim
