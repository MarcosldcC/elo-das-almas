class_name Masmorra
extends Node3D
## Um andar de dungeon. Fica muito abaixo do reino, que é escondido enquanto alguém está aqui.
##
## Andares comuns são sorteados: salas em grade, ligadas por corredores. A cada cinco (e no
## último das dungeons) vem uma arena desenhada à mão em ARENAS.

const FUNDO := -400.0
const C := 4.0 ## lado da casa da grade
const PE_DIREITO := 5.2
const SALTO := 7 ## casas entre o centro de uma sala e o da vizinha
const LADO := 5 ## salas por lado
const ANDARES_POR_DUNGEON := 5

## # chão · C coluna · B chefe · E entrada · S saída · T tocha · X armadilha · R escombro
const ARENAS := [
	["....#####....", "..#T#####T#..", ".###########.", ".#C#######C#.", "#############", "#####C#C#####", "######B######", "#####C#C#####", "#############", ".#C#######C#.", ".###########.", "..#T##S##T#..", "....##E##...."],
	["###T#####T###", "#############", "##C##C#C##C##", "#############", "#############", "##C###B###C##", "#############", "#############", "##C##C#C##C##", "######S######", "###T##E##T###"],
	["..####.####..", ".#T##...##T#.", "####C###C####", "#############", "###X#####X###", "..####B####..", "###X#####X###", "#############", "####C###C####", ".#T##.S.##T#.", "..####E####.."],
	["#T#########T#", "#C#C#C#C#C#C#", "#############", "#############", "###R#####R###", "######B######", "###R#####R###", "#############", "#############", "#C#C#CSC#C#C#", "#T####E####T#"],
	["....#T#T#....", "...#######...", "..#########..", ".####C#C####.", "######B######", ".####C#C####.", "..#########..", "...#######...", "..#########..", ".####C#C####.", "..#T##S##T#..", ".....#E#....."],
	["###T#######T###", "###############", "##C####C####C##", "###############", "###############", "#######B#######", "###############", "##C####C####C##", "###############", "####X#####X####", "###############", "##C####C####C##", "#######S#######", "###T###E###T###"],
]
const TEMAS := {
	"umbraval": {"parede": ["castle_wall", Color("9a9088")], "chao": ["flagstone", Color("9a928a")], "luz": Color("ff9a4a"), "ar": Color("241c22"), "pecas": ["bone_pile", "skull_a", "urn_round"]},
	"abismo": {"parede": ["dark_stone", Color("a89ac0")], "chao": ["flagstone", Color("a094b8")], "luz": Color("b07aff"), "ar": Color("191426"), "pecas": ["bone_pile", "ribcage", "crystal_purple", "chain_gibbet"]},
	"gelo": {"parede": ["lichen_rock", Color("c4c8f0")], "chao": ["silt", Color("d8dcf4")], "luz": Color("9ab8ff"), "ar": Color("222a44"), "pecas": ["crystal_cluster", "stalagmite_cluster_a", "spire_grey"]},
	"areia": {"parede": ["castle_wall", Color("d8b07c")], "chao": ["flagstone", Color("d0a878")], "luz": Color("ffc05a"), "ar": Color("2e2218"), "pecas": ["urn_round", "urn_square", "ribcage", "column_round"]},
	"lodo": {"parede": ["mud", Color("8a7470")], "chao": ["mud", Color("7a6864")], "luz": Color("d08aff"), "ar": Color("20181f"), "pecas": ["mushrooms_grey", "mushroom_red", "bone_pile"]},
	"fogo": {"parede": ["dark_stone", Color("b08478")], "chao": ["dark_stone", Color("9a7468")], "luz": Color("ff5a1c"), "ar": Color("30160f"), "pecas": ["stalagmite_cluster_b", "stalagmite_tall", "chain_gibbet"]},
	"mar": {"parede": ["cobble", Color("7a9cc0")], "chao": ["silt", Color("86a4c4")], "luz": Color("5ac8ff"), "ar": Color("0c1e34"), "pecas": ["mineral_pink", "crystal_purple", "urn_round"]},
	"pedra": {"parede": ["drystone", Color("d0c4b0")], "chao": ["cobble", Color("c0b4a0")], "luz": Color("ffd07a"), "ar": Color("28241c"), "pecas": ["column_round", "stalagmite_tall", "sacks_stack"]},
	"ceu": {"parede": ["plaster", Color("f0e4d0")], "chao": ["flagstone", Color("ece0cc")], "luz": Color("fff0c0"), "ar": Color("40405c"), "pecas": ["column_round", "urn_square", "crystal_cluster"]},
}
const PESOS := {"combate": 5.0, "tesouro": 1.3, "armadilha": 1.6, "descanso": 0.8}

var andar := 1
var tema := "umbraval"
var nivel := 1
var de_chefe := false
var chefe := "" ## tipo do chefe deste andar, se houver
var entrada := Vector3.ZERO
var saida := Vector3.ZERO
var inimigos: Array = [] ## [tipo, Vector2, nível]
var pontos: Array[Dictionary] = []
var casas := {} ## Vector2i -> verdadeiro onde há chão
var vistas := {}
var _salas: Array[Dictionary] = []
var _sorte := RandomNumberGenerator.new()
var _fauna: Array = []


static func nova(tema_pedido: String, andar_pedido: int, nivel_pedido: int, fauna: Array, chefe_pedido: String, semente: int) -> Masmorra:
	var m := Masmorra.new()
	m.tema = tema_pedido
	m.andar = andar_pedido
	m.nivel = nivel_pedido
	m._fauna = fauna
	m.chefe = chefe_pedido
	m.de_chefe = chefe_pedido != ""
	m._sorte.seed = semente
	return m


func _ready() -> void:
	position.y = FUNDO
	if de_chefe:
		_desenhar_arena(ARENAS[_qual_arena()])
	else:
		_sortear_salas()
	_levantar()


func _qual_arena() -> int:
	@warning_ignore("integer_division")
	return posmod(andar / 5 - 1 + tema.length(), ARENAS.size()) if tema != "abismo" else posmod(andar / 5 - 1, ARENAS.size())


func pisavel(p: Vector2) -> bool:
	return casas.has(Vector2i((p / C).round()))


func ponto_seguro(perto: Vector3) -> Vector3:
	var melhor := entrada
	for casa: Vector2i in casas:
		var p := Vector3(casa.x * C, FUNDO + 0.3, casa.y * C)
		if p.distance_squared_to(perto) < melhor.distance_squared_to(perto):
			melhor = p
	return melhor


## Marca no mapa o que está perto de quem joga.
func revelar(p: Vector2) -> void:
	var meio := Vector2i((p / C).round())
	for x in range(-4, 5):
		for y in range(-4, 5):
			var casa := meio + Vector2i(x, y)
			if casas.has(casa):
				vistas[casa] = true


# --- Planta -----------------------------------------------------------------------------

func _desenhar_arena(planta: Array) -> void:
	var largura: int = (planta[0] as String).length()
	var altura := planta.size()
	for y in altura:
		for x in largura:
			var letra: String = planta[y][x]
			if letra == ".":
				continue
			@warning_ignore("integer_division")
			var casa := Vector2i(x - largura / 2, y - altura / 2)
			casas[casa] = true
			var p := Vector2(casa) * C
			match letra:
				"B": inimigos.append([chefe, p, nivel])
				"E": entrada = _no_chao(p)
				"S": saida = _no_chao(p)
				"C": _coluna(p)
				"T": _tocha(p, true)
				"X": _armadilha(p)
				"R": _peca_solta(p, 1.4)
	if chefe == "gemea":
		inimigos.append([chefe, (inimigos[0][1] as Vector2) + Vector2(6, 0), nivel])
	# Na arena a saída só serve depois da luta: fica no lugar do chefe.
	saida = _no_chao((inimigos[0][1] as Vector2) - Vector2(0, C * 2.0))


func _sortear_salas() -> void:
	@warning_ignore("integer_division")
	var quantas := clampi(6 + andar / 3, 6, 12)
	var usadas := {}
	@warning_ignore("integer_division")
	var atual := Vector2i(LADO / 2, LADO - 1)
	usadas[atual] = 0
	_salas.append(_sala(atual, "entrada"))
	var tentativas := 0
	while _salas.size() < quantas and tentativas < 400:
		tentativas += 1
		# Cresce a partir de uma sala qualquer, preferindo a última: caminho longo com desvios.
		var de := _salas.size() - 1 if _sorte.randf() < 0.65 else _sorte.randi() % _salas.size()
		var passo: Vector2i = [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN][_sorte.randi() % 4]
		var nova: Vector2i = (_salas[de].grade as Vector2i) + passo
		if usadas.has(nova) or nova.x < 0 or nova.y < 0 or nova.x >= LADO or nova.y >= LADO:
			continue
		usadas[nova] = _salas.size()
		var sala := _sala(nova, "")
		sala.longe = int(_salas[de].longe) + 1
		sala.de = de
		_salas.append(sala)
		_cavar_corredor(_salas[de].meio, sala.meio)
	var ultima := 0
	for i in _salas.size():
		if int(_salas[i].longe) > int(_salas[ultima].longe):
			ultima = i
	_salas[ultima].tipo = "saida"
	for sala in _salas:
		if sala.tipo == "":
			sala.tipo = _sortear_tipo()
	# Uma ponta sem uso vira sala secreta, atrás de uma parede falsa.
	for i in _salas.size():
		if _salas[i].tipo in ["combate", "tesouro"] and not _salas.any(func(o: Dictionary) -> bool: return o.get("de", -1) == i) and _sorte.randf() < 0.5:
			_salas[i].tipo = "segredo"
			_parede_falsa(_salas[_salas[i].de], _salas[i])
			break
	for sala in _salas:
		_mobiliar(sala)


func _sala(grade: Vector2i, tipo: String) -> Dictionary:
	@warning_ignore("integer_division")
	var meio := (grade - Vector2i(LADO / 2, LADO / 2)) * SALTO
	var meia := Vector2i(_sorte.randi_range(1, 2), _sorte.randi_range(1, 2))
	for x in range(-meia.x, meia.x + 1):
		for y in range(-meia.y, meia.y + 1):
			casas[meio + Vector2i(x, y)] = true
	return {"grade": grade, "meio": meio, "meia": meia, "tipo": tipo, "longe": 0, "de": -1}


func _cavar_corredor(a: Vector2i, b: Vector2i) -> void:
	var p := a
	while p != b:
		p += (b - p).sign()
		casas[p] = true


func _sortear_tipo() -> String:
	var soma := 0.0
	for peso: float in PESOS.values():
		soma += peso
	var r := _sorte.randf() * soma
	for tipo: String in PESOS:
		r -= float(PESOS[tipo])
		if r <= 0.0:
			return tipo
	return "combate"


func _mobiliar(sala: Dictionary) -> void:
	var meio := Vector2(sala.meio) * C
	var meia := Vector2(sala.meia) * C
	_tocha(meio + Vector2(meia.x + 1.0, -meia.y - 1.0), true)
	_tocha(meio + Vector2(-meia.x - 1.0, meia.y + 1.0), true)
	# Tralha nos cantos e colunas nas salas grandes.
	for canto: Vector2 in [Vector2(-1, -1), Vector2(1, 1)]:
		_peca_solta(meio + canto * (meia + Vector2(0.7, 0.7)), _sorte.randf_range(0.8, 1.3))
	if meia.x > C and meia.y > C and sala.tipo != "armadilha":
		for canto: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			_coluna(meio + canto * C)
	for i in 3:
		_enfeite(meio + Vector2(_sorte.randf_range(-1, 1) * meia.x, _sorte.randf_range(-1, 1) * meia.y))
	match sala.tipo:
		"entrada":
			entrada = _no_chao(meio + Vector2(0, 1.5))
			_ponto("voltar", meio + Vector2(0, 5.0 if meia.y > C else 3.6))
		"saida":
			saida = _no_chao(meio)
			_soltar_inimigos(meio, meia, 2)
		"combate":
			_soltar_inimigos(meio, meia, _sorte.randi_range(2, 4))
			_peca_solta(meio + Vector2(meia.x * 0.8, meia.y * 0.7), 1.0)
		"tesouro":
			_bau(meio, 0)
			_soltar_inimigos(meio, meia, 2, 2)
		"segredo":
			_bau(meio, 1)
			_peca_solta(meio + Vector2(-2.4, 1.0), 0.9)
		"armadilha":
			for x in range(-1, 2):
				for y in range(-1, 2):
					if (x + y) % 2 == 0:
						_armadilha(meio + Vector2(x, y) * C * 0.9)
			_bau(meio + Vector2(0, -meia.y * 0.75), 0)
		"descanso":
			_ponto("fonte", meio)
			var fogo := Acervo.modelo("objetos/fire_pit")
			fogo.position = _local(meio)
			add_child(fogo)
			_luz(meio, Color("ff9a4d"), 1.4)


func _soltar_inimigos(meio: Vector2, meia: Vector2, quantos: int, a_mais := 0) -> void:
	for i in quantos:
		var p := meio + Vector2(_sorte.randf_range(-0.8, 0.8) * meia.x, _sorte.randf_range(-0.8, 0.8) * meia.y)
		inimigos.append([_fauna[_sorte.randi() % _fauna.size()], p, nivel + a_mais + _sorte.randi_range(-1, 1)])


# --- Peças -----------------------------------------------------------------------------------

func _no_chao(p: Vector2) -> Vector3:
	return Vector3(p.x, FUNDO + 0.3, p.y)


func _local(p: Vector2, y := 0.0) -> Vector3:
	return Vector3(p.x, y, p.y)


func _ponto(tipo: String, p: Vector2, extra := {}) -> void:
	pontos.append({"tipo": tipo, "onde": _no_chao(p) + Vector3.UP * 0.6, "alcance": 2.8}.merged(extra))


func _luz(p: Vector2, cor: Color, alto := 3.0) -> void:
	var luz := OmniLight3D.new()
	luz.light_color = cor
	luz.light_energy = 4.2 if not de_chefe else 6.5
	luz.omni_range = 17.0 if not de_chefe else 24.0
	luz.position = _local(p, alto)
	luz.distance_fade_enabled = true
	luz.distance_fade_begin = 42.0
	add_child(luz)


func _tocha(p: Vector2, com_luz: bool) -> void:
	var no := Pecas.criar("torch")
	no.position = _local(p, 0.0)
	no.scale = Vector3.ONE * 1.9
	add_child(no)
	if com_luz:
		_luz(p, TEMAS[tema].luz)


func _coluna(p: Vector2) -> void:
	var no := Acervo.modelo("construcoes/hall_column")
	no.position = _local(p)
	no.scale = Vector3.ONE * 1.2
	add_child(no)
	_cilindro(p, 0.9)


func _cilindro(p: Vector2, raio: float) -> void:
	var corpo := StaticBody3D.new()
	var forma := CylinderShape3D.new()
	forma.radius = raio
	forma.height = 6.0
	var colisor := CollisionShape3D.new()
	colisor.shape = forma
	corpo.position = _local(p, 3.0)
	corpo.add_child(colisor)
	add_child(corpo)


func _peca_solta(p: Vector2, escala: float) -> void:
	var nomes: Array = TEMAS[tema].pecas
	var no := Pecas.criar(nomes[_sorte.randi() % nomes.size()])
	no.position = _local(p)
	no.rotation.y = _sorte.randf() * TAU
	no.scale = Vector3.ONE * escala
	add_child(no)
	_cilindro(p, 0.7 * escala)


## Peça pequena, sem colisão, só para o chão não ficar nu.
func _enfeite(p: Vector2) -> void:
	var no := Pecas.criar(["bone_pile", "skull_a", "rubble_heap_a"][_sorte.randi() % 3])
	no.position = _local(p)
	no.rotation.y = _sorte.randf() * TAU
	no.scale = Vector3.ONE * _sorte.randf_range(0.5, 0.9)
	add_child(no)


func _bau(p: Vector2, sorte_extra: int) -> void:
	var no := Acervo.modelo("objetos/chest")
	no.position = _local(p)
	no.scale = Vector3.ONE * 1.2
	add_child(no)
	_cilindro(p, 0.6)
	_ponto("bau", p, {"no": no, "sorte": 1.4 + sorte_extra * 1.2, "aberto": false})


func _armadilha(p: Vector2) -> void:
	var no := Armadilha.new()
	no.position = _local(p, 0.02)
	no.dano = 12.0 + nivel * 3.2
	no.atraso = _sorte.randf() * Armadilha.CICLO
	add_child(no)


## Tampa o corredor com uma parede igual às outras, só que rachada.
func _parede_falsa(de: Dictionary, ate: Dictionary) -> void:
	var rumo := ((ate.meio as Vector2i) - (de.meio as Vector2i)).sign()
	var casa: Vector2i = (ate.meio as Vector2i) - rumo * 3
	var fechada := StaticBody3D.new()
	fechada.position = _local(Vector2(casa) * C, PE_DIREITO * 0.5)
	var t: Dictionary = TEMAS[tema]
	var tamanho := Vector3(C if rumo.x == 0 else 0.6, PE_DIREITO, C if rumo.y == 0 else 0.6)
	fechada.add_child(Formas.caixa(tamanho, Acervo.material(t.parede[0], 2.6, (t.parede[1] as Color).lightened(0.12))))
	for i in 3:
		var risco := Formas.caixa(Vector3(0.08, 1.3, 0.08) if rumo.x == 0 else Vector3(0.08, 1.3, 0.08), Formas.material(Color("1a1416")))
		risco.position = Vector3((i - 1) * 0.3 if rumo.x == 0 else -rumo.x * 0.32, -0.6 + i * 0.6, -rumo.y * 0.32 if rumo.x == 0 else (i - 1) * 0.3)
		risco.rotation.z = 0.5 if i % 2 else -0.4
		fechada.add_child(risco)
	var forma := BoxShape3D.new()
	forma.size = tamanho
	var colisor := CollisionShape3D.new()
	colisor.shape = forma
	fechada.add_child(colisor)
	add_child(fechada)
	_ponto("segredo", Vector2(casa) * C, {"no": fechada, "alcance": 3.2})


## Chão, paredes e teto em três malhas.
func _levantar() -> void:
	var t: Dictionary = TEMAS[tema]
	var parede := Acervo.material(t.parede[0], 2.6, t.parede[1])
	var piso := Acervo.material(t.chao[0], 2.2, t.chao[1])
	var enfeite := Acervo.material(t.parede[0], 1.7, (t.parede[1] as Color).lightened(0.22))
	var c := Construtor.new()
	var de := Vector2(INF, INF)
	var ate := Vector2(-INF, -INF)
	for casa: Vector2i in casas:
		var p := Vector2(casa) * C
		de = de.min(p)
		ate = ate.max(p)
		c.caixa(piso, Vector3(C, 0.4, C), _local(p, -0.2), Vector3.ZERO, false)
		c.caixa(parede, Vector3(C, 0.3, C), _local(p, PE_DIREITO + 0.15), Vector3.ZERO, false)
		if casa.y % 2 == 0:
			c.caixa(enfeite, Vector3(C, 0.35, 0.5), _local(p, PE_DIREITO - 0.12), Vector3.ZERO, false)
		for lado: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if casas.has(casa + lado):
				continue
			var tamanho := Vector3(0.5 if lado.x != 0 else C + 0.5, PE_DIREITO + 0.4, 0.5 if lado.y != 0 else C + 0.5)
			c.caixa(parede, tamanho, _local(p + Vector2(lado) * (C * 0.5 + 0.25), PE_DIREITO * 0.5))
			# Rodapé, cornija e pilastras quebram a parede lisa.
			var ao_longo := Vector2(absf(lado.y), absf(lado.x))
			var beira := p + Vector2(lado) * (C * 0.5 - 0.1)
			for faixa: Array in [[0.25, 0.5, 0.34], [PE_DIREITO - 0.2, 0.4, 0.44]]:
				c.caixa(enfeite, Vector3(faixa[2] if lado.x != 0 else C, faixa[1], faixa[2] if lado.y != 0 else C), _local(beira, faixa[0]), Vector3.ZERO, false)
			if (casa.x + casa.y) % 2 == 0:
				c.caixa(enfeite, Vector3(0.85, PE_DIREITO, 0.85), _local(beira + ao_longo * C * 0.5, PE_DIREITO * 0.5), Vector3.ZERO, false)
	var meio := (de + ate) * 0.5
	var largo := ate - de + Vector2.ONE * C * 2.0
	c.parede(Vector3(largo.x, 1.0, largo.y), _local(meio, -0.5))
	c.parede(Vector3(largo.x, 1.0, largo.y), _local(meio, PE_DIREITO + 0.5))
	c.terminar(self, 0.0, false)
	if not de_chefe:
		mostrar_saida()


func mostrar_saida() -> void:
	var escada := Pecas.criar("way_down")
	escada.position = Vector3(saida.x, 0, saida.z)
	escada.scale = Vector3.ONE * 1.1
	add_child(escada)
	pontos.append({"tipo": "descer", "onde": saida + Vector3.UP * 0.6, "alcance": 3.0})
