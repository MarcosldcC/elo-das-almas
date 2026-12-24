class_name Terreno
## Forma do chão de Umbraval, calculada por fórmula em qualquer ponto.
##
## Tudo aqui é estático e só lê dados prontos: pode ser chamado de outras threads
## depois de preparar().

const NIVEL_AGUA := 0.0
const NIVEL_LAVA := -0.75 ## em relação à cota da Caldeira
const FUNDO_ONDE_NADA := -1.15
const CASA := 64.0 ## lado do índice que acha a estrada e o rio mais próximos
const LONGE := 1000.0
## Covas de lava: centro, forma, giro, profundidade.
const BACIAS := [
	{"centro": Regioes.D_CALDEIRA + Vector2(-76, -72), "forma": Vector2(6, 9), "giro": 0.7, "fundo": 3.0},
	{"centro": Regioes.D_CALDEIRA + Vector2(-43, -54), "forma": Vector2(8, 4), "giro": 0.5, "fundo": 2.6},
	{"centro": Regioes.D_CALDEIRA + Vector2(-56, -86), "forma": Vector2(11, 5), "giro": -0.2, "fundo": 3.0},
]

static var _estradas := {}
static var _rios := {}
static var _lugares := {} ## casa -> [[centro, cota, raio]]
static var _pronto := -1 ## reino já indexado
static var _tipo := "umbraval"
static var _base := 20.0
static var _amplitude := 62.0
static var _miudo := 7.0
static var _agua := "agua" ## agua, gelo, lodo, lava, nuvem ou vazio
static var _basalto := 0.0


static func preparar() -> void:
	if _pronto == Regioes.reino:
		return
	_pronto = Regioes.reino
	_lugares = {}
	_tipo = "umbraval"
	_base = 20.0
	_amplitude = 62.0
	_miudo = 7.0
	_agua = "agua"
	_basalto = 0.0
	if Regioes.reino > 0:
		var f: Dictionary = Reinos.FICHAS[Regioes.reino]
		_tipo = f.relevo.tipo
		_base = f.relevo.base
		_amplitude = f.relevo.amplitude
		_miudo = f.relevo.miudo
		_agua = f.agua.modo
		_basalto = f.chao.get("basalto", 0.0)
	Regioes.ruido()
	_estradas = _indexar(Regioes.estradas(), 70.0)
	_rios = _indexar(Regioes.RIOS, 130.0)


## Aplaina o chão em volta de uma construção.
static func aplainar(centro: Vector2, raio: float) -> void:
	var ficha := [centro, altura(centro), raio]
	var casa := Vector2i((centro / CASA).floor())
	for x in range(-1, 2):
		for y in range(-1, 2):
			var c := casa + Vector2i(x, y)
			if not _lugares.has(c):
				_lugares[c] = []
			_lugares[c].append(ficha)


## Altura do chão em qualquer ponto do plano XZ.
static func altura(p: Vector2) -> float:
	var r := Regioes._ruido
	var h := _base + Regioes._vulto.get_noise_2dv(p) * _amplitude
	if _tipo == "dunas":
		# Cristas compridas, todas viradas para o mesmo vento.
		var crista := 1.0 - absf(r.get_noise_2d(p.x * 0.16 + p.y * 0.05, p.y * 0.42)) * 2.6
		h += crista * crista * 11.0
	elif _tipo == "platos":
		var degrau := h / 13.0
		h = (floorf(degrau) + smoothstep(0.62, 0.98, degrau - floorf(degrau))) * 13.0
	if h < 6.0:
		h = 6.0 - (6.0 - h) * 0.25
	var estrada := distancia_da_estrada(p)
	var miudo := r.get_noise_2dv(p) * _miudo + r.get_noise_2dv(p * 3.3) * 1.5
	miudo *= smoothstep(2.5, 24.0, estrada) * 0.92 + 0.08
	if _tipo == "platos" and estrada < 60.0:
		# A estrada sobe os degraus em rampa.
		h = lerpf(_base + Regioes._vulto.get_noise_2dv(p) * _amplitude, h, smoothstep(8.0, 60.0, estrada))
	for i in Regioes.LISTA.size():
		var regiao: Dictionary = Regioes.LISTA[i]
		var d := p.distance_to(regiao.centro)
		if d > 260.0:
			continue
		h = lerpf(float(regiao.cota), h, smoothstep(45.0, 260.0, d))
		if d < 70.0 and (i != 1 or Regioes.reino > 0):
			miudo *= smoothstep(0.8, 1.6, Regioes.dentro(regiao, p)) * 0.93 + 0.07
	h += miudo
	if h < 2.8:
		h = maxf(2.8 - (2.8 - h) * 0.12, 1.3) # água só onde há rio ou lago desenhado
	if Regioes.reino == 0 and p.distance_to(Regioes.CALDEIRA) < 70.0:
		for bacia: Dictionary in BACIAS:
			h -= float(bacia.fundo) * (1.0 - smoothstep(0.35, 1.1, na_bacia(bacia, p)))
	var m := margem(p)
	if m < 95.0:
		var leito := maxf(m * 0.28, -5.0) if m < 0.0 else minf(m * 0.3, 2.4)
		if _agua == "lodo":
			leito = maxf(leito, -0.75) # dá para atravessar a pé
		h = lerpf(leito, h, smoothstep(12.0, 95.0, m))
	for lugar: Array in _lugares.get(Vector2i((p / CASA).floor()), []):
		var d := p.distance_to(lugar[0])
		h = lerpf(lugar[1], h, smoothstep(float(lugar[2]), float(lugar[2]) * 2.0, d))
	if _tipo == "ilhas":
		return _ilhas(p, h, estrada)
	var fora := p.length() - Regioes.LIMITE_MEDIO + 300.0
	if fora > 0.0:
		fora = p.length() - Regioes.limite(p)
		if fora > -15.0:
			var crista := 1.0 - absf(r.get_noise_2dv(p * 0.25 + Vector2(90, 0))) * 1.7
			h += smoothstep(-15.0, 330.0, fora) * (150.0 + crista * 170.0)
	return h + r.get_noise_2dv(p * 9.0) * 0.14


## Reino dos Céus: só existe chão nas ilhas e nas passarelas de pedra entre elas.
static func _ilhas(p: Vector2, h: float, estrada: float) -> float:
	var r := Regioes._ruido
	var dentro := 9.0 - estrada + r.get_noise_2dv(p * 1.2) * 5.0
	for regiao: Dictionary in Regioes.LISTA:
		dentro = maxf(dentro, 78.0 - p.distance_to(regiao.centro) + r.get_noise_2dv(p * 0.5) * 34.0)
	for lugar: Array in _lugares.get(Vector2i((p / CASA).floor()), []):
		dentro = maxf(dentro, float(lugar[2]) + 9.0 - p.distance_to(lugar[0]) + r.get_noise_2dv(p) * 7.0)
	if p.length() < Regioes.LIMITE_MEDIO:
		dentro = maxf(dentro, (r.get_noise_2dv(p * 0.17 + Vector2(700, 40)) - 0.1) * 160.0)
	return h - smoothstep(4.0, -9.0, dentro) * 130.0 + r.get_noise_2dv(p * 9.0) * 0.14


## Verdadeiro onde o Reino dos Céus não tem chão.
static func no_vazio(altura_dos_pes: float) -> bool:
	return _tipo == "ilhas" and altura_dos_pes < _base - 62.0


## Metros até a água mais próxima; negativo dentro dela.
static func margem(p: Vector2) -> float:
	var menor := _distancia(_rios, p, LONGE) - Regioes.LARGURA_RIO
	for lago: Dictionary in Regioes.LAGOS:
		var forma: Vector2 = lago.forma
		var d: Vector2 = p - lago.centro
		var menor_lado := minf(forma.x, forma.y)
		if d.length() < maxf(forma.x, forma.y) * (1.0 + 130.0 / menor_lado):
			# Baías e pontas: nenhum lago é um círculo.
			var torto := Regioes._ruido.get_noise_2dv(lago.centro + d * 0.45) * 0.55 if d.x < 0.0 or Regioes.reino > 0 or lago != Regioes.LAGOS[0] else 0.0
			menor = minf(menor, ((d / forma).length() - 1.0 + torto) * minf(forma.x, forma.y))
	return menor if menor > 160.0 else menor + Regioes._ruido.get_noise_2dv(p * 1.3) * 7.0


## Verdadeiro onde a água cobre uma pessoa e só dá para passar nadando.
static func fundo_demais(p: Vector2) -> bool:
	return _agua == "agua" and margem(p) < 0.0 and altura(p) < FUNDO_ONDE_NADA


static func na_bacia(bacia: Dictionary, p: Vector2) -> float:
	return ((p - bacia.centro).rotated(-float(bacia.giro)) / (bacia.forma as Vector2)).length() + Regioes._ruido.get_noise_2dv(p * 3.0) * 0.45


static func na_lava(p: Vector2, folga := 1.15) -> bool:
	if Regioes.reino > 0:
		return _agua == "lava" and margem(p) < 1.5
	if p.distance_to(Regioes.CALDEIRA) > 70.0:
		return false
	return BACIAS.any(func(b: Dictionary) -> bool: return na_bacia(b, p) < folga)


## Exata até 70 metros; além disso devolve LONGE.
static func distancia_da_estrada(p: Vector2) -> float:
	return _distancia(_estradas, p, LONGE)


## Pesos do terreno: r = trilha, g = basalto, b = lama, a = piso de pedra.
static func superficie(p: Vector2) -> Color:
	var trilha := 1.0 - smoothstep(1.4, 4.0, distancia_da_estrada(p))
	if p.distance_to(Regioes.LISTA[0].centro) < 60.0:
		trilha = maxf(trilha, (1.0 - smoothstep(0.35, 0.95, Regioes.dentro(Regioes.LISTA[0], p))) * 0.8)
	var basalto := 0.0
	var ate := p.distance_to(Regioes.CALDEIRA)
	if _basalto > 0.0:
		basalto = smoothstep(0.3 - _basalto * 0.5, 0.45 - _basalto * 0.4, Regioes._ruido.get_noise_2dv(p * 0.5)) * 0.9 * smoothstep(3.0, 14.0, distancia_da_estrada(p))
	if Regioes.reino == 0 and ate < 420.0:
		basalto = 1.0 - smoothstep(0.85, 1.45, Regioes.dentro(Regioes.LISTA[4], p))
		basalto = maxf(basalto, smoothstep(0.05, 0.3, Regioes._ruido.get_noise_2dv(p * 0.7)) * (1.0 - smoothstep(180.0, 420.0, ate)) * 0.72)
	var lama := 1.0 - smoothstep(2.0, 11.0, margem(p))
	var piso := 0.0
	if Regioes.reino > 0:
		for regiao: Dictionary in Regioes.LISTA:
			if regiao.papel in ["arena", "masmorra"] and p.distance_to(regiao.centro) < 40.0:
				piso = maxf(piso, 1.0 - smoothstep(15.0, 21.0, p.distance_to(regiao.centro)))
		return Color(trilha * (1.0 - basalto * 0.7), basalto, lama if _agua in ["agua", "lodo"] else 0.0, piso)
	var d := (p - Regioes.TRONO).abs()
	piso = 1.0 - smoothstep(0.85, 1.12, maxf(d.x / 18.0, d.y / 20.0))
	return Color(trilha * (1.0 - basalto * 0.7), basalto, lama, piso)


## 1 na terra seca dos mortos, 0 fora dela.
static func terra_morta(p: Vector2) -> float:
	if Regioes.reino > 0:
		return 0.0
	return 1.0 - smoothstep(60.0, 330.0, p.distance_to(Regioes.CEMITERIO) + Regioes._ruido.get_noise_2dv(p * 0.8) * 120.0)


static func _distancia(indice: Dictionary, p: Vector2, longe: float) -> float:
	var trechos: PackedVector2Array = indice.get(Vector2i((p / CASA).floor()), PackedVector2Array())
	var menor := longe * longe
	for i in range(0, trechos.size(), 2):
		var a := trechos[i]
		var ab := trechos[i + 1] - a
		var perto := a + ab * clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		menor = minf(menor, p.distance_squared_to(perto))
	return sqrt(menor)


static func _indexar(linhas: Array, alcance: float) -> Dictionary:
	var indice := {}
	for linha: Array in linhas:
		for i in linha.size() - 1:
			var a: Vector2 = linha[i]
			var b: Vector2 = linha[i + 1]
			var folga := Vector2.ONE * alcance
			var de := Vector2i(((a.min(b) - folga) / CASA).floor())
			var ate := Vector2i(((a.max(b) + folga) / CASA).floor())
			for x in range(de.x, ate.x + 1):
				for y in range(de.y, ate.y + 1):
					var meio := (Vector2(x, y) + Vector2(0.5, 0.5)) * CASA
					if meio.distance_to(Geometry2D.get_closest_point_to_segment(meio, a, b)) > alcance + CASA * 0.71:
						continue
					var c := Vector2i(x, y)
					var lista: PackedVector2Array = indice.get(c, PackedVector2Array())
					lista.append(a)
					lista.append(b)
					indice[c] = lista
	return indice
