## Fichas dos poderes do cajado. Para criar um: uma animação em blender/lio_combate.py, uma ficha aqui e um arquivo com
## `static func soltar(magia: MagicComponent) -> void`, chamado no instante `solta`. `prepara` (se houver) corre no começo.
class_name Poderes
extends RefCounted

## custo = concentração; postura e alcance = o que o poder aceso acrescenta aos golpes de cajado.
const FICHAS := {
	"chama": {"nome": "Chama", "de": "Carvalhal", "texto": "Uma esfera de fogo que explode e deixa o chão queimando. Os golpes põem fogo em quem apanha.",
		"cor": Color(1.0, 0.42, 0.10), "anim": "conj_chama", "solta": 0.59, "fim": 0.98, "custo": 30.0, "recarga": 1.2, "som": "fogo_junta", "postura": 1.0, "alcance": 0.15,
		"efeito": "res://scripts/magic/poder_chama.gd"},
	"peso": {"nome": "Peso", "de": "Moinho", "texto": "Tudo dentro do círculo perde o peso, sobe, e depois cai de uma vez. Os golpes desequilibram muito mais.",
		"cor": Color(0.22, 0.48, 1.0), "anim": "conj_peso", "solta": 0.30, "fim": 1.24, "custo": 45.0, "recarga": 2.0, "som": "peso_sobe", "postura": 1.6, "alcance": 0.0,
		"efeito": "res://scripts/magic/poder_peso.gd"},
	"travessia": {"nome": "Travessia", "de": "Vau", "texto": "Ele atravessa quem está na frente e só depois o corte acontece. Nada o toca no caminho. Os golpes chegam mais longe.",
		"cor": Color(0.16, 0.92, 0.84), "anim": "conj_travessia", "solta": 0.24, "fim": 0.70, "custo": 25.0, "recarga": 0.7, "som": "travessia", "postura": 0.9, "alcance": 0.6,
		"efeito": "res://scripts/magic/poder_travessia.gd"},
	"voz": {"nome": "Voz", "de": "Alta", "texto": "Um grito que empurra o ar em anéis e deixa todos tontos. Os golpes interrompem os poderes deles.",
		"cor": Color(1.0, 0.80, 0.42), "anim": "conj_voz", "solta": 0.58, "fim": 1.10, "custo": 35.0, "recarga": 1.6, "som": "", "postura": 1.3, "alcance": 0.0,
		"efeito": "res://scripts/magic/poder_voz.gd"},
}
## O especial e as magias do gigante. Não entram na roda dos poderes do cajado: `mago` pede a barra cheia, os outros dois só existem com ele gigante.
const GIGANTE := {
	"mago": {"nome": "Mago de Luz", "texto": "A luz toma o corpo do Lio e ele cresce até virar o mago gigante. Os golpes varrem o pátio inteiro, F chama a chuva de luz e X solta o clarão. O aro dourado enche lutando.",
		"cor": GiganteLuz.COR, "anim": "conj_voz", "solta": 0.58, "fim": 1.45, "custo": 0.0, "recarga": 0.0, "som": "fogo_junta"},
	"chuva": {"nome": "Chuva de luz", "cor": GiganteLuz.COR, "anim": "conj_peso", "solta": 0.34, "fim": 1.10, "custo": 0.0, "recarga": 1.6, "som": "selo"},
	"clarao": {"nome": "Clarão", "cor": GiganteLuz.COR, "anim": "finca", "solta": 0.65, "fim": 1.18, "custo": 0.0, "recarga": 0.0, "som": "assobio_forte"},
}
