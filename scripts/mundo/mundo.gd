class_name Mundo
extends Node3D
## Constrói Umbraval: relevo, céu, vegetação, água, lava e as seis regiões.

const LADO := 312.0
const PASSO := 1.5
const LADO_MAPA := 290.0
const NIVEL_AGUA := -1.5
const ARVORES := 760
const CAPIM := 52000
const PEDRAS := 230
## Covas no terreno: centro, forma, giro, profundidade.
const BACIAS := [
	{"centro": Vector2(-78, 34), "forma": Vector2(12, 19), "giro": 0.35, "fundo": 5.0, "tipo": "agua"},
	{"centro": Vector2(-76, -72), "forma": Vector2(6, 9), "giro": 0.7, "fundo": 3.0, "tipo": "lava"},
	{"centro": Vector2(-43, -54), "forma": Vector2(8, 4), "giro": 0.5, "fundo": 2.6, "tipo": "lava"},
	{"centro": Vector2(-56, -86), "forma": Vector2(11, 5), "giro": -0.2, "fundo": 3.0, "tipo": "lava"},
]
const NIVEL_LAVA := -0.75
const OUTONO := [Color("d98a3a"), Color("e0a34c"), Color("c96a30"), Color("dba850"), Color("b8582f"), Color("cf8436"), Color("a8402c")]
const DOURADO := [Color("dba23c"), Color("e0b456"), Color("cf8a34")]
const CONIFERA := [Color("9a6a3a"), Color("8a5a38"), Color("a87c44"), Color("6f5a4c")]
const PALHA := [Color("c9a560"), Color("b98a4c"), Color("d1b377"), Color("a8763f")]

var fogueiras: Array[Vector3] = []
var _ruido := Regioes.ruido()
var _sorte := RandomNumberGenerator.new()
var _barreira: Node3D
var _nevoa: NoiseTexture2D
var _ambiente: Environment
var _sol: DirectionalLight3D


func _ready() -> void:
	_sorte.seed = 2026
	_nevoa = _textura_ruido()
	_criar_luz()
	_criar_relevo()
	_criar_arvores()
	_criar_vegetacao()
	_criar_pedras()
	_criar_refugio()
	_criar_lago()
	_criar_cemiterio()
	_criar_caldeira()
	_criar_trono()
	_criar_estradas()
	for ponto: Vector2 in Regioes.FOGUEIRAS:
		_criar_fogueira(ponto)
	aplicar_qualidade()


## Ajusta sombras, luz indireta e resolução 3D ao nível escolhido no menu.
func aplicar_qualidade() -> void:
	var q := Jogo.qualidade
	_ambiente.ssil_enabled = q == 0
	_ambiente.ssao_enabled = q < 2
	_sol.directional_shadow_max_distance = [110.0, 80.0, 50.0][q]
	get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if q > 0 else Viewport.SCALING_3D_MODE_BILINEAR
	get_viewport().scaling_3d_scale = [1.0, 0.8, 0.62][q]
	get_viewport().msaa_3d = Viewport.MSAA_4X if q == 0 else (Viewport.MSAA_2X if q == 1 else Viewport.MSAA_DISABLED)


## Altura do chão em qualquer ponto do plano XZ.
func altura(p: Vector2) -> float:
	var h := _ruido.get_noise_2dv(p) * 8.5 + _ruido.get_noise_2dv(p * 3.3) * 1.5
	h *= smoothstep(1.5, 13.0, Regioes.distancia_do_caminho(p)) * 0.72 + 0.28
	for regiao: Dictionary in Regioes.LISTA:
		if regiao.centro != Regioes.BOSQUE:
			h *= smoothstep(0.8, 1.6, Regioes.dentro(regiao, p)) * 0.93 + 0.07
	for bacia: Dictionary in BACIAS:
		h -= float(bacia.fundo) * (1.0 - smoothstep(0.35, 1.1, _na_bacia(bacia, p)))
	var fora := p.length() - Regioes.limite(p)
	if fora > -10.0:
		var crista := 1.0 - absf(_ruido.get_noise_2dv(p * 1.5 + Vector2(90, 0))) * 1.7
		h += smoothstep(-10.0, 26.0, fora) * (21.0 + crista * 22.0 + _ruido.get_noise_2dv(p * 5.0) * 4.0)
	return h + _ruido.get_noise_2dv(p * 9.0) * 0.14


func no_chao(p: Vector2, acima := 0.0) -> Vector3:
	return Vector3(p.x, altura(p) + acima, p.y)


## Fotografa o mundo de cima, uma vez, para servir de mapa.
func fotografar_mapa() -> Texture2D:
	var estudio := SubViewport.new()
	estudio.size = Vector2i(1400, 1400)
	estudio.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(estudio)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = LADO_MAPA
	camera.far = 400.0
	camera.rotation_degrees.x = -90
	camera.position.y = 200
	var claro := Environment.new()
	claro.background_mode = Environment.BG_COLOR
	claro.background_color = Color("2a211d")
	claro.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	claro.ambient_light_color = Color("fff0dc")
	claro.ambient_light_energy = 0.5
	claro.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	camera.environment = claro
	estudio.add_child(camera)
	return estudio.get_texture()


func mostrar_barreira(visivel: bool) -> void:
	if is_instance_valid(_barreira):
		_barreira.visible = visivel


func abrir_trono() -> void:
	if not is_instance_valid(_barreira):
		return
	var some := create_tween()
	some.tween_property(_barreira, "scale:y", 0.01, 1.2)
	some.tween_callback(_barreira.queue_free)


func _na_bacia(bacia: Dictionary, p: Vector2) -> float:
	var forma: Vector2 = bacia.forma
	return ((p - bacia.centro).rotated(-float(bacia.giro)) / forma).length() + _ruido.get_noise_2dv(p * 3.0) * 0.45


func _em_bacia(p: Vector2, folga := 1.15) -> bool:
	for bacia: Dictionary in BACIAS:
		if _na_bacia(bacia, p) < folga:
			return true
	return false


# --- Luz e céu -------------------------------------------------------------------

func _textura_ruido() -> NoiseTexture2D:
	var ruido := FastNoiseLite.new()
	ruido.seed = 11
	ruido.frequency = 0.012
	ruido.fractal_octaves = 5
	var textura := NoiseTexture2D.new()
	textura.width = 512
	textura.height = 512
	textura.seamless = true
	textura.generate_mipmaps = true
	textura.noise = ruido
	return textura


func _criar_luz() -> void:
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-31, 138, 0)
	sol.light_color = Color("ffd2a1")
	sol.light_energy = 2.3
	sol.light_angular_distance = 0.6
	sol.shadow_enabled = true
	sol.shadow_blur = 1.2
	sol.directional_shadow_max_distance = 110.0
	sol.directional_shadow_blend_splits = true
	add_child(sol)
	var pintura := ShaderMaterial.new()
	pintura.shader = load("res://sombreadores/ceu.gdshader")
	pintura.set_shader_parameter("ruido", _nevoa)
	var a := Environment.new()
	a.background_mode = Environment.BG_SKY
	a.sky = Sky.new()
	a.sky.sky_material = pintura
	a.sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	a.sky.radiance_size = Sky.RADIANCE_SIZE_256
	a.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	a.ambient_light_energy = 1.15
	a.tonemap_mode = Environment.TONE_MAPPER_AGX
	a.tonemap_exposure = 1.18
	a.glow_enabled = true
	a.glow_intensity = 0.45
	a.glow_bloom = 0.03
	a.glow_hdr_threshold = 1.15
	a.ssao_enabled = true
	a.ssao_radius = 1.4
	a.ssao_intensity = 2.2
	a.ssil_enabled = true
	a.ssil_intensity = 0.7
	a.fog_enabled = true
	a.fog_light_color = Color("b9bccb")
	a.fog_density = 0.0017
	a.fog_aerial_perspective = 0.35
	a.fog_sky_affect = 0.05
	a.fog_sun_scatter = 0.18
	a.adjustment_enabled = true
	a.adjustment_contrast = 1.08
	a.adjustment_saturation = 1.12
	var no := WorldEnvironment.new()
	no.environment = a
	add_child(no)
	_ambiente = a
	_sol = sol


# --- Relevo ------------------------------------------------------------------------

func _criar_relevo() -> void:
	var n := int(LADO / PASSO)
	var linha := n + 1
	var pontos := PackedVector3Array()
	var normais := PackedVector3Array()
	var cores := PackedColorArray()
	var extra := PackedVector2Array()
	var indices := PackedInt32Array()
	for z in linha:
		for x in linha:
			var p := Vector2(x, z) * PASSO - Vector2.ONE * LADO * 0.5
			pontos.append(Vector3(p.x, altura(p), p.y))
			cores.append(_superficie(p))
			extra.append(Vector2(1.0 - smoothstep(0.75, 1.5, Regioes.dentro(Regioes.LISTA[3], p)), 0))
	for z in linha:
		for x in linha:
			var i := z * linha + x
			var dx := pontos[i + (1 if x < n else 0)] - pontos[i - (1 if x > 0 else 0)]
			var dz := pontos[i + (linha if z < n else 0)] - pontos[i - (linha if z > 0 else 0)]
			normais.append(dz.cross(dx).normalized())
			if x < n and z < n:
				indices.append_array(PackedInt32Array([i, i + 1, i + linha, i + 1, i + linha + 1, i + linha]))
	var partes := []
	partes.resize(Mesh.ARRAY_MAX)
	partes[Mesh.ARRAY_VERTEX] = pontos
	partes[Mesh.ARRAY_NORMAL] = normais
	partes[Mesh.ARRAY_COLOR] = cores
	partes[Mesh.ARRAY_TEX_UV2] = extra
	partes[Mesh.ARRAY_INDEX] = indices
	var uv := PackedVector2Array()
	uv.resize(pontos.size())
	for i in pontos.size():
		uv[i] = Vector2(pontos[i].x, pontos[i].z) * 0.2
	partes[Mesh.ARRAY_TEX_UV] = uv
	var tangentes := PackedFloat32Array()
	for i in pontos.size():
		var t := Vector3.RIGHT.slide(normais[i]).normalized()
		tangentes.append_array(PackedFloat32Array([t.x, t.y, t.z, 1.0]))
	partes[Mesh.ARRAY_TANGENT] = tangentes
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, partes)
	var material := ShaderMaterial.new()
	material.shader = load("res://sombreadores/terreno.gdshader")
	material.set_shader_parameter("ruido", _nevoa)
	var fotos := {"mata": "forest", "trilha": "trail", "rocha": "lichen_rock", "lama": "mud", "piso": "flagstone"}
	for nome: String in fotos:
		material.set_shader_parameter(nome + "_c", load(Acervo.TEXTURAS % [fotos[nome], "color"]))
		material.set_shader_parameter(nome + "_n", load(Acervo.TEXTURAS % [fotos[nome], "normal"]))
	var chao := Formas.malha(malha, material)
	add_child(chao)
	chao.create_trimesh_collision()


func _superficie(p: Vector2) -> Color:
	var trilha := 1.0 - smoothstep(1.2, 3.8, Regioes.distancia_do_caminho(p))
	trilha = maxf(trilha, (1.0 - smoothstep(0.35, 0.95, Regioes.dentro(Regioes.LISTA[0], p))) * 0.8)
	var basalto := 1.0 - smoothstep(0.85, 1.45, Regioes.dentro(Regioes.LISTA[4], p))
	var lama := 1.0 - smoothstep(0.95, 1.7, _na_bacia(BACIAS[0], p))
	var c: Vector2 = Regioes.TRONO
	var dentro := maxf(absf(p.x - c.x) / 18.0, absf(p.y - c.y) / 20.0)
	var piso := 1.0 - smoothstep(0.85, 1.12, dentro)
	return Color(trilha * (1.0 - basalto * 0.7), basalto, lama, piso)


# --- Vegetação ------------------------------------------------------------------------

func _criar_arvores() -> void:
	var especies := {
		"carvalho": [["CommonTree_1", "CommonTree_2", "CommonTree_3", "CommonTree_4", "CommonTree_5"], OUTONO, Vector2(1.0, 1.75)],
		"betula": [["Birch_1", "Birch_2", "Birch_3", "Birch_4", "Birch_5"], DOURADO, Vector2(0.65, 1.0)],
		"pinheiro": [["Pine_1", "Pine_2", "Pine_3", "Pine_4", "Pine_5"], CONIFERA, Vector2(1.1, 2.1)],
		"antiga": [["TwistedTree_1", "TwistedTree_2"], [Color("b8382c"), Color("a63a34")], Vector2(0.6, 0.85)],
		"seca": [["DeadTree_1", "DeadTree_2", "DeadTree_3"], [Color.WHITE], Vector2(0.55, 1.0)],
	}
	var lugares := {}
	var corpo := StaticBody3D.new()
	add_child(corpo)
	var tronco := CylinderShape3D.new()
	tronco.radius = 0.5
	tronco.height = 6.0
	var ocupados: Array[Vector2] = []
	var tentativas := 0
	while ocupados.size() < ARVORES and tentativas < ARVORES * 14:
		tentativas += 1
		var p := Vector2(_sorte.randf_range(-138, 138), _sorte.randf_range(-138, 138))
		var fora := p.length() - Regioes.limite(p)
		if fora > 14.0 or Regioes.distancia_do_caminho(p) < 4.6 or not _livre(p) or _em_bacia(p):
			continue
		# As árvores nascem em grupos, com clareiras entre eles.
		if _ruido.get_noise_2dv(p * 2.4 + Vector2(40, 7)) < _sorte.randf_range(-0.45, 0.25):
			continue
		if ocupados.any(func(o: Vector2) -> bool: return o.distance_squared_to(p) < 7.0):
			continue
		var especie := _especie(p, fora)
		if especie == "":
			continue
		var ficha: Array = especies[especie]
		var malha: String = ficha[0][_sorte.randi() % ficha[0].size()]
		var escala := _sorte.randf_range(ficha[2].x, ficha[2].y)
		var inclina := Basis.from_euler(Vector3(_sorte.randf_range(-0.05, 0.05), _sorte.randf() * TAU, _sorte.randf_range(-0.05, 0.05)))
		var tom: Color = ficha[1][_sorte.randi() % ficha[1].size()]
		_anotar(lugares, malha, p, Transform3D(inclina.scaled(Vector3.ONE * escala), no_chao(p, -0.15)), tom.darkened(_sorte.randf() * 0.22))
		ocupados.append(p)
		if fora < 4.0:
			var colisor := CollisionShape3D.new()
			colisor.shape = tronco
			colisor.position = no_chao(p, 2.5)
			corpo.add_child(colisor)
	_plantar(lugares, 0.05, false, 0.0)


func _especie(p: Vector2, fora: float) -> String:
	if Regioes.dentro(Regioes.LISTA[4], p) < 1.7:
		return "seca" if _sorte.randf() < 0.35 else ""
	if Regioes.dentro(Regioes.LISTA[3], p) < 1.35:
		return "seca" if _sorte.randf() < 0.7 else ""
	if fora > -6.0:
		return "pinheiro"
	var mancha := _ruido.get_noise_2dv(p * 1.1 + Vector2(200, 0))
	if mancha > 0.22:
		return "pinheiro"
	if mancha < -0.2:
		return "betula"
	return "antiga" if _sorte.randf() < 0.05 else "carvalho"


## Clareiras ficam livres; na mata as árvores entram, menos no miolo.
func _livre(p: Vector2) -> bool:
	for regiao: Dictionary in Regioes.LISTA:
		var folga := 0.4 if regiao.centro == Regioes.BOSQUE else 1.02
		if Regioes.dentro(regiao, p) < folga:
			return false
	return true


func _criar_vegetacao() -> void:
	var capim := {}
	var baixos := {}
	for i in CAPIM:
		var p := Vector2(_sorte.randf_range(-125, 125), _sorte.randf_range(-125, 125))
		if p.length() > Regioes.limite(p) + 5.0 or Regioes.distancia_do_caminho(p) < 2.4 or _em_bacia(p, 1.0):
			continue
		if Regioes.dentro(Regioes.LISTA[4], p) < 1.25 or Regioes.dentro(Regioes.LISTA[5], p) < 1.0 or Regioes.dentro(Regioes.LISTA[0], p) < 0.75:
			continue
		var mancha := _ruido.get_noise_2dv(p * 4.0 + Vector2(0, 60))
		if mancha < -0.18:
			continue
		var cemiterio := Regioes.dentro(Regioes.LISTA[3], p) < 1.1
		var tom: Color = PALHA[_sorte.randi() % PALHA.size()]
		if cemiterio:
			tom = tom.lerp(Color("8f8478"), 0.75)
		var base := Basis(Vector3.UP, _sorte.randf() * TAU).scaled(Vector3.ONE * _sorte.randf_range(0.28, 0.62))
		var t := Transform3D(base, no_chao(p, -0.03))
		var sorteio := _sorte.randf()
		if sorteio < 0.86:
			_anotar(capim, "Grass_Common_Short", p, t, tom)
		elif sorteio < 0.94:
			_anotar(capim, "Grass_Wide_Short", p, t, tom.lerp(Color("9a5a34"), 0.35))
		elif sorteio < 0.972:
			_anotar(capim, "Grass_Wispy_Tall", p, t, tom)
		elif sorteio < 0.98 and mancha > 0.1:
			_anotar(capim, "Grass_Wheat", p, t, tom.lightened(0.1))
		elif sorteio < 0.992 and not cemiterio:
			_anotar(baixos, "Fern_1", p, t.scaled_local(Vector3.ONE * 1.8), Color("a85f2e").lerp(Color("c98a3c"), _sorte.randf()))
		elif not cemiterio and _livre(p):
			var arbusto := "Bush_Common" if _sorte.randf() < 0.6 else "Bush_Large"
			_anotar(baixos, arbusto, p, t.scaled_local(Vector3.ONE * _sorte.randf_range(1.2, 2.0)), OUTONO[_sorte.randi() % OUTONO.size()].darkened(0.15))
	_plantar(capim, 0.16, true, 46.0)
	_plantar(baixos, 0.05, true, 95.0)


## Agrupa por bloco do mapa, para a placa de vídeo descartar o que está fora da tela.
func _anotar(lugares: Dictionary, malha: String, p: Vector2, onde: Transform3D, tom: Color) -> void:
	var chave := [malha, Vector2i((p / 44.0).floor())]
	if not lugares.has(chave):
		lugares[chave] = []
	lugares[chave].append([onde, tom.srgb_to_linear()])


func _plantar(lugares: Dictionary, vento: float, rasteiro: bool, alcance: float) -> void:
	var vestidas := {}
	for chave: Array in lugares:
		if not vestidas.has(chave[0]):
			vestidas[chave[0]] = _vestir_planta(chave[0], vento, rasteiro)
		var lista: Array = lugares[chave]
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.use_colors = true
		multi.mesh = vestidas[chave[0]]
		multi.instance_count = lista.size()
		for i in lista.size():
			multi.set_instance_transform(i, lista[i][0])
			multi.set_instance_color(i, lista[i][1])
		var no := MultiMeshInstance3D.new()
		no.multimesh = multi
		# As copas são cartelas: simplificar cedo demais as rasga.
		no.lod_bias = 5.0
		if rasteiro:
			no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			no.visibility_range_end = alcance
			no.visibility_range_end_margin = 10.0
			no.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		add_child(no)


func _vestir_planta(nome: String, vento: float, rasteiro: bool) -> Mesh:
	var malha := Acervo.malha_natural(nome).duplicate() as Mesh
	for i in malha.get_surface_count():
		var original := malha.surface_get_material(i) as StandardMaterial3D
		if original == null:
			continue
		if original.resource_name.begins_with("Bark"):
			var casca := original.duplicate() as StandardMaterial3D
			casca.vertex_color_use_as_albedo = false
			casca.albedo_color = Color("a39a90") if original.resource_name != "Bark_Birch" else Color("d8d0c4")
			malha.surface_set_material(i, casca)
			continue
		if original.resource_name.begins_with("Rock"):
			malha.surface_set_material(i, Acervo.material("lichen_rock", 2.6, Color("b5a596")))
			continue
		var folha := ShaderMaterial.new()
		folha.shader = load("res://sombreadores/folhagem.gdshader")
		folha.set_shader_parameter("desenho", original.albedo_texture)
		folha.set_shader_parameter("vento", vento)
		folha.set_shader_parameter("capim", nome.begins_with("Grass"))
		folha.set_shader_parameter("arbusto", rasteiro and not nome.begins_with("Grass"))
		malha.surface_set_material(i, folha)
	return malha


func _criar_pedras() -> void:
	var lugares := {}
	var nomes := ["Rock_Medium_1", "Rock_Medium_2", "Rock_Medium_3", "Rock_Medium_4", "Rock_Big_1", "Rock_Big_2"]
	for i in PEDRAS:
		var p := Vector2(_sorte.randf_range(-130, 130), _sorte.randf_range(-130, 130))
		var fora := p.length() - Regioes.limite(p)
		if fora > 12.0 or Regioes.distancia_do_caminho(p) < 4.5 or not _livre(p) or _em_bacia(p):
			continue
		var grande := fora > -5.0 or _sorte.randf() < 0.12
		var nome: String = nomes[_sorte.randi_range(4, 5) if grande else _sorte.randi_range(0, 3)]
		var escala := _sorte.randf_range(0.35, 0.95)
		var base := Basis.from_euler(Vector3(_sorte.randf_range(-0.2, 0.2), _sorte.randf() * TAU, _sorte.randf_range(-0.2, 0.2))).scaled(Vector3.ONE * escala)
		_anotar(lugares, nome, p, Transform3D(base, no_chao(p, -0.35 * escala)), Color.WHITE)
		if fora < 2.0:
			_obstaculo(no_chao(p, 1.0), (1.9 if grande else 1.2) * escala, 4.0)
	_plantar(lugares, 0.0, false, 0.0)


func _obstaculo(posicao: Vector3, raio: float, alto: float) -> void:
	var corpo := StaticBody3D.new()
	var colisor := CollisionShape3D.new()
	var forma := CylinderShape3D.new()
	forma.radius = raio
	forma.height = alto
	colisor.shape = forma
	corpo.add_child(colisor)
	corpo.position = posicao
	add_child(corpo)


# --- Peças ------------------------------------------------------------------------------------

## Coloca um modelo apoiado no chão. "solido" cria colisão com a forma dele.
func _por(caminho: String, p: Vector2, giro := 0.0, escala := 1.0, solido := true, acima := 0.0) -> Node3D:
	var no := Acervo.modelo(caminho)
	no.position = no_chao(p, acima)
	no.rotation.y = giro
	no.scale = Vector3.ONE * escala
	add_child(no)
	if solido:
		for malha: Node in no.find_children("*", "MeshInstance3D", true, false):
			(malha as MeshInstance3D).create_trimesh_collision()
	return no


## Fileira de peças iguais entre dois pontos, sorteando entre os modelos dados.
func _fileira(modelos: Array, a: Vector2, b: Vector2, passo: float, escala := 1.0, folga := 0.0) -> void:
	var d := (b - a).normalized()
	var quantas := maxi(int(roundf(a.distance_to(b) / passo)), 1)
	for i in quantas:
		var p := a.lerp(b, (i + 0.5) / quantas)
		if folga > 0.0 and Regioes.distancia_do_caminho(p) < folga:
			continue
		_por(modelos[_sorte.randi() % modelos.size()], p, -d.angle(), escala, true, -0.12)


func _parede_invisivel(a: Vector2, b: Vector2) -> void:
	var corpo := StaticBody3D.new()
	var colisor := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = Vector3(a.distance_to(b), 12.0, 0.6)
	colisor.shape = forma
	corpo.add_child(colisor)
	var meio := (a + b) * 0.5
	corpo.position = no_chao(meio, 4.0)
	corpo.rotation.y = -(b - a).angle()
	add_child(corpo)


func _luz(posicao: Vector3, cor: Color, energia: float, alcance: float) -> void:
	var luz := OmniLight3D.new()
	luz.light_color = cor
	luz.light_energy = energia
	luz.omni_range = alcance
	luz.position = posicao
	luz.distance_fade_enabled = true
	luz.distance_fade_begin = 55.0
	add_child(luz)


func _superficie_liquida(bacia: Dictionary, sombreador: String, y: float) -> void:
	var material := ShaderMaterial.new()
	material.shader = load("res://sombreadores/%s.gdshader" % sombreador)
	material.set_shader_parameter("ruido", _nevoa)
	var forma := PlaneMesh.new()
	forma.size = bacia.forma * 3.0
	var lamina := Formas.malha(forma, material)
	lamina.position = Vector3(bacia.centro.x, y, bacia.centro.y)
	lamina.rotation.y = -float(bacia.giro)
	lamina.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lamina)


func _particulas(posicao: Vector3, cor: Color, extensao: Vector3, quantidade: int, tamanho := 0.05) -> void:
	var p := Efeitos._particulas(cor, quantidade, 6.0)
	(p.mesh as QuadMesh).size = Vector2.ONE * tamanho * 2.4
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = extensao
	p.gravity = Vector3(0.12, 0.25, 0.05)
	p.initial_velocity_max = 0.5
	p.spread = 180.0
	p.preprocess = 6.0
	p.position = posicao
	add_child(p)
	p.emitting = true


# --- Regiões --------------------------------------------------------------------------------

func _criar_refugio() -> void:
	for casa: Array in [["house_a", Vector2(-14, 84), 0.6], ["house_b", Vector2(-3, 90), 0.05], ["house_a", Vector2(10, 91), -0.35],
			["house_b", Vector2(-19, 73), 1.45], ["hut_patched", Vector2(18, 70), -1.9]]:
		_por("construcoes/" + casa[0], casa[1], float(casa[2]), 1.15, true, -0.1)
	_por("construcoes/shelter", Vector2(15, 81), -1.35, 1.35)
	_por("construcoes/brazier", Vector2(12.6, 82.6), 0.3, 1.1)
	_luz(no_chao(Vector2(12.6, 82.6), 2.0), Color("ff8a3c"), 3.0, 10.0)
	_por("objetos/stump", Vector2(12.2, 78.4), 0.0, 0.9)
	_por("construcoes/stall", Vector2(8, 66), 2.8, 1.1)
	_por("construcoes/sunken_cart", Vector2(-9, 64), 0.7)
	_por("construcoes/bench", Vector2(-2.4, 74.4), 0.9)
	_por("construcoes/bench", Vector2(4.2, 74), -0.8)
	for item: Array in [["barrel", 14.2, 77.2], ["barrel", 15.0, 76.6], ["cask", -8.6, 86], ["crate_a", 9.8, 64.4], ["crate_b", 6.0, 64.2],
			["basket", 7.0, 67.4], ["bucket", -15, 78.4], ["crate_a", -16.2, 78], ["jug", 9.2, 67.6], ["pot", -6.2, 86.6], ["chest", 16.4, 73.4],
			["dead_log", -20, 66], ["barrel", 4.8, 87.4]]:
		_por("objetos/" + item[0], Vector2(item[1], item[2]), _sorte.randf() * TAU)
	for p: Vector2 in [Vector2(3, 58), Vector2(9, 60.5), Vector2(-9, 77), Vector2(6.4, 83.5)]:
		_por("construcoes/post_lantern_lit", p, _sorte.randf() * TAU)
		_luz(no_chao(p, 3.0), Color("ffbe78"), 2.2, 10.0)
	var muro := ["construcoes/drystone_a", "construcoes/drystone_b", "construcoes/drystone_low", "construcoes/drystone_gap"]
	var cerca := [Vector2(-25, 80), Vector2(-24, 67), Vector2(-14, 60), Vector2(-3, 58), Vector2(12, 59), Vector2(24, 65), Vector2(25, 78), Vector2(19, 91)]
	for i in cerca.size() - 1:
		_fileira(muro, cerca[i], cerca[i + 1], 4.0, 1.0, 4.4)
	_particulas(no_chao(Regioes.REFUGIO, 3.0), Color("ffc78a"), Vector3(20, 3, 16), 30)


func _criar_lago() -> void:
	_superficie_liquida(BACIAS[0], "agua", NIVEL_AGUA)
	for i in 46:
		var p: Vector2 = BACIAS[0].centro + Vector2.from_angle(_sorte.randf() * TAU) * _sorte.randf_range(9, 24)
		var margem := _na_bacia(BACIAS[0], p)
		if margem > 0.72 and margem < 1.12 and Regioes.distancia_do_caminho(p) > 3.0:
			_por("construcoes/reeds", p, _sorte.randf() * TAU, _sorte.randf_range(0.8, 1.4), false)
	_por("construcoes/bridge_broken", Vector2(-67.5, 30), 2.7, 1.5)
	_por("construcoes/waypoint_circle", Vector2(-58, -6), 0.4, 1.5)
	_por("objetos/dead_tree_a", Vector2(-62, 34), 1.2, 1.4)
	_por("objetos/dead_log", Vector2(-71, 14), 0.4, 1.5)
	_por("construcoes/cairn", Vector2(-55, 16), 0.0, 1.0)
	for d: Array in [[-79, 6, 1.6], [-76, -1, 1.1], [-54, -2, 1.3], [-66, 38, 1.2]]:
		_por("objetos/boulder_large", Vector2(d[0], d[1]), _sorte.randf() * TAU, d[2], true, -0.2)
	_particulas(Vector3(-78, 0.2, 34), Color("a8d4ff"), Vector3(14, 1.6, 18), 45)


func _criar_cemiterio() -> void:
	var lapides := ["gravestone", "grave_cross", "grave_slab", "gravestone"]
	for coluna in 7:
		for linha in 6:
			var p := Vector2(49.5 + coluna * 5.2, 5.0 + linha * 5.0) + Vector2(_sorte.randf_range(-0.7, 0.7), _sorte.randf_range(-0.6, 0.6))
			if Regioes.distancia_do_caminho(p) < 2.8 or _sorte.randf() < 0.2:
				continue
			var pedra := _por("construcoes/" + lapides[_sorte.randi() % 4], p, _sorte.randf_range(-0.2, 0.2), _sorte.randf_range(0.9, 1.25), true, -0.05)
			pedra.rotation.x = _sorte.randf_range(-0.14, 0.14)
			if _sorte.randf() < 0.5:
				_por("construcoes/grave_mound", p + Vector2(0, 1.5), PI * 0.5, 0.9, false)
	_por("construcoes/crypt", Vector2(71, -19), 0.0, 2.6)
	_por("construcoes/statue_base", Vector2(78, -9), -0.6, 1.1)
	_por("objetos/statue", Vector2(78, -9), -0.6, 1.3, false, 1.5)
	_por("construcoes/obelisk", Vector2(62, -13), 0.2, 1.7)
	_por("construcoes/coffin", Vector2(64, 3.4), 0.6)
	_por("construcoes/coffin", Vector2(79, 18), 1.9)
	_por("construcoes/shrine", Vector2(51.5, 2.5), 0.9, 1.1)
	_por("construcoes/still_figure_bowed", Vector2(83, 15), -1.5, 1.05)
	for p: Vector2 in [Vector2(67, -13.5), Vector2(75, -13.5), Vector2(47, 27)]:
		_por("construcoes/brazier", p)
		_luz(no_chao(p, 2.0), Color("ff9a5a"), 2.6, 9.0)
	var grade := ["construcoes/iron_fence", "construcoes/iron_fence", "construcoes/iron_fence", "construcoes/iron_fence_broken"]
	var contorno := [Vector2(45, 34), Vector2(67, 37), Vector2(85, 32), Vector2(89, 10), Vector2(86, -14)]
	for i in contorno.size() - 1:
		_fileira(grade, contorno[i], contorno[i + 1], 2.0, 1.0, 4.0)
	_fileira(grade, Vector2(45, 34), Vector2(44.5, 4), 2.0, 1.0, 4.0)
	_particulas(no_chao(Vector2(66, 8), 1.0), Color("cfe0ff"), Vector3(20, 1.4, 20), 40)


func _criar_caldeira() -> void:
	for i in range(1, BACIAS.size()):
		var bacia: Dictionary = BACIAS[i]
		_superficie_liquida(bacia, "lava", NIVEL_LAVA)
		_luz(Vector3(bacia.centro.x, 1.8, bacia.centro.y), Color("ff6a26"), 5.0, 18.0)
		_parede_da_lava(bacia)
	for r: Array in [["rock_face_a", -86, -62, 1.4, 2.6], ["rock_face_b", -82, -82, 0.9, 3.4], ["rock_face_a", -66, -97, 0.1, 2.8],
			["rock_face_b", -40, -88, -0.6, 3.6], ["rock_face_a", -30, -66, -1.4, 2.4], ["rock_face_b", -84, -44, 1.9, 2.8]]:
		var paredao := _por("objetos/" + r[0], Vector2(r[1], r[2]), r[3], r[4], true, -0.8)
		_escurecer(paredao)
	for i in 22:
		var p: Vector2 = Regioes.CALDEIRA + Vector2(_sorte.randf_range(-30, 30), _sorte.randf_range(-25, 25))
		if Regioes.distancia_do_caminho(p) < 5.0 or p.distance_to(Vector2(-60, -72)) < 11.0 or _em_bacia(p, 1.0):
			continue
		_escurecer(_por("objetos/" + ["boulder_large", "scree_shards", "rock_chunk_b"][i % 3], p, _sorte.randf() * TAU, _sorte.randf_range(0.8, 2.2), i % 3 == 0, -0.15))
	_particulas(no_chao(Regioes.CALDEIRA, 2.5), Color("ff8a3a"), Vector3(26, 3, 22), 110)


## Impede que alguém entre na lava.
func _parede_da_lava(bacia: Dictionary) -> void:
	var forma: Vector2 = bacia.forma
	var corpo := StaticBody3D.new()
	add_child(corpo)
	for i in 9:
		var f := (i - 4) / 4.0
		var comprido := forma.x > forma.y
		var meio := Vector2(f * forma.x * 0.75, 0) if comprido else Vector2(0, f * forma.y * 0.75)
		var colisor := CollisionShape3D.new()
		var cilindro := CylinderShape3D.new()
		cilindro.radius = minf(forma.x, forma.y) * sqrt(maxf(1.0 - f * f * 0.75, 0.2)) * 0.78
		cilindro.height = 8.0
		colisor.shape = cilindro
		var p: Vector2 = bacia.centro + meio.rotated(float(bacia.giro))
		colisor.position = Vector3(p.x, 0, p.y)
		corpo.add_child(colisor)


func _escurecer(no: Node3D) -> void:
	for malha: Node in no.find_children("*", "MeshInstance3D", true, false):
		var m := malha as MeshInstance3D
		var original := m.mesh.surface_get_material(0) as StandardMaterial3D
		if original:
			var novo := original.duplicate() as StandardMaterial3D
			novo.albedo_color = Color("5c4a45")
			m.set_surface_override_material(0, novo)


func _criar_trono() -> void:
	var c: Vector2 = Regioes.TRONO
	var o := 18.0
	var norte := c.y - 20.0
	var sul := Regioes.PORTAO.y
	var muros := ["construcoes/wall_a", "construcoes/wall_b", "construcoes/wall_window", "construcoes/wall_ruin", "construcoes/wall_ruin"]
	for parede: Array in [[Vector2(c.x - o, sul), Vector2(c.x - o, norte)], [Vector2(c.x + o, norte), Vector2(c.x + o, sul)], [Vector2(c.x - o, norte), Vector2(c.x + o, norte)],
			[Vector2(c.x - o, sul), Vector2(c.x - 4, sul)], [Vector2(c.x + 4, sul), Vector2(c.x + o, sul)]]:
		_fileira(muros, parede[0], parede[1], 5.2, 1.35)
		_parede_invisivel(parede[0], parede[1])
	for lado: float in [-1.0, 1.0]:
		for i in 5:
			var p := Vector2(c.x + lado * 11.5, sul - 6.0 - i * 6.6)
			var tipo: String = ["hall_column", "hall_column", "hall_column_broken", "hall_column", "hall_column_broken"][(i + (2 if lado > 0 else 0)) % 5]
			_por("construcoes/" + tipo, p, _sorte.randf() * TAU, 1.15)
		_por("construcoes/great_lamp_lit", Vector2(c.x + lado * 5.2, sul + 2.0), 0.0, 1.1)
		_luz(no_chao(Vector2(c.x + lado * 5.2, sul + 2.0), 3.6), Color("ffb46a"), 3.0, 12.0)
		_por("construcoes/brazier", Vector2(c.x + lado * 5.0, norte + 6.0), 0.0, 1.3)
		_luz(no_chao(Vector2(c.x + lado * 5.0, norte + 6.0), 2.6), Color("ff9a4a"), 3.5, 13.0)
		var pano := _por("construcoes/banner_wide", Vector2(c.x + lado * 5.4, norte + 1.0), 0.0, 1.7, false, 0.6)
		pano.name = "Estandarte"
	_por("construcoes/hall_column_fallen", c + Vector2(-8, 6), 0.5, 1.1)
	_por("construcoes/rubble_large", c + Vector2(13, -13), 0.4, 0.8)
	_por("construcoes/rubble_small", c + Vector2(-13, 12), 1.4)
	_por("construcoes/loose_blocks", c + Vector2(8, 9), 2.0, 1.2)
	# Estrado e trono partido.
	_por("construcoes/wide_stair", Vector2(c.x, norte + 4.6), 0.0, 1.0, true, -0.3)
	var pedra := Acervo.material("castle_wall", 2.2, Color("b0a498"))
	for bloco: Array in [[Vector3(8.0, 1.5, 4.0), Vector2(0, 2.0), 0.0, 0.0], [Vector3(2.2, 0.9, 1.6), Vector2(0, 2.2), 0.0, 1.5],
			[Vector3(0.9, 4.6, 0.5), Vector2(-0.6, 1.3), 0.0, 1.5], [Vector3(0.9, 3.0, 0.5), Vector2(0.62, 1.3), 0.14, 1.5],
			[Vector3(0.4, 1.7, 1.6), Vector2(-1.2, 2.2), 0.0, 1.5], [Vector3(0.4, 1.7, 1.6), Vector2(1.2, 2.2), 0.0, 1.5]]:
		var peca := Formas.caixa(bloco[0], pedra)
		var p: Vector2 = Vector2(c.x, norte) + bloco[1]
		peca.position = no_chao(p, float(bloco[3]) + bloco[0].y * 0.5)
		peca.rotation.z = bloco[2]
		add_child(peca)
		peca.create_convex_collision()
	_luz(no_chao(Vector2(c.x, norte + 3.5), 5.5), Color("ffcf94"), 3.0, 14.0)
	# Castelo distante, atrás das montanhas.
	var castelo := Acervo.modelo("construcoes/storm_crown")
	castelo.position = Vector3(46, 16, -148)
	castelo.scale = Vector3.ONE * 1.5
	castelo.rotation.y = 0.2
	add_child(castelo)
	_particulas(no_chao(c, 2.5), Color("ffd9a0"), Vector3(16, 3, 18), 45)
	if Jogo.missao < Missoes.MISSAO_TRONO:
		_criar_barreira()


func _criar_barreira() -> void:
	_barreira = Node3D.new()
	add_child(_barreira)
	_barreira.position = no_chao(Regioes.PORTAO)
	var material := ShaderMaterial.new()
	material.shader = load("res://sombreadores/barreira.gdshader")
	material.set_shader_parameter("ruido", _nevoa)
	var veu := Formas.caixa(Vector3(8.0, 6.0, 0.12), material)
	veu.position.y = 3.0
	veu.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_barreira.add_child(veu)
	var corpo := StaticBody3D.new()
	var colisor := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = Vector3(9.0, 14.0, 0.8)
	colisor.shape = forma
	corpo.add_child(colisor)
	_barreira.add_child(corpo)
	var luz := OmniLight3D.new()
	luz.light_color = Color("ff6a4a")
	luz.light_energy = 3.0
	luz.omni_range = 11.0
	luz.position = Vector3(0, 3, 1.5)
	_barreira.add_child(luz)


## Marcos que contam história entre uma região e outra.
func _criar_estradas() -> void:
	for m: Array in [["warden_stone", 5.5, 47, 0.4, 1.2], ["cairn", -30, 32.5, 0.0, 1.0], ["warden_stone", 37, 30.5, -0.5, 1.2],
			["wall_ruin", -11, -14, 0.9, 1.2], ["hall_column_broken", 0.5, -25, 0.0, 0.9], ["rubble_small", -1, -36, 0.5, 1.0],
			["obelisk", 20, -46, 0.1, 1.5], ["cairn", 63, -26, 0.0, 1.1], ["wall_ruin", 51, -36, -0.6, 1.2], ["warden_stone", -84, -12, 1.2, 1.2]]:
		_por("construcoes/" + m[0], Vector2(m[1], m[2]), m[3], m[4], true, -0.1)
	_por("objetos/dead_tree_a", Vector2(-13, 6), 0.8, 1.3)
	_por("objetos/dead_log", Vector2(12, 33), 2.2, 1.4)


func _criar_fogueira(p: Vector2) -> void:
	var base := no_chao(p)
	fogueiras.append(base)
	_por("objetos/fire_pit", p, _sorte.randf() * TAU, 1.25, false)
	var chama := Efeitos._particulas(Color("ff8a3a"), 44, 0.8)
	(chama.mesh as QuadMesh).size = Vector2.ONE * 0.62
	chama.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	chama.emission_sphere_radius = 0.24
	chama.direction = Vector3.UP
	chama.spread = 10.0
	chama.gravity = Vector3(0, 1.6, 0)
	chama.initial_velocity_min = 0.8
	chama.initial_velocity_max = 2.0
	chama.position = base + Vector3.UP * 0.2
	add_child(chama)
	chama.emitting = true
	_luz(base + Vector3.UP * 1.4, Color("ff9a4d"), 3.5, 13.0)
