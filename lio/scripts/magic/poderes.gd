## Os feitiços das duas armas. Cada arma leva dois: um leve (F) e um pesado (G), cada um com o seu tempo de recarga e três níveis.
## As mãos têm sempre os mesmos; os do cajado vêm da runa acesa nele. Saem no toque, sem segurar.
## Para criar um: uma animação, uma ficha aqui e um arquivo em scripts/magic/feiticos/ com `static func soltar(m: MagicComponent, nivel: int) -> void`,
## chamado no instante `solta`. Se houver `static func juntar(m, nivel)`, ela corre no começo do gesto.
class_name Poderes
extends RefCounted

## Runas do cajado. postura e alcance = o que a runa acesa acrescenta aos golpes de cajado.
const FICHAS := {
	"chama": {"nome": "Chama", "de": "Carvalhal", "texto": "Fogo de forja. Os golpes põem fogo em quem apanha.", "cor": Color(1.0, 0.42, 0.10), "postura": 1.0, "alcance": 0.15, "leve": "meia_lua", "pesado": "ruptura"},
	"peso": {"nome": "Peso", "de": "Moinho", "texto": "O chão puxa ou larga quando o Lio quer. Os golpes desequilibram muito mais.", "cor": Color(0.22, 0.48, 1.0), "postura": 1.6, "alcance": 0.0, "leve": "mao_pesada", "pesado": "peso"},
	"travessia": {"nome": "Travessia", "de": "Vau", "texto": "A água passa por dentro das coisas. Os golpes chegam mais longe.", "cor": Color(0.16, 0.92, 0.84), "postura": 0.9, "alcance": 0.6, "leve": "travessia", "pesado": "cheia"},
	"voz": {"nome": "Voz", "de": "Alta", "texto": "Um som que empurra o ar. Os golpes interrompem os poderes deles.", "cor": Color(1.0, 0.80, 0.42), "postura": 1.3, "alcance": 0.0, "leve": "sino", "pesado": "voz"},
}
const MAOS := {"nome": "Mãos", "cor": Color(1.0, 0.56, 0.16), "leve": "rajada", "pesado": "explosao"}
## recarga em segundos; solta e fim em segundos do gesto. texto = o que faz; niveis = o que muda em cada nível.
const FEITICOS := {
	"rajada": {"nome": "Rajada", "peso": "leve", "arma": "maos", "anim": "f_rajada", "solta": 0.26, "fim": 0.60, "recarga": 5.0, "som": "fogo_junta", "arquivo": "rajada",
		"texto": "Um sopro curto que sai das palmas e abre a guarda de quem estiver na frente.", "niveis": ["Um sopro.", "Dois sopros seguidos, mais longe.", "Três sopros em leque que racham o chão."]},
	"explosao": {"nome": "Explosão", "peso": "pesado", "arma": "maos", "anim": "f_explosao", "solta": 0.58, "fim": 1.08, "recarga": 15.0, "som": "fogo_junta", "arquivo": "explosao",
		"texto": "Ele junta tudo no peito e abre os braços. Quem estiver em volta voa.", "niveis": ["Uma onda em volta do corpo.", "Duas ondas, a segunda bem maior.", "Três ondas e uma coluna que se vê de longe."]},
	"meia_lua": {"nome": "Meia-lua de brasa", "peso": "leve", "arma": "chama", "anim": "f_cajado", "solta": 0.31, "fim": 0.64, "recarga": 5.0, "som": "assobio_forte", "arquivo": "meia_lua",
		"texto": "Uma lâmina de fogo que sai do cajado e corre pelo chão, queimando o mato.", "niveis": ["Uma lâmina.", "Duas lâminas cruzadas.", "Três lâminas em leque, altas como um homem."]},
	"chama": {"nome": "Chama", "peso": "pesado", "arma": "chama", "anim": "chama_luta", "solta": 1.007, "fim": 1.62, "recarga": 12.0, "som": "fogo_junta", "arquivo": "chama",
		"texto": "O fogo nasce na palma, as letras se abrem em volta dele e a mão empurra tudo para a frente.", "niveis": ["Uma bola de fogo que estoura.", "Maior.", "Maior ainda."]},
	"ruptura": {"nome": "Ruptura", "peso": "pesado", "arma": "chama", "anim": "conj_chama", "solta": 0.59, "fim": 0.98, "recarga": 14.0, "som": "fogo_junta", "arquivo": "ruptura",
		"texto": "O chão se abre em fila até o alvo e estoura debaixo dele.", "niveis": ["Uma fenda.", "Uma fenda mais longa, com um estouro maior.", "Três fendas e uma fogueira no fim."]},
	"mao_pesada": {"nome": "Mão pesada", "peso": "leve", "arma": "peso", "anim": "f_cajado", "solta": 0.31, "fim": 0.64, "recarga": 5.5, "som": "peso_sobe", "arquivo": "mao_pesada",
		"texto": "O ar desaba em cima do alvo e o prende no chão.", "niveis": ["Sobre um inimigo.", "Mais larga: pega quem está ao lado.", "Cai duas vezes e abre um buraco."]},
	"peso": {"nome": "Queda", "peso": "pesado", "arma": "peso", "anim": "peso_luta", "solta": 0.24, "fim": 1.72, "recarga": 16.0, "som": "peso_sobe", "arquivo": "peso",
		"texto": "Tudo dentro do círculo perde o peso, sobe, e depois cai de uma vez.", "niveis": ["Um círculo de quatro metros.", "Cinco metros e pedras maiores.", "Sete metros. Nem as pedras do chão ficam."]},
	"travessia": {"nome": "Travessia", "peso": "leve", "arma": "travessia", "anim": "conj_travessia", "solta": 0.24, "fim": 0.70, "recarga": 4.5, "som": "travessia", "arquivo": "travessia",
		"texto": "Ele atravessa quem está na frente e só depois o corte acontece. Nada o toca no caminho.", "niveis": ["Sete metros.", "Nove metros e um corte cruzado.", "Vai e volta: dois cortes."]},
	"cheia": {"nome": "Cheia", "peso": "pesado", "arma": "travessia", "anim": "cheia_luta", "solta": 0.827, "fim": 1.40, "recarga": 15.0, "som": "travessia", "arquivo": "cheia",
		"texto": "Uma onda se levanta do nada, arrasta quem encontra e corta na saída.", "niveis": ["Uma onda da altura do peito.", "Uma onda da altura dele.", "Uma parede de água, larga como uma rua."]},
	"sino": {"nome": "Sino", "peso": "leve", "arma": "voz", "anim": "f_cajado", "solta": 0.31, "fim": 0.64, "recarga": 5.0, "som": "voz_grita", "arquivo": "sino",
		"texto": "Uma batida seca no ar. Corta o que eles estiverem fazendo.", "niveis": ["Um anel.", "Dois anéis, mais longe.", "Três anéis que deixam todos tontos."]},
	"voz": {"nome": "Grito", "peso": "pesado", "arma": "voz", "anim": "voz_luta", "solta": 0.759, "fim": 1.40, "recarga": 14.0, "som": "", "arquivo": "voz",
		"texto": "Um grito que empurra o ar em anéis e deixa todos tontos.", "niveis": ["Dez metros.", "Treze metros.", "Dezesseis metros, e a terra treme junto."]},
}
## Experiência para levar cada feitiço ao nível 2 e ao 3.
const PRECO_NIVEL := {"leve": [0, 120, 320], "pesado": [0, 180, 460]}
## O especial e as magias do gigante. Só existem com ele gigante, menos `mago`, que pede a barra cheia.
const GIGANTE := {
	"mago": {"nome": "Mago de Luz", "texto": "A luz toma o corpo do Lio e ele cresce até virar o mago gigante. Os golpes varrem o pátio inteiro, F chama a chuva de luz e X solta o clarão. O aro dourado enche lutando.",
		"cor": GiganteLuz.COR, "anim": "mago_luta", "solta": 0.933, "fim": 1.80, "recarga": 0.0, "som": "fogo_junta"},
	"chuva": {"nome": "Chuva de luz", "cor": GiganteLuz.COR, "anim": "conj_peso", "solta": 0.34, "fim": 1.10, "recarga": 1.6, "som": "selo"},
	"clarao": {"nome": "Clarão", "cor": GiganteLuz.COR, "anim": "finca", "solta": 0.65, "fim": 1.18, "recarga": 0.0, "som": "assobio_forte"},
}


## A conjuração nova da Chama ainda espera aprovação: só vale no Campo de prova, no lugar da Ruptura (G). A história segue com a antiga.
static var chama_nova := true


## Os dois feitiços da arma que está na mão: {"leve": ..., "pesado": ...}. Vazio se o cajado ainda não tem runa.
static func da_arma(arma: String) -> Dictionary:
	if arma == "maos":
		return MAOS
	var f: Dictionary = FICHAS.get(Progresso.poder, {})
	if chama_nova and Progresso.prova and Progresso.poder == "chama":
		f = f.duplicate()
		f.pesado = "chama"
	return f


static func cor(arma: String) -> Color:
	return da_arma(arma).get("cor", Color(0.62, 0.70, 0.85))
