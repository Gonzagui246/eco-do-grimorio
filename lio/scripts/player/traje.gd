## O que o Lio veste e o que cada peça faz. As somas valem no jogo: quem calcula (combate, fôlego, visão das criaturas) pergunta aqui.
class_name Traje
extends RefCounted

## osso e altura = para onde a linha do caderno aponta; camera = [altura do olhar, distância, giro em graus]; da = o que muda, em vezes.
const PECAS := {
	"capuz": {"nome": "Capuz de lã escura", "texto": "Caído nos ombros ou na cabeça, quebra o contorno dele no escuro.", "concede": "As sombras o percebem 10% mais de perto.", "da": {"visto": 0.90}, "osso": "UpperChest", "desvio": Vector3(0.10, 0.20, 0.06), "camera": [1.45, 2.3, -20.0]},
	"cachecol": {"nome": "Cachecol cinza", "texto": "O ar gelado passa pela lã antes de chegar ao peito.", "concede": "O fôlego volta 10% mais depressa.", "da": {"folego_volta": 1.10}, "osso": "Neck", "desvio": Vector3(0, 0.0, 0.08), "camera": [1.52, 1.9, 10.0]},
	"tunica": {"nome": "Túnica de pano grosso", "texto": "Três camadas costuradas à mão, duras de tanto inverno.", "concede": "Cada golpe levado dói 5% menos.", "da": {"dano": 0.95}, "osso": "Chest", "desvio": Vector3(-0.08, 0.02, 0.12), "camera": [1.22, 2.5, 25.0]},
	"faixas": {"nome": "Faixas dos braços", "texto": "Linho enrolado do pulso ao cotovelo. Seguram o osso quando o soco pega torto.", "concede": "Os golpes das mãos desequilibram 8% mais.", "da": {"postura_maos": 1.08}, "osso": "LeftLowerArm", "desvio": Vector3.ZERO, "camera": [1.05, 2.0, 40.0]},
	"cinto": {"nome": "Cinto de corda e bolsas", "texto": "Voltas de corda, um nó que só ele sabe desfazer e lugar para o que se acha.", "concede": "Leva 5 ervas, 5 raízes e 2 poções.", "da": {}, "osso": "Hips", "desvio": Vector3(0.06, 0.06, 0.12), "camera": [0.98, 2.1, -15.0]},
	"botas": {"nome": "Botas de couro", "texto": "Já foram remendadas duas vezes. A sola ainda agarra na pedra molhada.", "concede": "A esquiva gasta 10% menos fôlego.", "da": {"esquiva": 0.90}, "osso": "LeftFoot", "desvio": Vector3(0, 0.10, 0.02), "camera": [0.35, 2.2, 30.0]},
}


## Quanto a roupa inteira multiplica `o_que` (1 = nada).
static func vezes(o_que: String) -> float:
	var v := 1.0
	for p: String in PECAS:
		v *= PECAS[p].da.get(o_que, 1.0)
	return v
