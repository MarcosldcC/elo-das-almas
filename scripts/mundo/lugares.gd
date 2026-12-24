class_name Lugares
## Pontos de interesse espalhados pelo reino: cada um tem construção, guardas e baú.

const QUANTOS := 74
const QUANTOS_NOS_REINOS := 28
const AFASTAMENTO := 205.0
const AFASTAMENTO_NOS_REINOS := 150.0
const DESCOBRIR := 34.0
const TIPOS := {
	"acampamento": {"nome": "Acampamento", "raio": 13.0, "guardas": ["ladrao", "ladrao", "ladrao"]},
	"ruina": {"nome": "Ruína", "raio": 15.0, "guardas": ["esquecido", "esquecido", "velador"]},
	"circulo": {"nome": "Círculo de pedras", "raio": 13.0, "guardas": ["velador", "velador"]},
	"cova": {"nome": "Cemitério", "raio": 14.0, "guardas": ["esquecido", "esquecido", "esquecido", "ladrao"]},
	"ninho": {"nome": "Ninho", "raio": 13.0, "guardas": ["aranha", "aranha", "aranha"]},
	"cabana": {"nome": "Cabana", "raio": 12.0, "guardas": ["lobo", "lobo"]},
	"torre": {"nome": "Torre caída", "raio": 15.0, "guardas": ["golem", "velador"]},
	"santuario": {"nome": "Santuário", "raio": 11.0, "guardas": []},
}
const DONOS := ["do Corvo", "da Viúva", "do Sino Rachado", "dos Três Irmãos", "da Lua Baixa", "do Ferreiro Mudo", "da Noiva", "do Lobo Manco", "do Rei Menino", "da Última Vela",
	"do Juramento", "da Raiz Funda", "do Caçador", "da Cinza Fria", "do Peregrino", "da Rainha sem Nome", "do Barqueiro", "das Sete Chaves", "do Eco", "da Geada", "do Padre Cego",
	"dos Enforcados", "do Machado Velho", "da Pedra Rubra", "do Vento Norte"]


## Sempre os mesmos lugares para todo mundo: a gravação guarda só o número deles.
static func escolher() -> Array[Dictionary]:
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 90210 + Regioes.reino * 7
	var alem := Regioes.reino > 0
	var quantos := QUANTOS_NOS_REINOS if alem else QUANTOS
	var afastar := AFASTAMENTO_NOS_REINOS if alem else AFASTAMENTO
	var lista: Array[Dictionary] = []
	var usados := {}
	for tentativa in 6000:
		if lista.size() >= quantos:
			break
		var p := Vector2(sorte.randf_range(-1, 1), sorte.randf_range(-1, 1)) * (Regioes.LIMITE_MEDIO - 50.0)
		if p.length() > Regioes.limite(p) - 70.0 or Terreno.margem(p) < 32.0 or Terreno.distancia_da_estrada(p) < 24.0:
			continue
		if Regioes.LISTA.any(func(r: Dictionary) -> bool: return p.distance_to(r.centro) < (100.0 if alem else 170.0)):
			continue
		if not alem and p.distance_to(Missoes.PORTAIS) < 60.0:
			continue
		if lista.any(func(o: Dictionary) -> bool: return p.distance_to(o.centro) < afastar):
			continue
		var tipo: String = TIPOS.keys()[lista.size() % TIPOS.size()]
		var ficha: Dictionary = TIPOS[tipo]
		var nome := ""
		while nome == "" or usados.has(nome):
			nome = "%s %s" % [ficha.nome, DONOS[sorte.randi() % DONOS.size()]]
		usados[nome] = true
		lista.append({"tipo": tipo, "centro": p, "raio": ficha.raio, "nome": nome, "giro": sorte.randf() * TAU, "nivel": Regioes.nivel_em(p) + 1})
	return lista


## Guardas de cada lugar: [tipo, posição, nível].
static func guardas(lista: Array[Dictionary]) -> Array:
	var fichas := []
	for i in lista.size():
		var tipos: Array = (TIPOS[lista[i].tipo].guardas as Array).duplicate()
		if Regioes.reino > 0:
			for k in tipos.size():
				tipos[k] = Regioes.FAUNA[0][(i + k) % (Regioes.FAUNA[0] as Array).size()]
		for k in tipos.size():
			var p: Vector2 = lista[i].centro + Vector2.from_angle(float(lista[i].giro) + k * TAU / tipos.size()) * (4.0 + k % 2 * 2.5)
			# O primeiro guarda é o mais forte.
			fichas.append([tipos[k], p, int(lista[i].nivel) + (2 if k == 0 else 0)])
	return fichas


static func erguer(m: Mundo, lista: Array[Dictionary]) -> void:
	for lugar in lista:
		m._d = lugar.centro
		_montar(m, lugar.tipo, lugar.giro)
		var bau := m._por("objetos/chest", _ponto(lugar, 0.9, 5.6), -float(lugar.giro) + PI * 0.5, 1.15)
		lugar.bau = bau
		lugar.lugar_bau = bau.position
	m._d = Vector2.ZERO


static func _ponto(lugar: Dictionary, angulo: float, longe: float) -> Vector2:
	return Vector2.from_angle(float(lugar.giro) + angulo) * longe


static func _montar(m: Mundo, tipo: String, giro: float) -> void:
	var onde := func(angulo: float, longe: float) -> Vector2: return Vector2.from_angle(giro + angulo) * longe
	var s := m._sorte
	match tipo:
		"acampamento":
			m._por("construcoes/shelter", onde.call(2.4, 6.5), -giro, 1.25)
			m._por("construcoes/shelter", onde.call(4.2, 7.0), -giro + 1.6, 1.15)
			m._por("objetos/fire_pit", Vector2.ZERO, giro, 1.2, false)
			m._luz(m._chao(Vector2.ZERO, 1.4), Color("ff9a4d"), 3.0, 11.0)
			for item: Array in [["barrel", 1.6, 6.0], ["crate_a", 3.3, 6.6], ["crate_b", 3.5, 5.4], ["dead_log", 5.4, 3.4], ["stump", 0.2, 3.0], ["jug", 2.0, 4.6]]:
				m._por("objetos/" + item[0], onde.call(item[1], item[2]), s.randf() * TAU)
		"ruina":
			for i in 9:
				if i % 4 == 3:
					continue
				var a := giro + i * TAU / 9.0
				var peca: String = ["wall_ruin", "wall_window", "wall_a", "wall_ruin", "wall_b"][i % 5]
				m._por("construcoes/" + peca, Vector2.from_angle(a) * 10.5, -a + PI * 0.5, 1.15, true, -0.2)
			m._por("construcoes/hall_column_fallen", onde.call(3.0, 4.0), giro, 0.9)
			m._por("construcoes/rubble_small", onde.call(5.0, 6.0), giro)
			m._por("construcoes/loose_blocks", onde.call(1.8, 6.8), giro * 2.0)
			m._por("construcoes/hall_column_broken", onde.call(4.1, 7.0), giro, 1.0)
		"circulo":
			for i in 9:
				var a := giro + i * TAU / 9.0
				m._por("construcoes/warden_stone", Vector2.from_angle(a) * 9.0, -a, s.randf_range(1.5, 2.1), true, -0.15)
			m._por("construcoes/obelisk", Vector2.ZERO, giro, 2.0)
			m._por("construcoes/waypoint_circle", onde.call(3.9, 4.4), giro, 1.1)
			m._luz(m._chao(Vector2.ZERO, 2.6), Color("9fd0ff"), 2.4, 12.0)
		"cova":
			for i in 14:
				var p := Vector2((i % 5 - 2) * 3.0, (floorf(i / 5.0) - 1.0) * 3.8).rotated(giro) + Vector2(s.randf_range(-0.4, 0.4), 0)
				if p.distance_to(onde.call(0.9, 5.6)) < 2.0:
					continue
				m._por("construcoes/" + ["gravestone", "grave_cross", "grave_slab"][i % 3], p, -giro + s.randf_range(-0.2, 0.2), s.randf_range(0.9, 1.2), true, -0.05)
			m._por("construcoes/crypt", onde.call(PI * 1.5, 10.5), -giro, 1.7)
			m._por("objetos/dead_tree_a", onde.call(2.6, 10.0), giro, 1.3)
			m._por("construcoes/brazier", onde.call(PI * 1.5 + 0.5, 7.4), giro)
			m._luz(m._chao(onde.call(PI * 1.5 + 0.5, 7.4), 2.0), Color("ff9a5a"), 2.4, 9.0)
		"ninho":
			for i in 7:
				var a := giro + i * TAU / 8.0
				m._por("objetos/boulder_large", Vector2.from_angle(a) * s.randf_range(8.5, 11.0), s.randf() * TAU, s.randf_range(1.2, 2.4), true, -0.3)
			m._por("objetos/dead_tree_a", onde.call(2.1, 6.0), giro, 1.6)
			m._por("objetos/dead_tree_a", onde.call(4.6, 6.8), giro + 2.0, 1.3)
			m._por("objetos/branches", onde.call(3.4, 3.0), giro, 1.6, false)
			m._por("construcoes/coffin", onde.call(5.4, 5.4), giro)
		"cabana":
			var p: Vector2 = m._d + onde.call(3.4, 4.6)
			Casas.erguer(m, p, Cenarios._virado_para(p, m._d), Cenarios.estilo(), "lar")
			m._por("construcoes/sunken_cart", onde.call(5.6, 7.5), giro)
			for item: Array in [["barrel", 2.2, 5.0], ["bucket", 2.0, 4.0], ["basket", 4.8, 3.2], ["crate_a", 1.8, 6.2]]:
				m._por("objetos/" + item[0], onde.call(item[1], item[2]), s.randf() * TAU)
			for i in 5:
				var a := giro + 5.0 + i * 0.42
				m._por("construcoes/drystone_" + ["a", "b", "low"][i % 3], Vector2.from_angle(a) * 11.0, -a + PI * 0.5, 1.0, true, -0.1)
		"torre":
			for i in 7:
				var a := giro + i * TAU / 7.0
				if i == 1:
					continue
				m._por("construcoes/" + ["wall_a", "wall_ruin", "wall_b", "wall_window"][i % 4], Vector2.from_angle(a) * 6.6, -a + PI * 0.5, 1.3 if i % 2 else 1.7, true, -0.2)
			m._por("construcoes/rubble_large", onde.call(3.6, 11.0), giro, 0.9)
			m._por("construcoes/hall_column_fallen", onde.call(5.0, 12.0), giro, 1.1)
		"santuario":
			m._por("construcoes/shrine", onde.call(PI, 3.0), -giro, 1.5)
			m._por("construcoes/statue_base", onde.call(2.2, 5.0), -giro, 1.1)
			m._por("objetos/statue", onde.call(2.2, 5.0), -giro, 1.3, false, 1.5)
			m._por("construcoes/candles", onde.call(PI + 0.5, 3.4), giro, 1.2, false)
			m._por("construcoes/bench", onde.call(5.0, 4.0), giro)
			m._luz(m._chao(Vector2.ZERO, 2.2), Color("ffcf94"), 2.2, 10.0)
