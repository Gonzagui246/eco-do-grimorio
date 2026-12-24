## As magias das duas armas. Um botão só, o Feitiço (F): o cajado conjura pela runa acesa nele; de mãos livres, quem conjura é o corpo.
## `feitico` é o que o botão solta; `sopro` é a magia menor, que só sai dentro dos combos (Golpes.MAGIA).
## O tamanho e o desenho de todas vêm do nível da arma (Progresso.nivel_da), que também abre os combos.
## Para criar um: uma animação, uma ficha aqui e um arquivo em scripts/magic/feiticos/ com `static func soltar(m: MagicComponent, nivel: int) -> void`,
## chamado no instante `solta`. Se houver `static func juntar(m, nivel)`, ela corre no começo do gesto.
class_name Poderes
extends RefCounted

## Runas do cajado. postura e alcance = o que a runa acesa acrescenta aos golpes de cajado.
const FICHAS := {
	"chama": {"nome": "Chama", "de": "Carvalhal", "texto": "Fogo de forja. Os golpes põem fogo em quem apanha.", "cor": Color(1.0, 0.42, 0.10), "postura": 1.0, "alcance": 0.15, "feitico": "ruptura", "sopro": "meia_lua"},
	"peso": {"nome": "Peso", "de": "Moinho", "texto": "O chão puxa ou larga quando o Lio quer. Os golpes desequilibram muito mais.", "cor": Color(0.22, 0.48, 1.0), "postura": 1.6, "alcance": 0.0, "feitico": "peso", "sopro": "mao_pesada"},
	"travessia": {"nome": "Travessia", "de": "Vau", "texto": "A água passa por dentro das coisas. Os golpes chegam mais longe.", "cor": Color(0.16, 0.92, 0.84), "postura": 0.9, "alcance": 0.6, "feitico": "cheia", "sopro": ""},
	"voz": {"nome": "Voz", "de": "Alta", "texto": "Um som que empurra o ar. Os golpes interrompem os poderes deles.", "cor": Color(1.0, 0.80, 0.42), "postura": 1.3, "alcance": 0.0, "feitico": "voz", "sopro": "sino"},
}
const MAOS := {"nome": "Mãos", "cor": Color(1.0, 0.56, 0.16), "feitico": "explosao", "sopro": "rajada"}
## recarga em segundos; solta e fim em segundos do gesto. texto = o que faz; niveis = o que muda em cada nível.
const FEITICOS := {
	"rajada": {"nome": "Rajada", "arma": "maos", "anim": "f_rajada", "solta": 0.26, "fim": 0.60, "recarga": 5.0, "som": "fogo_junta", "arquivo": "rajada",
		"texto": "Um sopro curto que sai das palmas e abre a guarda de quem estiver na frente.", "niveis": ["Um sopro.", "Dois sopros seguidos, mais longe.", "Três sopros em leque que racham o chão."]},
	"explosao": {"nome": "Explosão", "arma": "maos", "anim": "f_explosao", "solta": 0.58, "fim": 1.08, "recarga": 7.0, "som": "fogo_junta", "arquivo": "explosao",
		"texto": "Ele junta tudo no peito e abre os braços. Quem estiver em volta voa.", "niveis": ["Uma onda em volta do corpo.", "Duas ondas, a segunda bem maior.", "Três ondas e uma coluna que se vê de longe."]},
	"meia_lua": {"nome": "Meia-lua de brasa", "arma": "chama", "anim": "f_cajado", "solta": 0.31, "fim": 0.64, "recarga": 5.0, "som": "assobio_forte", "arquivo": "meia_lua",
		"texto": "Uma lâmina de fogo que sai do cajado e corre pelo chão, queimando o mato.", "niveis": ["Uma lâmina.", "Duas lâminas cruzadas.", "Três lâminas em leque, altas como um homem."]},
	"chama": {"nome": "Chama", "arma": "chama", "anim": "chama_luta", "solta": 1.007, "fim": 1.62, "recarga": 9.0, "som": "fogo_junta", "arquivo": "chama",
		"texto": "O fogo nasce na palma, as letras se abrem em volta dele e a mão empurra tudo para a frente.", "niveis": ["Uma bola de fogo que estoura.", "Maior.", "Maior ainda."]},
	"ruptura": {"nome": "Ruptura", "arma": "chama", "anim": "conj_chama", "solta": 0.59, "fim": 0.98, "recarga": 9.0, "som": "fogo_junta", "arquivo": "ruptura",
		"texto": "O chão se abre em fila até o alvo e estoura debaixo dele.", "niveis": ["Uma fenda.", "Uma fenda mais longa, com um estouro maior.", "Três fendas e uma fogueira no fim."]},
	"mao_pesada": {"nome": "Mão pesada", "arma": "peso", "anim": "f_cajado", "solta": 0.31, "fim": 0.64, "recarga": 5.5, "som": "peso_sobe", "arquivo": "mao_pesada",
		"texto": "O ar desaba em cima do alvo e o prende no chão.", "niveis": ["Sobre um inimigo.", "Mais larga: pega quem está ao lado.", "Cai duas vezes e abre um buraco."]},
	"peso": {"nome": "Queda", "arma": "peso", "anim": "peso_luta", "solta": 0.24, "fim": 1.72, "recarga": 11.0, "som": "peso_sobe", "arquivo": "peso",
		"texto": "Tudo dentro do círculo perde o peso, sobe, e depois cai de uma vez.", "niveis": ["Um círculo de quatro metros.", "Cinco metros e pedras maiores.", "Sete metros. Nem as pedras do chão ficam."]},
	"travessia": {"nome": "Travessia", "arma": "travessia", "anim": "conj_travessia", "solta": 0.24, "fim": 0.70, "recarga": 4.5, "som": "travessia", "arquivo": "travessia",
		"texto": "Ele atravessa quem está na frente e só depois o corte acontece. Nada o toca no caminho.", "niveis": ["Sete metros.", "Nove metros e um corte cruzado.", "Vai e volta: dois cortes."]},
	"cheia": {"nome": "Cheia", "arma": "travessia", "anim": "cheia_luta", "solta": 0.827, "fim": 1.40, "recarga": 10.0, "som": "travessia", "arquivo": "cheia",
		"texto": "Uma onda se levanta do nada, arrasta quem encontra e corta na saída.", "niveis": ["Uma onda da altura do peito.", "Uma onda da altura dele.", "Uma parede de água, larga como uma rua."]},
	"sino": {"nome": "Sino", "arma": "voz", "anim": "f_cajado", "solta": 0.31, "fim": 0.64, "recarga": 5.0, "som": "voz_grita", "arquivo": "sino",
		"texto": "Uma batida seca no ar. Corta o que eles estiverem fazendo.", "niveis": ["Um anel.", "Dois anéis, mais longe.", "Três anéis que deixam todos tontos."]},
	"voz": {"nome": "Grito", "arma": "voz", "anim": "voz_luta", "solta": 0.759, "fim": 1.40, "recarga": 10.0, "som": "", "arquivo": "voz",
		"texto": "Um grito que empurra o ar em anéis e deixa todos tontos.", "niveis": ["Dez metros.", "Treze metros.", "Dezesseis metros, e a terra treme junto."]},
}
## Experiência para levar cada um ao nível 2 e ao 3.
const PRECO := {"cajado": [0, 300, 900, 0], "maos": [0, 300, 900, 0], "mago": [0, 600, 1500, 0]}
## Cinza de sombra que o mercador pede para fortalecer uma runa: mais dano e menos espera.
const PRECO_RUNA := [0, 25, 70, 0]
const FORCA_DA_RUNA := [1.0, 1.25, 1.5]
const ESPERA_DA_RUNA := [1.0, 0.85, 0.70]

## O que muda no Mago de Luz a cada nível: [em volta dele, o Juízo do céu].
const MAGO := [
	["Manto de luz, cajado de estrela e duas asas que mal se veem.", "Um raio desce do céu sobre o inimigo e fere quem está perto."],
	["Asas de ouro, coroa de pontas e quatro selos em volta dele.", "Depois do raio, nove lanças de luz caem ao redor."],
	["Seis asas e rodas de escrita cheias de olhos. Amarelo como o sol.", "O céu gira e se abre: um raio largo como uma casa e lanças por toda parte."],
]
const MAGO_NOMES := ["Despertar da Luz", "Ressonância Divina", "Julgamento Celestial"]
## O especial e as magias do gigante. Só existem com ele gigante, menos `mago`, que pede a barra cheia.
const GIGANTE := {
	"mago": {"nome": "Mago de Luz", "texto": "A luz toma o corpo do Lio e ele cresce até o dobro das sombras. Os golpes varrem o pátio, F chama o Juízo do céu e X solta o clarão. O aro dourado enche lutando.",
		"cor": GiganteLuz.COR, "anim": "mago_luta", "solta": 0.933, "fim": 1.80, "recarga": 0.0, "som": "fogo_junta"},
	"juizo": {"nome": "Juízo do céu", "cor": GiganteLuz.COR, "anim": "conj_peso", "solta": 0.34, "fim": 1.10, "recarga": 3.2, "som": "selo"},
	"clarao": {"nome": "Clarão", "cor": GiganteLuz.COR, "anim": "finca", "solta": 0.65, "fim": 1.18, "recarga": 0.0, "som": "assobio_forte"},
}


## A conjuração nova da Chama ainda espera aprovação: só vale no Campo de prova, no lugar da Ruptura. A história segue com a antiga.
static var chama_nova := true


## A magia da arma que está na mão: {"feitico": ..., "sopro": ...}. Vazio se o cajado ainda não tem runa.
static func da_arma(arma: String) -> Dictionary:
	if arma == "maos":
		return MAOS
	var f: Dictionary = FICHAS.get(Progresso.poder, {})
	if chama_nova and Progresso.prova and Progresso.poder == "chama":
		f = f.duplicate()
		f.feitico = "chama"
	return f


static func cor(arma: String) -> Color:
	return da_arma(arma).get("cor", Color(0.62, 0.70, 0.85))
