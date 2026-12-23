class_name Regioes
## Geografia de Umbraval: onde fica cada região, fogueira e inimigo.

const LIMITE_MEDIO := 116.0
const REFUGIO := Vector2(0, 76)
const BOSQUE := Vector2(0, 24)
const LAGO := Vector2(-68, 20)
const CEMITERIO := Vector2(66, 12)
const CALDEIRA := Vector2(-58, -62)
const TRONO := Vector2(28, -82)

## forma = meia largura e meia profundidade; giro em radianos. As bordas ainda são
## quebradas por ruído, para nenhuma clareira virar um círculo.
const LISTA := [
	{"nome": "Refúgio das Brasas", "centro": REFUGIO, "raio": 20.0, "forma": Vector2(24, 17), "giro": 0.15, "mapa": Color("ffb27a")},
	{"nome": "Mata Ferrugem", "centro": BOSQUE, "raio": 24.0, "forma": Vector2(20, 28), "giro": -0.3, "mapa": Color("e08a4c")},
	{"nome": "Lago Sem Fundo", "centro": LAGO, "raio": 24.0, "forma": Vector2(20, 30), "giro": 0.35, "mapa": Color("6fb7ff")},
	{"nome": "Campo dos Esquecidos", "centro": CEMITERIO, "raio": 26.0, "forma": Vector2(22, 27), "giro": -0.1, "mapa": Color("c9c2e6")},
	{"nome": "Caldeira de Vorgath", "centro": CALDEIRA, "raio": 26.0, "forma": Vector2(29, 23), "giro": -0.5, "mapa": Color("ff7038")},
	{"nome": "Trono Partido", "centro": TRONO, "raio": 24.0, "forma": Vector2(21, 23), "giro": 0.0, "mapa": Color("ffd98a")},
]

const PORTAO := Vector2(28, -61)
const CAMINHOS := [
	[REFUGIO, Vector2(5, 60), Vector2(1, 46), Vector2(6, 35), BOSQUE],
	[BOSQUE, Vector2(-18, 31), Vector2(-34, 29), Vector2(-48, 24), LAGO],
	[BOSQUE, Vector2(17, 21), Vector2(33, 27), Vector2(48, 21), CEMITERIO],
	[LAGO, Vector2(-72, 2), Vector2(-80, -18), Vector2(-70, -38), CALDEIRA],
	[BOSQUE, Vector2(-8, 4), Vector2(-5, -20), Vector2(5, -38), Vector2(16, -52), PORTAO, TRONO],
	[CEMITERIO, Vector2(70, -14), Vector2(58, -34), Vector2(44, -50), PORTAO],
]

const FOGUEIRAS := [Vector2(1, 72), Vector2(-45, 28), Vector2(44, 25), Vector2(-71, -35), Vector2(13, -48)]

const INIMIGOS := [
	["lobo", Vector2(5, 41)], ["lobo", Vector2(-6, 33)], ["lobo", Vector2(11, 26)],
	["lobo", Vector2(-10, 17)], ["lobo", Vector2(3, 9)], ["lobo", Vector2(-25, 26)],
	["aranha", Vector2(14, 12)], ["aranha", Vector2(28, 28)], ["aranha", Vector2(-20, 14)],
	["lobo", Vector2(-54, 34)], ["lobo", Vector2(-54, 10)],
	["cervo", Vector2(-66, 4)],
	["esquecido", Vector2(54, 20)], ["esquecido", Vector2(58, 5)], ["esquecido", Vector2(73, 24)],
	["ladrao", Vector2(77, 8)], ["ladrao", Vector2(50, 12)], ["velador", Vector2(66, -1)],
	["ossario", Vector2(70, -8)],
	["golem", Vector2(-52, -46)], ["golem", Vector2(-74, -54)], ["golem", Vector2(-42, -66)],
	["vorgath", Vector2(-60, -72)],
	["esquecido", Vector2(-5, -20)], ["ladrao", Vector2(1, -32)], ["velador", Vector2(6, -40)],
	["ladrao", Vector2(58, -33)], ["esquecido", Vector2(50, -44)],
	["aldric", Vector2(28, -88)],
]

static var _ruido: FastNoiseLite


## Distância até a borda da região, dividida pelo tamanho dela: 0 no centro, 1 na borda.
static func dentro(regiao: Dictionary, ponto: Vector2) -> float:
	var forma: Vector2 = regiao.forma
	var d: Vector2 = (ponto - (regiao.centro as Vector2)).rotated(-float(regiao.giro)) / forma
	return d.length() + ruido().get_noise_2dv(ponto * 2.2) * 0.35


## Até onde dá para andar em cada direção: um contorno torto, com baías e pontas.
static func limite(ponto: Vector2) -> float:
	var d := ponto.normalized()
	return LIMITE_MEDIO + ruido().get_noise_2dv(d * 95.0 + Vector2(300, 0)) * 26.0 + ruido().get_noise_2dv(ponto * 1.6) * 7.0


static func ruido() -> FastNoiseLite:
	if _ruido == null:
		_ruido = FastNoiseLite.new()
		_ruido.seed = 77
		_ruido.frequency = 0.018
	return _ruido


static func mais_proxima(ponto: Vector2) -> Dictionary:
	var melhor := {}
	var menor := INF
	for regiao: Dictionary in LISTA:
		var d := dentro(regiao, ponto)
		if d < menor:
			menor = d
			melhor = regiao
	return melhor


static func distancia_do_caminho(ponto: Vector2) -> float:
	var menor := INF
	for caminho: Array in CAMINHOS:
		for i in caminho.size() - 1:
			var perto := Geometry2D.get_closest_point_to_segment(ponto, caminho[i], caminho[i + 1])
			menor = minf(menor, ponto.distance_squared_to(perto))
	return sqrt(menor)
