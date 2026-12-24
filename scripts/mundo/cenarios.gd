class_name Cenarios
## O que é construído à mão: a vila do Refúgio, o Círculo dos Portais, as entradas de dungeon
## e os cinco territórios de cada reino novo.

const TEMA_DA_CASA := {"gelo": "gelo", "areia": "areia", "lodo": "lodo", "fogo": "fogo", "mar": "mar", "pedra": "pedra", "ceu": "ceu"}


static func estilo() -> String:
	return Reinos.FICHAS[Regioes.reino].tema if Regioes.reino > 0 else "umbraval"


static func _virado_para(de: Vector2, para: Vector2) -> float:
	return atan2(para.x - de.x, para.y - de.y)


# --- Umbraval ----------------------------------------------------------------------------

## [posição, uso, largura, fundo] em volta da praça, nas coordenadas do Refúgio.
const CASAS_DO_REFUGIO := [[Vector2(-25, 68), "estalagem", 9.6, 7.4], [Vector2(23, 63), "loja", 8.4, 6.8], [Vector2(-15, 93), "lar", 7.4, 6.4], [Vector2(-31, 84), "lar", 7.2, 6.4],
	[Vector2(8, 101), "lar", 7.6, 6.6], [Vector2(26, 92), "lar", 7.4, 6.4], [Vector2(-4, 106), "lar", 7.0, 6.2], [Vector2(-22, 52), "lar", 7.2, 6.4], [Vector2(37, 78), "lar", 7.4, 6.6]]


static func vila_do_refugio(m: Mundo) -> void:
	var praca := Regioes.REFUGIO
	for ficha: Array in CASAS_DO_REFUGIO:
		var p: Vector2 = Regioes.D_REFUGIO + ficha[0]
		Casas.erguer(m, p, _virado_para(p, praca), "umbraval", ficha[1], ficha[2], ficha[3])


static func circulo_dos_portais(m: Mundo) -> void:
	var meio := Missoes.PORTAIS
	for i in 7:
		var a := -PI * 0.5 + (i - 3) * TAU / 9.0
		var p := meio + Vector2.from_angle(a) * 17.0
		_portal(m, p, _virado_para(p, meio), i + 1, Reinos.FICHAS[i + 1].nome)
		var pedra := meio + Vector2.from_angle(a + TAU / 18.0) * 19.0
		m._por("construcoes/warden_stone", pedra, _virado_para(pedra, meio), 1.8, true, -0.1)
	m._por("construcoes/waypoint_circle", meio, 0.0, 2.2, false)
	m._luz(m.no_chao(meio, 3.0), Color("9fd0ff"), 3.0, 20.0)
	m._particulas(m.no_chao(meio, 2.0), Color("bfe0ff"), Vector3(14, 2, 14), 40)


static func entradas_de_umbraval(m: Mundo) -> void:
	_ponto(m, "masmorra", Missoes.CATACUMBAS, 3.4)
	_letreiro(m, Missoes.CATACUMBAS, "Catacumbas dos Esquecidos", 4.6)
	var escada := Pecas.criar("way_down")
	m.add_child(escada)
	escada.position = m.no_chao(Missoes.ABISMO)
	escada.scale = Vector3.ONE * 1.2
	_ponto(m, "abismo", Missoes.ABISMO, 3.4)
	_letreiro(m, Missoes.ABISMO, "O Abismo", 4.4)


# --- Peças comuns ------------------------------------------------------------------------------

static func _ponto(m: Mundo, tipo: String, p: Vector2, alcance: float, extra := {}) -> void:
	m.pontos.append({"tipo": tipo, "onde": m.no_chao(p, 0.8), "alcance": alcance}.merged(extra))


static func _letreiro(m: Mundo, p: Vector2, texto: String, alto: float, cor := Color("ffe6b8")) -> void:
	var rotulo := Label3D.new()
	rotulo.text = texto
	rotulo.font = Efeitos.FONTE
	rotulo.font_size = 56
	rotulo.outline_size = 16
	rotulo.modulate = cor
	rotulo.outline_modulate = Color(0.08, 0.02, 0.06, 0.9)
	rotulo.pixel_size = 0.008
	rotulo.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	rotulo.visibility_range_end = 46.0
	m.add_child(rotulo)
	rotulo.position = m.no_chao(p, alto)


static func _portal(m: Mundo, p: Vector2, giro: float, destino: int, nome: String) -> void:
	var arco := Pecas.criar("meridian_gate")
	m.add_child(arco)
	var caixa := _caixa_de(arco)
	var escala := 5.4 / maxf(caixa.size.y, 0.1)
	arco.scale = Vector3.ONE * escala
	arco.position = m.no_chao(p, -caixa.position.y * escala - 0.1)
	arco.rotation.y = giro
	for malha: Node in arco.find_children("*", "MeshInstance3D", true, false):
		(malha as MeshInstance3D).visibility_range_end = 380.0
		m._solidificar(malha as MeshInstance3D)
	var cor: Color = (Reinos.FICHAS[destino].tinta as Color) if destino > 0 else Color("ffb060")
	var veu := Formas.malha(QuadMesh.new(), _material_veu(cor))
	(veu.mesh as QuadMesh).size = Vector2(minf(caixa.size.x * escala * 0.56, 3.6), 3.9)
	m.add_child(veu)
	veu.position = m.no_chao(p, 2.1)
	veu.rotation.y = giro
	veu.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	veu.visibility_range_end = 200.0
	m._luz(m.no_chao(p, 2.4), cor, 2.6, 9.0)
	_letreiro(m, p, nome, 6.1)
	_ponto(m, "portal", p, 3.4, {"destino": destino, "veu": veu})


static func _material_veu(cor: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load("res://sombreadores/portal.gdshader")
	material.set_shader_parameter("cor", cor)
	return material


static func _caixa_de(raiz: Node3D) -> AABB:
	var soma := AABB()
	for no: Node in raiz.find_children("*", "MeshInstance3D", true, false):
		var malha := no as MeshInstance3D
		var t := Transform3D.IDENTITY
		var atual: Node = malha
		while atual != raiz and atual is Node3D:
			t = (atual as Node3D).transform * t
			atual = atual.get_parent()
		var caixa := t * malha.get_aabb()
		soma = caixa if soma.size == Vector3.ZERO else soma.merge(caixa)
	return soma


static func _peca(m: Mundo, nome: String, p: Vector2, giro: float, escala: float, solida := true, acima := -0.1) -> Node3D:
	var no := Pecas.criar(nome)
	m.add_child(no)
	no.position = m.no_chao(p, acima)
	no.rotation.y = giro
	no.scale = Vector3.ONE * escala
	for filho: Node in no.find_children("*", "MeshInstance3D", true, false):
		var malha := filho as MeshInstance3D
		malha.visibility_range_end = clampf(malha.get_aabb().size.length() * escala * 42.0, 60.0, 600.0)
		if solida:
			m._solidificar(malha)
	return no


# --- Reinos novos ---------------------------------------------------------------------------------

static func erguer_reino(m: Mundo) -> void:
	var f: Dictionary = Reinos.FICHAS[Regioes.reino]
	var sorte := m._sorte
	sorte.seed = 5000 + Regioes.reino
	_vila(m, f)
	for i in [1, 2]:
		_territorio(m, f, Regioes.LISTA[i].centro, i)
	_entrada(m, f, Regioes.LISTA[3].centro)
	_arena(m, f, Regioes.LISTA[4].centro)
	var marcos := Reinos.marcos(Regioes.reino)
	for i in marcos.size():
		_marco(m, f.objeto, marcos[i], i)


static func _vila(m: Mundo, f: Dictionary) -> void:
	var meio: Vector2 = Regioes.LISTA[0].centro
	var saidas: Array[float] = []
	for linha: Array in Regioes.CAMINHOS:
		if (linha[0] as Vector2).distance_to(meio) < 1.0:
			saidas.append(((linha[1] as Vector2) - meio).angle())
	var usos := ["estalagem", "loja", "lar", "forja", "lar", "lar"]
	var feitas := 0
	for passo in 40:
		if feitas >= usos.size():
			break
		var a := passo * TAU / 40.0 * 7.0
		if saidas.any(func(s: float) -> bool: return absf(angle_difference(s, a)) < 0.36):
			continue
		var p := meio + Vector2.from_angle(a) * (21.0 + feitas % 2 * 3.5)
		if m.pontos.any(func(o: Dictionary) -> bool: return o.tipo == "porta" and Vector2(o.onde.x, o.onde.z).distance_to(p) < 12.5):
			continue
		Casas.erguer(m, p, _virado_para(p, meio), f.tema, usos[feitas], 9.4 if feitas == 0 else 7.6, 7.2 if feitas == 0 else 6.6)
		feitas += 1
	for i in 5:
		var a := i * TAU / 5.0 + 0.4
		m._por("construcoes/post_lantern_lit", meio + Vector2.from_angle(a) * 11.0, a)
		m._luz(m.no_chao(meio + Vector2.from_angle(a) * 11.0, 3.0), Color("ffbe78"), 2.2, 10.0)
	for item: Array in [["construcoes/stall", 2.1, 9.0], ["objetos/barrel", 2.5, 8.0], ["objetos/crate_a", 2.6, 9.2], ["construcoes/bench", 4.4, 6.0], ["construcoes/bench", 5.2, 6.4]]:
		var p := meio + Vector2.from_angle(item[1]) * float(item[2])
		m._por(item[0], p, _virado_para(p, meio))
	# O portal de volta fica do lado de fora, longe das estradas.
	var livre := 0.0
	var melhor := -1.0
	for passo in 24:
		var a := passo * TAU / 24.0
		var folga := INF
		for s in saidas:
			folga = minf(folga, absf(angle_difference(s, a)))
		if folga > melhor:
			melhor = folga
			livre = a
	var portal := meio + Vector2.from_angle(livre) * 11.5
	_portal(m, portal, _virado_para(portal, meio), 0, "Umbraval")


static func _territorio(m: Mundo, f: Dictionary, meio: Vector2, qual: int) -> void:
	var s := m._sorte
	var pecas: Array = f.pecas
	for i in 11:
		var a := i * TAU / 11.0 + qual
		var p := meio + Vector2.from_angle(a) * s.randf_range(17.0, 27.0)
		if Terreno.distancia_da_estrada(p) < 5.0:
			continue
		var nome: String = pecas[i % pecas.size()]
		_tingir(_peca(m, nome, p, s.randf() * TAU, _tamanho(nome) * s.randf_range(0.8, 1.5)), f)
	match f.tema:
		"areia": _tingir(_peca(m, "giant_ribs", meio + Vector2(0, 15), 0.4, 4.2), f)
		"pedra": _fileiras(m, meio)
		"ceu": _colunata(m, meio, f)
		"mar": _naufragio(m, meio + Vector2(4, 17), qual * 1.3)
		"fogo": _fumarolas(m, meio, 5, Color("ff6a26"))
	if f.tema in ["gelo", "lodo"]:
		_colunata(m, meio, f)
	if f.tema == "mar":
		_fumarolas(m, meio, 4, Color("8fdcff"))


## Tamanhos naturais das peças, para todas parecerem do mesmo mundo.
static func _tamanho(nome: String) -> float:
	return {"giant_ribs": 1.6, "crystal_cluster": 1.9, "crystal_purple": 1.8, "mineral_pink": 1.8, "spire_grey": 2.4, "stalagmite_cluster_a": 1.8, "stalagmite_cluster_b": 1.8, "stalagmite_tall": 1.9,
		"column_round": 1.7, "mushrooms_grey": 2.2, "mushroom_red": 2.4, "urn_round": 1.5, "urn_square": 1.5, "ribcage": 1.8}.get(nome, 1.4)


static func _tingir(no: Node3D, f: Dictionary) -> void:
	for filho: Node in no.find_children("*", "MeshInstance3D", true, false):
		var malha := filho as MeshInstance3D
		for i in malha.mesh.get_surface_count():
			var original := malha.get_active_material(i) as StandardMaterial3D
			if original == null or original.emission_enabled:
				continue
			var novo := original.duplicate() as StandardMaterial3D
			novo.albedo_color = novo.albedo_color * (f.tinta as Color)
			malha.set_surface_override_material(i, novo)


static func _fileiras(m: Mundo, meio: Vector2) -> void:
	for x in 6:
		for y in 4:
			var p := meio + Vector2((x - 2.5) * 6.0, (y - 1.5) * 7.0 + 4.0)
			if Terreno.distancia_da_estrada(p) > 3.5 and p.distance_to(meio) > 7.0:
				m._por("construcoes/warden_stone", p, m._sorte.randf_range(-0.2, 0.2), m._sorte.randf_range(1.6, 2.6), true, -0.2)


static func _colunata(m: Mundo, meio: Vector2, f: Dictionary) -> void:
	for i in 8:
		var a := i * TAU / 8.0 + 0.2
		var p := meio + Vector2.from_angle(a) * 14.0
		if Terreno.distancia_da_estrada(p) > 4.0:
			var no := m._por("construcoes/" + ["hall_column", "hall_column_broken", "wall_ruin"][i % 3], p, -a, 1.2, true, -0.2)
			_tingir(no, f)


static func _naufragio(m: Mundo, p: Vector2, giro: float) -> void:
	var madeira := Acervo.material("planks", 1.8, Color("5a5a68"))
	var raiz := Node3D.new()
	m.add_child(raiz)
	raiz.position = m.no_chao(p, 1.2)
	raiz.rotation = Vector3(0.12, giro, 0.34)
	var c := Construtor.new()
	for i in 9:
		var f := i / 8.0 * 2.0 - 1.0
		var largo := 3.4 * (1.0 - f * f * 0.75)
		for s: float in [-1.0, 1.0]:
			c.caixa(madeira, Vector3(0.3, 4.4, 0.4), Vector3(s * largo, 0.8, f * 9.0), Vector3(0, 0, -s * 0.35))
			if i < 8 and (i + int(s)) % 3 != 0:
				c.caixa(madeira, Vector3(0.16, 3.2, 2.5), Vector3(s * (largo + 0.1), 0.4, f * 9.0 + 1.1), Vector3(0, 0, -s * 0.35))
	c.caixa(madeira, Vector3(0.5, 0.5, 19.0), Vector3(0, -1.2, 0))
	c.caixa(madeira, Vector3(4.6, 0.2, 7.0), Vector3(0, 0.6, -3.0))
	c.caixa(madeira, Vector3(0.45, 9.0, 0.45), Vector3(0, 4.0, 2.0), Vector3(0.2, 0, 0.1))
	c.terminar(raiz, 400.0)


## Respiros do chão: bolhas de ar no mar, vapor quente na cinza.
static func _fumarolas(m: Mundo, meio: Vector2, quantas: int, cor: Color) -> void:
	for i in quantas:
		var p := meio + Vector2.from_angle(i * TAU / quantas + 0.7) * m._sorte.randf_range(9.0, 20.0)
		fumarola(m, p, cor)


static func fumarola(m: Mundo, p: Vector2, cor: Color) -> void:
	_peca(m, "stalagmite_cluster_a", p + Vector2(1.6, 0.5), m._sorte.randf() * TAU, 1.3)
	var jato := Efeitos._particulas(cor, 34, 2.6)
	jato.direction = Vector3.UP
	jato.spread = 7.0
	jato.gravity = Vector3(0, 0.6, 0)
	jato.initial_velocity_min = 1.6
	jato.initial_velocity_max = 3.6
	jato.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	jato.emission_sphere_radius = 0.6
	m.add_child(jato)
	jato.position = m.no_chao(p, 0.2)
	jato.emitting = true
	m._vivos.append(jato)
	m._luz(m.no_chao(p, 1.2), cor, 2.0, 7.0)
	m.respiros.append(p)


static func _entrada(m: Mundo, f: Dictionary, meio: Vector2) -> void:
	var giro := _virado_para(meio, Regioes.LISTA[0].centro)
	var frente := Vector2(sin(giro), cos(giro))
	var fundo := meio - frente * 9.0
	for s: float in [-1.0, 0.0, 1.0]:
		var p := fundo - frente * (3.0 if s == 0.0 else 0.0) + frente.orthogonal() * s * 8.0
		_tingir(m._por("objetos/" + ("rock_face_a" if s < 0 else "rock_face_b"), p, giro + s * 0.4, 2.6, true, -0.6), f)
	var escada := Pecas.criar("way_down")
	m.add_child(escada)
	var p := meio - frente * 4.5
	escada.position = m.no_chao(p)
	escada.rotation.y = giro
	escada.scale = Vector3.ONE * 1.25
	_ponto(m, "masmorra", p, 3.6)
	_letreiro(m, p, f.nomes[3], 5.0)
	for s: float in [-1.0, 1.0]:
		var tocha := meio + frente.orthogonal() * s * 5.0
		m._por("construcoes/brazier", tocha, 0.0, 1.2)
		m._luz(m.no_chao(tocha, 2.2), Color("ff9a5a"), 2.6, 11.0)


static func _arena(m: Mundo, f: Dictionary, meio: Vector2) -> void:
	if f.tema == "pedra":
		_grande_circulo(m, meio)
		return
	for i in 12:
		var a := i * TAU / 12.0
		var p := meio + Vector2.from_angle(a) * 23.0
		if Terreno.distancia_da_estrada(p) < 4.5:
			continue
		var no: Node3D
		if i % 3 == 0:
			var nome: String = f.pecas[(i / 3) % (f.pecas as Array).size()]
			no = _peca(m, nome, p, a, _tamanho(nome) * 2.0)
		else:
			no = m._por("construcoes/" + ("hall_column" if i % 3 == 1 else "hall_column_broken"), p, a, 1.5, true, -0.2)
		_tingir(no, f)
	for s: float in [0.8, 2.4, 3.9, 5.5]:
		var p := meio + Vector2.from_angle(s) * 19.0
		m._por("construcoes/great_lamp_lit", p, s, 1.1)
		m._luz(m.no_chao(p, 3.6), Color("ffb46a"), 3.0, 13.0)


## Trilitos em volta e ferradura no meio: o Grande Círculo.
static func _grande_circulo(m: Mundo, meio: Vector2) -> void:
	var pedra := Acervo.material("lichen_rock", 2.4, Color("c4b8a4"))
	var raiz := Node3D.new()
	m.add_child(raiz)
	var base := m.no_chao(meio)
	raiz.position = base
	var c := Construtor.new()
	var s := m._sorte
	for anel: Array in [[18, 23.0, Vector3(2.2, 5.6, 1.3)], [5, 13.0, Vector3(2.6, 7.6, 1.7)]]:
		var n: int = anel[0]
		var raio: float = anel[1]
		var bloco: Vector3 = anel[2]
		for i in n:
			var a := i * (TAU if n > 5 else PI * 1.2) / n + (0.0 if n > 5 else PI * 0.9)
			var p := Vector2.from_angle(a) * raio
			if Terreno.distancia_da_estrada(meio + p) < 3.4:
				continue
			var y := m.altura(meio + p) - base.y
			var giro := Vector3(s.randf_range(-0.05, 0.05), -a + PI * 0.5, s.randf_range(-0.05, 0.05))
			if n > 5:
				c.caixa(pedra, bloco, Vector3(p.x, y + bloco.y * 0.5 - 0.5, p.y), giro)
				if i % 5 != 3:
					var b := Vector2.from_angle(a + PI / n) * raio
					c.caixa(pedra, Vector3(raio * TAU / n * 1.02, 1.1, 1.4), Vector3(b.x, y + bloco.y, b.y), Vector3(0, -(a + PI / n) + PI * 0.5, 0))
			else:
				var lado := Vector2.from_angle(a + PI * 0.5) * 2.2
				for q: float in [-1.0, 1.0]:
					c.caixa(pedra, bloco, Vector3(p.x + lado.x * q, y + bloco.y * 0.5 - 0.5, p.y + lado.y * q), giro)
				c.caixa(pedra, Vector3(7.4, 1.4, 1.9), Vector3(p.x, y + bloco.y + 0.1, p.y), giro)
	c.terminar(raiz, 900.0)


# --- Objetos da missão --------------------------------------------------------------------------------

static func _marco(m: Mundo, objeto: String, p: Vector2, numero: int) -> void:
	var brilho := Color("ffc060")
	match objeto:
		"braseiro": m._por("construcoes/brazier", p, 0.0, 1.8)
		"obelisco": m._por("construcoes/obelisk", p, 0.0, 2.2)
		"vela":
			m._por("construcoes/statue_base", p, 0.0, 1.2)
			m._por("construcoes/candles", p, 0.0, 2.0, false, 1.5)
			brilho = Color("e0a0ff")
		"fornalha":
			var forno := Formas.caixa(Vector3(2.4, 2.4, 2.0), Acervo.material("dark_stone", 1.8, Color("7a5a50")))
			m.add_child(forno)
			forno.position = m.no_chao(p, 1.1)
			forno.create_convex_collision()
			var boca := Formas.caixa(Vector3(1.2, 1.0, 0.1), Formas.brilho(Color("ff5a1c"), 3.0))
			boca.position = Vector3(0, -0.2, 1.0)
			forno.add_child(boca)
			brilho = Color("ff5a1c")
		"concha":
			_peca(m, "mineral_pink", p, 0.0, 2.8)
			brilho = Color("ff9ad0")
		"sino":
			var madeira := Acervo.material("planks", 1.2, Color("8a6a48"))
			var c := Construtor.new()
			var raiz := Node3D.new()
			m.add_child(raiz)
			raiz.position = m.no_chao(p)
			for s: float in [-1.0, 1.0]:
				c.caixa(madeira, Vector3(0.3, 4.4, 0.3), Vector3(s * 1.6, 2.1, 0))
			c.caixa(madeira, Vector3(4.0, 0.35, 0.4), Vector3(0, 4.3, 0))
			c.terminar(raiz, 300.0)
			var sino := Formas.cilindro(0.35, 0.85, 1.4, Formas.material(Color("d8a040"), 0.3, 0.9), 16)
			sino.position.y = 3.3
			raiz.add_child(sino)
		_: m._por("construcoes/warden_stone", p, 0.0, 3.0, true, -0.2)
	_ponto(m, "marco", p, 3.6, {"numero": numero, "objeto": objeto, "cor": brilho})
	_letreiro(m, p, objeto.capitalize(), 5.2)


static func acender_marco(m: Mundo, ponto: Dictionary) -> void:
	var onde: Vector3 = ponto.onde
	m._luz(onde + Vector3.UP * 2.0, ponto.cor, 5.0, 18.0)
	var facho := Formas.cilindro(0.9, 0.3, 90.0, Efeitos._material_luz(Color(ponto.cor, 0.16)), 10)
	facho.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.add_child(facho)
	facho.global_position = onde + Vector3.UP * 46.0
