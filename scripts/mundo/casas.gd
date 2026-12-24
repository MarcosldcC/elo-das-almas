class_name Casas
## Casas em que se entra: paredes grossas, porta, janelas, telhado, móveis e cama.

const ALTO := 3.1
const PAREDE := 0.28
const VAO_PORTA := 1.36
const ALTO_PORTA := 2.3
## parede, cor; madeira; telhado, cor; laje reta em vez de duas águas.
const ESTILOS := {
	"umbraval": {"parede": ["plaster", Color("e3d2b8")], "madeira": Color("7a5638"), "telhado": ["slates", Color("9c7466")]},
	"gelo": {"parede": ["planks", Color("9a8a80")], "madeira": Color("6a5244"), "telhado": ["plaster", Color("eef4fa")]},
	"areia": {"parede": ["plaster", Color("e8c48c")], "madeira": Color("8a6038"), "telhado": ["plaster", Color("d8ac74")], "laje": true},
	"lodo": {"parede": ["planks", Color("6a5650")], "madeira": Color("4c3a34"), "telhado": ["burlap", Color("7a5e4c")]},
	"fogo": {"parede": ["dark_stone", Color("8a7a76")], "madeira": Color("4a3630"), "telhado": ["slates", Color("5a4444")]},
	"mar": {"parede": ["castle_wall", Color("8aa4c4")], "madeira": Color("5a6478"), "telhado": ["slates", Color("5a78a0")], "laje": true},
	"pedra": {"parede": ["drystone", Color("d8ccb8")], "madeira": Color("7a6248"), "telhado": ["burlap", Color("c0a070")]},
	"ceu": {"parede": ["plaster", Color("fbf2e4")], "madeira": Color("a88458"), "telhado": ["slates", Color("e0a878")]},
}


## Ergue uma casa em p (coordenadas do mundo), com a porta virada para "giro".
## uso: "lar", "estalagem", "loja" ou "forja". Anota porta e camas em mundo.pontos.
static func erguer(m: Mundo, p: Vector2, giro: float, estilo: String, uso := "lar", largura := 7.6, fundo := 6.6) -> Node3D:
	var e: Dictionary = ESTILOS[estilo]
	var raiz := Node3D.new()
	m.add_child(raiz)
	raiz.position = m.no_chao(p, 0.0)
	# Assenta no ponto mais alto da base; o alicerce cobre a diferença.
	for canto: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		raiz.position.y = maxf(raiz.position.y, m.altura(p + (canto * Vector2(largura, fundo) * 0.5).rotated(-giro)))
	raiz.position.y += 0.06
	raiz.rotation.y = giro
	var paredes := Acervo.material(e.parede[0], 2.5, e.parede[1])
	var madeira := Acervo.material("planks", 1.6, e.madeira)
	var telha := Acervo.material(e.telhado[0], 2.0, e.telhado[1])
	var pedra := Acervo.material("drystone", 2.2, Color("a89c90"))
	var c := Construtor.new()
	var mx := largura * 0.5
	var mz := fundo * 0.5
	c.caixa(pedra, Vector3(largura + 0.5, 2.4, fundo + 0.5), Vector3(0, -1.2, 0))
	c.caixa(madeira, Vector3(largura - 0.1, 0.08, fundo - 0.1), Vector3(0, 0.03, 0), Vector3.ZERO, false)
	# Degrau de pedra na entrada.
	c.caixa(pedra, Vector3(1.9, 0.9, 1.0), Vector3(0, -0.55, mz + 0.65), Vector3(0.12, 0, 0))
	# Frente com vão da porta.
	var lado := (largura - VAO_PORTA) * 0.5
	for s: float in [-1.0, 1.0]:
		_com_janela(c, paredes, madeira, Vector3(lado, ALTO, PAREDE), Vector3(s * (VAO_PORTA + lado) * 0.5, ALTO * 0.5, mz), 0.0)
		_com_janela(c, paredes, madeira, Vector3(fundo - PAREDE, ALTO, PAREDE), Vector3(s * mx, ALTO * 0.5, 0), PI * 0.5)
	c.caixa(paredes, Vector3(VAO_PORTA, ALTO - ALTO_PORTA, PAREDE), Vector3(0, (ALTO + ALTO_PORTA) * 0.5, mz))
	c.caixa(paredes, Vector3(largura, ALTO, PAREDE), Vector3(0, ALTO * 0.5, -mz))
	# Vigas aparentes.
	for x: float in [-mx, mx]:
		for z: float in [-mz, mz]:
			c.caixa(madeira, Vector3(0.36, ALTO + 0.1, 0.36), Vector3(x, ALTO * 0.5, z), Vector3.ZERO, false)
	for z: float in [-mz, mz]:
		c.caixa(madeira, Vector3(largura + 0.4, 0.26, 0.36), Vector3(0, ALTO, z), Vector3.ZERO, false)
	for s: float in [-1.0, 1.0]:
		c.caixa(madeira, Vector3(0.14, ALTO_PORTA + 0.1, 0.4), Vector3(s * (VAO_PORTA * 0.5 + 0.02), ALTO_PORTA * 0.5, mz), Vector3.ZERO, false)
	c.caixa(madeira, Vector3(VAO_PORTA + 0.4, 0.16, 0.42), Vector3(0, ALTO_PORTA + 0.06, mz), Vector3.ZERO, false)
	c.caixa(madeira, Vector3(largura, 0.14, fundo), Vector3(0, ALTO + 0.1, 0))
	if e.get("laje", false):
		c.caixa(telha, Vector3(largura + 0.6, 0.4, fundo + 0.6), Vector3(0, ALTO + 0.35, 0))
		for z: float in [-mz - 0.2, mz + 0.2]:
			c.caixa(telha, Vector3(largura + 0.6, 0.45, 0.22), Vector3(0, ALTO + 0.7, z), Vector3.ZERO, false)
	else:
		_telhado(c, telha, paredes, largura, fundo)
		c.caixa(pedra, Vector3(0.8, 2.6, 0.8), Vector3(mx * 0.55, ALTO + 1.7, -mz * 0.4), Vector3.ZERO, false)
	_mobiliar(m, c, raiz, madeira, uso, mx, mz)
	c.terminar(raiz, 620.0)
	var porta := Porta.nova(madeira, VAO_PORTA - 0.06, ALTO_PORTA - 0.05)
	raiz.add_child(porta)
	porta.position = Vector3(-VAO_PORTA * 0.5 + 0.03, 0.05, mz)
	m.pontos.append({"tipo": "porta", "onde": raiz.to_global(Vector3(0, 1.0, mz)), "alcance": 2.1, "no": porta})
	return raiz


static func _telhado(c: Construtor, telha: Material, paredes: Material, largura: float, fundo: float) -> void:
	var alto := fundo * 0.42
	var agua := Vector2(fundo * 0.5 + 0.7, alto).length()
	var inclina := atan2(alto, fundo * 0.5 + 0.7)
	for s: float in [-1.0, 1.0]:
		c.caixa(telha, Vector3(largura + 1.1, 0.2, agua + 0.12), Vector3(0, ALTO + 0.16 + alto * 0.5, s * (fundo * 0.5 + 0.7) * 0.5), Vector3(s * inclina, 0, 0))
	var empena := PrismMesh.new()
	empena.size = Vector3(fundo, alto, PAREDE)
	for s: float in [-1.0, 1.0]:
		c.juntar(paredes, empena, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(s * largura * 0.5, ALTO + 0.12 + alto * 0.5, 0)))


## Parede com um vão de janela no meio, quando ela é larga o bastante.
static func _com_janela(c: Construtor, material: Material, madeira: Material, tamanho: Vector3, onde: Vector3, giro: float) -> void:
	const VAO := Vector2(1.0, 1.0)
	const PEITORIL := 1.15
	if tamanho.x < 2.2:
		c.caixa(material, tamanho, onde, Vector3(0, giro, 0))
		return
	var base := Basis(Vector3.UP, giro)
	var lateral := (tamanho.x - VAO.x) * 0.5
	for s: float in [-1.0, 1.0]:
		c.caixa(material, Vector3(lateral, tamanho.y, tamanho.z), onde + base * Vector3(s * (VAO.x + lateral) * 0.5, 0, 0), Vector3(0, giro, 0))
		c.caixa(madeira, Vector3(0.1, VAO.y + 0.1, tamanho.z + 0.1), onde + base * Vector3(s * VAO.x * 0.5, PEITORIL + VAO.y * 0.5 - tamanho.y * 0.5, 0), Vector3(0, giro, 0), false)
	c.caixa(material, Vector3(VAO.x, PEITORIL, tamanho.z), onde + Vector3(0, PEITORIL * 0.5 - tamanho.y * 0.5, 0), Vector3(0, giro, 0))
	var acima := tamanho.y - PEITORIL - VAO.y
	c.caixa(material, Vector3(VAO.x, acima, tamanho.z), onde + Vector3(0, tamanho.y * 0.5 - acima * 0.5, 0), Vector3(0, giro, 0))
	c.caixa(madeira, Vector3(VAO.x + 0.2, 0.1, tamanho.z + 0.24), onde + Vector3(0, PEITORIL - tamanho.y * 0.5, 0), Vector3(0, giro, 0), false)
	c.caixa(madeira, Vector3(0.06, VAO.y, 0.08), onde + Vector3(0, PEITORIL + VAO.y * 0.5 - tamanho.y * 0.5, 0), Vector3(0, giro, 0))


static func _mobiliar(m: Mundo, c: Construtor, raiz: Node3D, madeira: Material, uso: String, mx: float, mz: float) -> void:
	var luz := OmniLight3D.new()
	luz.light_color = Color("ffbf7a")
	luz.light_energy = 3.0
	luz.omni_range = maxf(mx, mz) * 1.9
	luz.position = Vector3(0, 2.3, 0)
	luz.distance_fade_enabled = true
	luz.distance_fade_begin = 26.0
	raiz.add_child(luz)
	var tapete := Acervo.material("burlap", 0.8, Color("8a3038"))
	c.caixa(tapete, Vector3(2.4, 0.03, 1.6), Vector3(0, 0.09, 0.2), Vector3.ZERO, false)
	# Prateleira com potes na parede do fundo.
	for y: float in [1.35, 1.95]:
		c.caixa(madeira, Vector3(1.8, 0.07, 0.34), Vector3(0.2, y, -mz + 0.32), Vector3.ZERO, false)
	for i in 3:
		_movel(raiz, ["jug", "pot", "basket"][i], Vector3(-0.4 + i * 0.6, 1.39, -mz + 0.34), i * 1.3, 0.55)
	match uso:
		"estalagem":
			for i in 3:
				_cama(m, c, raiz, Vector3(-mx + 1.25 + i * 2.3, 0, -mz + 1.35))
			_mesa(raiz, Vector3(mx - 1.6, 0, mz - 1.7))
			_mesa(raiz, Vector3(-mx + 1.7, 0, mz - 1.7))
		"loja":
			c.caixa(madeira, Vector3(mx * 1.3, 1.02, 0.6), Vector3(-0.2, 0.51, -mz * 0.3))
			for i in 4:
				_movel(raiz, ["crate_a", "barrel", "crate_b", "cask"][i], Vector3(-mx + 0.7 + (i % 2) * 0.95, 0.06, mz - 0.8 - (i >> 1) * 1.0), i * 0.8, 0.85)
			_movel(raiz, "chest", Vector3(mx - 0.9, 0.06, -mz + 0.8), -0.4, 0.9)
		_:
			_cama(m, c, raiz, Vector3(-mx + 1.2, 0, -mz + 1.35))
			_mesa(raiz, Vector3(mx - 1.6, 0, 0.2))
			_movel(raiz, "barrel", Vector3(mx - 0.6, 0.06, -mz + 0.7), 0.4, 0.85)
			_movel(raiz, "crate_a", Vector3(-mx + 0.7, 0.06, mz - 0.7), 0.2, 0.8)


static func _cama(m: Mundo, c: Construtor, raiz: Node3D, onde: Vector3) -> void:
	var madeira := Acervo.material("planks", 1.2, Color("6a4a30"))
	c.caixa(madeira, Vector3(1.25, 0.34, 2.15), onde + Vector3(0, 0.22, 0))
	c.caixa(madeira, Vector3(1.3, 1.0, 0.12), onde + Vector3(0, 0.5, -1.08), Vector3.ZERO, false)
	c.caixa(Acervo.material("burlap", 0.7, Color("e8dcc8")), Vector3(1.12, 0.2, 2.0), onde + Vector3(0, 0.47, 0), Vector3.ZERO, false)
	c.caixa(Acervo.material("burlap", 0.7, Color("8a2e38")), Vector3(1.18, 0.1, 1.3), onde + Vector3(0, 0.58, 0.36), Vector3.ZERO, false)
	c.caixa(Acervo.material("plaster", 0.8, Color("f6efe2")), Vector3(0.8, 0.16, 0.42), onde + Vector3(0, 0.62, -0.75), Vector3.ZERO, false)
	m.pontos.append({"tipo": "cama", "onde": raiz.to_global(onde + Vector3(0, 0.6, 0)), "alcance": 2.0, "giro": raiz.rotation.y})


static func _mesa(raiz: Node3D, onde: Vector3) -> void:
	_movel(raiz, "table", onde + Vector3(0, 0.06, 0), 0.0, 1.0)
	for s: float in [-1.0, 1.0]:
		_movel(raiz, "stool", onde + Vector3(s * 0.95, 0.06, 0.1), s, 1.0)


static func _movel(raiz: Node3D, nome: String, onde: Vector3, giro: float, escala: float) -> void:
	var no := Acervo.modelo("objetos/" + nome)
	no.position = onde
	no.rotation.y = giro
	no.scale = Vector3.ONE * escala
	raiz.add_child(no)
	for malha: Node in no.find_children("*", "MeshInstance3D", true, false):
		(malha as MeshInstance3D).visibility_range_end = 45.0
		(malha as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
