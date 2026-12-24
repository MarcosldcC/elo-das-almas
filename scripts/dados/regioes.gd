class_name Regioes
## Geografia de Umbraval: regiões, estradas, rios, fogueiras, lugares e inimigos.
##
## Cada região foi desenhada em coordenadas próprias. As constantes D_* levam essas
## coordenadas para o lugar dela no reino.

const LIMITE_UMBRAVAL := 2350.0
const REFUGIO := Vector2(0, 1900)
const BOSQUE := Vector2(60, 1250)
const LAGO := Vector2(-1250, 900)
const CEMITERIO := Vector2(1350, 700)
const CALDEIRA := Vector2(-1150, -950)
const TRONO := Vector2(350, -1900)
const D_REFUGIO := REFUGIO - Vector2(0, 76)
const D_BOSQUE := BOSQUE - Vector2(0, 24)
const D_LAGO := LAGO - Vector2(-68, 20)
const D_CEMITERIO := CEMITERIO - Vector2(66, 12)
const D_CALDEIRA := CALDEIRA - Vector2(-58, -62)
const D_TRONO := TRONO - Vector2(28, -82)

## forma = meia largura e meia profundidade; giro em radianos. As bordas ainda são
## quebradas por ruído, para nenhuma clareira virar um círculo. cota = altura do chão.
const _LISTA := [
	{"nome": "Refúgio das Brasas", "centro": REFUGIO, "raio": 20.0, "forma": Vector2(44, 37), "giro": 0.15, "cota": 9.0, "nivel": 1},
	{"nome": "Mata Ferrugem", "centro": BOSQUE, "raio": 24.0, "forma": Vector2(20, 28), "giro": -0.3, "cota": 12.0, "nivel": 3},
	{"nome": "Lago Sem Fundo", "centro": LAGO, "raio": 24.0, "forma": Vector2(20, 30), "giro": 0.35, "cota": 2.0, "nivel": 6},
	{"nome": "Campo dos Esquecidos", "centro": CEMITERIO, "raio": 26.0, "forma": Vector2(22, 27), "giro": -0.1, "cota": 13.0, "nivel": 8},
	{"nome": "Caldeira de Vorgath", "centro": CALDEIRA, "raio": 26.0, "forma": Vector2(29, 23), "giro": -0.5, "cota": 18.0, "nivel": 11},
	{"nome": "Trono Partido", "centro": TRONO, "raio": 24.0, "forma": Vector2(21, 23), "giro": 0.0, "cota": 27.0, "nivel": 15},
]

const PORTAO := D_TRONO + Vector2(28, -61)
const _CAMINHOS := [
	[REFUGIO, D_REFUGIO + Vector2(5, 60), D_REFUGIO + Vector2(1, 46), Vector2(60, 1800), Vector2(170, 1700), Vector2(40, 1590), Vector2(-90, 1500), Vector2(50, 1390), Vector2(90, 1310), BOSQUE],
	[BOSQUE, Vector2(-110, 1290), Vector2(-280, 1190), Vector2(-460, 1280), Vector2(-680, 1170), Vector2(-880, 1080), Vector2(-1060, 1000), Vector2(-1170, 935), D_LAGO + Vector2(-48, 24), LAGO],
	[BOSQUE, Vector2(240, 1190), Vector2(420, 1260), Vector2(640, 1120), Vector2(830, 1040), Vector2(1010, 890), Vector2(1190, 790), D_CEMITERIO + Vector2(48, 21), CEMITERIO],
	[LAGO, D_LAGO + Vector2(-62, -6), D_LAGO + Vector2(-58, -40), Vector2(-1250, 780), Vector2(-1264, 680), Vector2(-1300, 590), Vector2(-1470, 430), Vector2(-1390, 180), Vector2(-1560, -60), Vector2(-1480, -330), Vector2(-1290, -520),
		Vector2(-1190, -720), D_CALDEIRA + Vector2(-70, -38), CALDEIRA],
	[BOSQUE, D_BOSQUE + Vector2(-8, 4), Vector2(-60, 1110), Vector2(-200, 980), Vector2(-60, 830), Vector2(110, 740), Vector2(20, 590), Vector2(60, 445), Vector2(60, 355), Vector2(100, 270), Vector2(190, 190), Vector2(60, 20),
		Vector2(-170, -90), Vector2(-120, -290), Vector2(80, -390), Vector2(230, -540), Vector2(80, -700), Vector2(200, -880), Vector2(440, -990), Vector2(480, -1180), Vector2(270, -1290), Vector2(180, -1470),
		Vector2(330, -1590), Vector2(260, -1740), D_TRONO + Vector2(5, -38), D_TRONO + Vector2(16, -52), PORTAO, TRONO],
	[CEMITERIO, D_CEMITERIO + Vector2(70, -14), D_CEMITERIO + Vector2(58, -34), Vector2(1300, 540), Vector2(1430, 370), Vector2(1410, 150), Vector2(1400, 45), Vector2(1400, -45), Vector2(1380, -200), Vector2(1270, -370), Vector2(1420, -590), Vector2(1240, -790),
		Vector2(1010, -930), Vector2(830, -1130), Vector2(880, -1370), Vector2(680, -1550), Vector2(520, -1720), D_TRONO + Vector2(44, -50), PORTAO],
	[REFUGIO, Vector2(-40, 1893), Vector2(-90, 1874), Vector2(-150, 1880)],
	[CALDEIRA, Vector2(-960, -1010), Vector2(-720, -900), Vector2(-470, -1010), Vector2(-240, -880), Vector2(-60, -800), Vector2(80, -700)],
]

## Água: tudo fica no mesmo nível (altura zero) e o relevo desce até ela.
const _LAGOS := [{"centro": D_LAGO + Vector2(-224, 40), "forma": Vector2(150, 190)}, {"centro": Vector2(620, 520), "forma": Vector2(110, 80)}, {"centro": Vector2(-560, -330), "forma": Vector2(120, 90)}]
const LARGURA_RIO := 15.0
const _RIOS := [
	[Vector2(-1380, 775), Vector2(-1257, 730), Vector2(-1050, 700), Vector2(-720, 640), Vector2(-420, 460), Vector2(-180, 410), Vector2(60, 400), Vector2(330, 420), Vector2(620, 510), Vector2(880, 330), Vector2(1130, 60), Vector2(1400, 0),
		Vector2(1720, -20), Vector2(2050, -170), Vector2(2600, -260)],
	[Vector2(-1560, 980), Vector2(-1760, 1250), Vector2(-2050, 1420), Vector2(-2600, 1650)],
	[Vector2(-560, -330), Vector2(-420, -60), Vector2(-470, 180), Vector2(-420, 460)],
]
## Pontes: meio e direção da estrada.
const _PONTES := [[Vector2(60, 400), PI * 0.5], [Vector2(1400, 0), PI * 0.5], [Vector2(-1257, 730), 1.7099]]

## As cinco primeiras não podem mudar de ordem: a gravação guarda o número da fogueira.
const _FOGUEIRAS := [D_REFUGIO + Vector2(1, 72), D_LAGO + Vector2(-45, 28), D_CEMITERIO + Vector2(44, 25), D_CALDEIRA + Vector2(-71, -35), D_TRONO + Vector2(13, -48),
	D_BOSQUE + Vector2(6, 30), Vector2(-670, 1182), Vector2(650, 1128), Vector2(72, 300), Vector2(-108, -296), Vector2(208, -870), Vector2(282, -1282), Vector2(1416, 352),
	Vector2(1408, -580), Vector2(842, -1138), Vector2(-1460, 440), Vector2(-1468, -326), Vector2(-478, -1000)]

## Presença fixa nas regiões. O resto do reino é povoado por povoar_estradas() e pelos lugares.
const _INIMIGOS := [
	["lobo", D_BOSQUE + Vector2(5, 41)], ["lobo", D_BOSQUE + Vector2(-6, 33)], ["lobo", D_BOSQUE + Vector2(11, 26)],
	["lobo", D_BOSQUE + Vector2(-10, 17)], ["lobo", D_BOSQUE + Vector2(3, 9)], ["lobo", D_BOSQUE + Vector2(-25, 26)],
	["aranha", D_BOSQUE + Vector2(14, 12)], ["aranha", D_BOSQUE + Vector2(28, 28)], ["aranha", D_BOSQUE + Vector2(-20, 14)],
	["lobo", D_LAGO + Vector2(-54, 34)], ["lobo", D_LAGO + Vector2(-54, 10)],
	["cervo", D_LAGO + Vector2(-62, 2)],
	["esquecido", D_CEMITERIO + Vector2(54, 20)], ["esquecido", D_CEMITERIO + Vector2(58, 5)], ["esquecido", D_CEMITERIO + Vector2(73, 24)],
	["ladrao", D_CEMITERIO + Vector2(77, 8)], ["ladrao", D_CEMITERIO + Vector2(50, 12)], ["velador", D_CEMITERIO + Vector2(66, -1)],
	["ossario", D_CEMITERIO + Vector2(70, -8)],
	["golem", D_CALDEIRA + Vector2(-52, -46)], ["golem", D_CALDEIRA + Vector2(-74, -54)], ["golem", D_CALDEIRA + Vector2(-42, -66)],
	["vorgath", D_CALDEIRA + Vector2(-60, -72)],
	["esquecido", D_TRONO + Vector2(-5, -20)], ["ladrao", D_TRONO + Vector2(1, -32)], ["velador", D_TRONO + Vector2(6, -40)],
	["ladrao", D_TRONO + Vector2(58, -33)], ["esquecido", D_TRONO + Vector2(50, -44)],
	["aldric", D_TRONO + Vector2(28, -88)],
]
## Quem vive perto de cada região, na ordem de LISTA.
const _FAUNA := [["lobo"], ["lobo", "lobo", "aranha"], ["lobo", "aranha", "ladrao"], ["esquecido", "esquecido", "ladrao", "velador"], ["golem", "esquecido", "golem"], ["ladrao", "velador", "esquecido", "golem"]]

## Geografia do reino em que se está. usar() troca tudo de uma vez.
static var reino := 0
static var LIMITE_MEDIO := LIMITE_UMBRAVAL
static var LISTA: Array = _LISTA
static var CAMINHOS: Array = _CAMINHOS
static var LAGOS: Array = _LAGOS
static var RIOS: Array = _RIOS
static var PONTES: Array = _PONTES
static var FOGUEIRAS: Array = _FOGUEIRAS
static var INIMIGOS: Array = _INIMIGOS
static var FAUNA: Array = _FAUNA
static var _ruido: FastNoiseLite
static var _vulto: FastNoiseLite ## só morros largos, sem aspereza
static var _estradas := []


## Só pode ser chamado com o mundo antigo já desmontado: outras threads leem estes dados.
static func usar(novo: int) -> void:
	reino = novo
	_estradas = []
	_ruido = null
	if novo == 0:
		LIMITE_MEDIO = LIMITE_UMBRAVAL
		LISTA = _LISTA
		CAMINHOS = _CAMINHOS
		LAGOS = _LAGOS
		RIOS = _RIOS
		PONTES = _PONTES
		FOGUEIRAS = _FOGUEIRAS
		INIMIGOS = _INIMIGOS
		FAUNA = _FAUNA
		return
	var g := Reinos.geografia(novo)
	LIMITE_MEDIO = Reinos.RAIO
	LISTA = g.regioes
	CAMINHOS = g.caminhos
	LAGOS = g.lagos
	RIOS = []
	PONTES = []
	FOGUEIRAS = g.fogueiras
	INIMIGOS = g.inimigos
	FAUNA = g.fauna


## Onde fica a chegada do reino.
static func chegada() -> Vector2:
	return LISTA[0].centro


## Distância até a borda da região, dividida pelo tamanho dela: 0 no centro, 1 na borda.
static func dentro(regiao: Dictionary, ponto: Vector2) -> float:
	var forma: Vector2 = regiao.forma
	var d: Vector2 = (ponto - (regiao.centro as Vector2)).rotated(-float(regiao.giro)) / forma
	return d.length() + ruido().get_noise_2dv(ponto * 2.2) * 0.35


## Até onde dá para andar em cada direção: um contorno torto, com baías e pontas.
static func limite(ponto: Vector2) -> float:
	var d := ponto.normalized()
	return LIMITE_MEDIO + ruido().get_noise_2dv(d * 95.0 + Vector2(300, 0)) * LIMITE_MEDIO * 0.094 + ruido().get_noise_2dv(ponto * 0.3) * 40.0


static func ruido() -> FastNoiseLite:
	if _ruido == null:
		_ruido = FastNoiseLite.new()
		_ruido.seed = 77 + reino * 31
		_ruido.frequency = 0.018
		_vulto = FastNoiseLite.new()
		_vulto.seed = 1207 + reino * 17
		_vulto.frequency = 0.0021
		_vulto.fractal_octaves = 3
		_vulto.fractal_gain = 0.38
	return _ruido


## Os caminhos com as curvas arredondadas, em trechos curtos.
static func estradas() -> Array:
	if _estradas.is_empty():
		for caminho: Array in CAMINHOS:
			_estradas.append(_curvar(caminho))
	return _estradas


static func _curvar(caminho: Array) -> Array:
	const PARTES := 5
	var linha := []
	for i in caminho.size() - 1:
		var a: Vector2 = caminho[i]
		var b: Vector2 = caminho[i + 1]
		var antes: Vector2 = caminho[maxi(i - 1, 0)]
		var depois: Vector2 = caminho[mini(i + 2, caminho.size() - 1)]
		var curto := a.distance_to(b) < 30.0
		linha.append(a)
		if curto:
			continue
		for k in range(1, PARTES):
			linha.append(a.cubic_interpolate_in_time(b, antes, depois, float(k) / PARTES, a.distance_to(b), -maxf(antes.distance_to(a), 1.0), a.distance_to(b) + maxf(b.distance_to(depois), 1.0)))
	linha.append(caminho[-1])
	return linha


static func indice_mais_proximo(ponto: Vector2) -> int:
	var melhor := 0
	for i in LISTA.size():
		if ponto.distance_squared_to(LISTA[i].centro) < ponto.distance_squared_to(LISTA[melhor].centro):
			melhor = i
	return melhor


static func mais_proxima(ponto: Vector2) -> Dictionary:
	return LISTA[indice_mais_proximo(ponto)]


## Nível dos inimigos de um ponto: mistura o nível das regiões pela distância até elas.
static func nivel_em(ponto: Vector2) -> int:
	var soma := 0.0
	var pesos := 0.0
	for regiao: Dictionary in LISTA:
		var peso := 1.0 / maxf(ponto.distance_squared_to(regiao.centro), 100.0)
		soma += float(regiao.nivel) * peso
		pesos += peso
	return maxi(roundi(soma / pesos), 1)


## Grupos de inimigos ao longo das estradas. Mesma semente, mesmo reino para todos.
static func povoar_estradas() -> Array:
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 4111 + reino
	var fichas := []
	for caminho: Array in estradas():
		var falta := 90.0
		for i in caminho.size() - 1:
			var a: Vector2 = caminho[i]
			var b: Vector2 = caminho[i + 1]
			var andado := 0.0
			while a.distance_to(b) - andado > falta:
				andado += falta
				falta = sorte.randf_range(70.0, 130.0)
				var lado := (b - a).normalized().orthogonal() * (1.0 if sorte.randf() < 0.5 else -1.0)
				var p := a.move_toward(b, andado) + lado * sorte.randf_range(14.0, 55.0)
				if perto_de_lugar_calmo(p) or Terreno.margem(p) < 6.0:
					continue
				var tipos: Array = FAUNA[indice_mais_proximo(p)]
				var tipo: String = tipos[sorte.randi() % tipos.size()]
				var quantos := 1 if Criaturas.DADOS[tipo].get("solitario", false) else sorte.randi_range(1, 3)
				for k in quantos:
					fichas.append([tipo, p + Vector2.from_angle(sorte.randf() * TAU) * sorte.randf_range(1.5, 6.0), nivel_em(p) + sorte.randi_range(-1, 1)])
			falta -= a.distance_to(b) - andado
	return fichas


## Refúgio, regiões e fogueiras não recebem inimigos sorteados.
static func perto_de_lugar_calmo(p: Vector2) -> bool:
	for regiao: Dictionary in LISTA:
		if p.distance_to(regiao.centro) < (110.0 if regiao == LISTA[0] else 45.0):
			return true
	return FOGUEIRAS.any(func(f: Vector2) -> bool: return f.distance_to(p) < 24.0)
