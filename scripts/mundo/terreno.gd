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
static var _pronto := false


static func preparar() -> void:
	if _pronto:
		return
	_pronto = true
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
	var h := 20.0 + Regioes._vulto.get_noise_2dv(p) * 62.0
	if h < 6.0:
		h = 6.0 - (6.0 - h) * 0.25
	var miudo := r.get_noise_2dv(p) * 7.0 + r.get_noise_2dv(p * 3.3) * 1.5
	miudo *= smoothstep(2.5, 24.0, distancia_da_estrada(p)) * 0.92 + 0.08
	for i in Regioes.LISTA.size():
		var regiao: Dictionary = Regioes.LISTA[i]
		var d := p.distance_to(regiao.centro)
		if d > 260.0:
			continue
		h = lerpf(float(regiao.cota), h, smoothstep(45.0, 260.0, d))
		if d < 70.0 and i != 1:
			miudo *= smoothstep(0.8, 1.6, Regioes.dentro(regiao, p)) * 0.93 + 0.07
	h += miudo
	if h < 2.8:
		h = 2.8 - (2.8 - h) * 0.12 # água só onde há rio ou lago desenhado
	if p.distance_to(Regioes.CALDEIRA) < 70.0:
		for bacia: Dictionary in BACIAS:
			h -= float(bacia.fundo) * (1.0 - smoothstep(0.35, 1.1, na_bacia(bacia, p)))
	var m := margem(p)
	if m < 95.0:
		var leito := maxf(m * 0.28, -5.0) if m < 0.0 else minf(m * 0.3, 2.4)
		h = lerpf(leito, h, smoothstep(12.0, 95.0, m))
	for lugar: Array in _lugares.get(Vector2i((p / CASA).floor()), []):
		var d := p.distance_to(lugar[0])
		h = lerpf(lugar[1], h, smoothstep(float(lugar[2]), float(lugar[2]) * 2.0, d))
	var fora := p.length() - Regioes.LIMITE_MEDIO + 300.0
	if fora > 0.0:
		fora = p.length() - Regioes.limite(p)
		if fora > -15.0:
			var crista := 1.0 - absf(r.get_noise_2dv(p * 0.25 + Vector2(90, 0))) * 1.7
			h += smoothstep(-15.0, 330.0, fora) * (150.0 + crista * 170.0)
	return h + r.get_noise_2dv(p * 9.0) * 0.14


## Metros até a água mais próxima; negativo dentro dela.
static func margem(p: Vector2) -> float:
	var menor := _distancia(_rios, p, LONGE) - Regioes.LARGURA_RIO
	for lago: Dictionary in Regioes.LAGOS:
		var forma: Vector2 = lago.forma
		var d: Vector2 = p - lago.centro
		if absf(d.x) < forma.x * 2.0 and absf(d.y) < forma.y * 2.0:
			# Baías e pontas: nenhum lago é um círculo.
			var torto := Regioes._ruido.get_noise_2dv(lago.centro + d * 0.45) * 0.55 if d.x < 0.0 or lago != Regioes.LAGOS[0] else 0.0
			menor = minf(menor, ((d / forma).length() - 1.0 + torto) * minf(forma.x, forma.y))
	return menor if menor > 160.0 else menor + Regioes._ruido.get_noise_2dv(p * 1.3) * 7.0


## Verdadeiro onde a água cobre uma pessoa e só dá para passar nadando.
static func fundo_demais(p: Vector2) -> bool:
	return margem(p) < 0.0 and altura(p) < FUNDO_ONDE_NADA


static func na_bacia(bacia: Dictionary, p: Vector2) -> float:
	return ((p - bacia.centro).rotated(-float(bacia.giro)) / (bacia.forma as Vector2)).length() + Regioes._ruido.get_noise_2dv(p * 3.0) * 0.45


static func na_lava(p: Vector2, folga := 1.15) -> bool:
	if p.distance_to(Regioes.CALDEIRA) > 70.0:
		return false
	return BACIAS.any(func(b: Dictionary) -> bool: return na_bacia(b, p) < folga)


## Exata até 70 metros; além disso devolve LONGE.
static func distancia_da_estrada(p: Vector2) -> float:
	return _distancia(_estradas, p, LONGE)


## Pesos do terreno: r = trilha, g = basalto, b = lama, a = piso de pedra.
static func superficie(p: Vector2) -> Color:
	var trilha := 1.0 - smoothstep(1.4, 4.0, distancia_da_estrada(p))
	if p.distance_to(Regioes.REFUGIO) < 60.0:
		trilha = maxf(trilha, (1.0 - smoothstep(0.35, 0.95, Regioes.dentro(Regioes.LISTA[0], p))) * 0.8)
	var basalto := 0.0
	var ate := p.distance_to(Regioes.CALDEIRA)
	if ate < 420.0:
		basalto = 1.0 - smoothstep(0.85, 1.45, Regioes.dentro(Regioes.LISTA[4], p))
		basalto = maxf(basalto, smoothstep(0.05, 0.3, Regioes._ruido.get_noise_2dv(p * 0.7)) * (1.0 - smoothstep(180.0, 420.0, ate)) * 0.72)
	var lama := 1.0 - smoothstep(2.0, 11.0, margem(p))
	var d := (p - Regioes.TRONO).abs()
	var piso := 1.0 - smoothstep(0.85, 1.12, maxf(d.x / 18.0, d.y / 20.0))
	return Color(trilha * (1.0 - basalto * 0.7), basalto, lama, piso)


## 1 na terra seca dos mortos, 0 fora dela.
static func terra_morta(p: Vector2) -> float:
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
