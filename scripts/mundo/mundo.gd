class_name Mundo
extends Node3D
## Constrói Umbraval: relevo, céu, vegetação, água, lava e as seis regiões.

const ALCANCE_VIVO := 90.0 ## fogo, faíscas e fumaça só funcionam até esta distância
const VISTA_LONGE := 3600.0

var fogueiras: Array[Vector3] = []
var lugares: Array[Dictionary] = []
var pedacos: Pedacos
var clima: Clima
var mecanica: Mecanica
var _d := Vector2.ZERO ## leva as coordenadas da região em construção para o reino
var _sorte := RandomNumberGenerator.new()
var _barreira: Node3D
var _nevoa: NoiseTexture2D
var _ambiente: Environment
var _sol: DirectionalLight3D
var pontos: Array[Dictionary] = [] ## tudo em que se aperta a tecla de interagir
var respiros: Array[Vector2] = [] ## jatos de ar ou vapor
var masmorra: Masmorra
var _ocultos: Array[Node3D] = []
var _vivos: Array[CPUParticles3D] = []
var _formas := {} ## malha -> colisão, repartida entre peças iguais
var _revisar := 0.0
var _qualidade_feita := -1
var _esperando := false


func _ready() -> void:
	_sorte.seed = 2026
	Terreno.preparar()
	Plantas.preparar()
	if Regioes.reino == 0:
		Terreno.aplainar(Missoes.PORTAIS, 24.0)
	lugares = Lugares.escolher()
	for lugar in lugares:
		Terreno.aplainar(lugar.centro, lugar.raio)
	_nevoa = _textura_ruido()
	_criar_luz()
	pedacos = Pedacos.new()
	pedacos.material_chao = _material_do_chao()
	add_child(pedacos)
	_criar_agua()
	if Regioes.reino == 0:
		_erguer_umbraval()
	else:
		Cenarios.erguer_reino(self)
	_d = Vector2.ZERO
	_criar_estradas()
	_criar_pontes()
	Lugares.erguer(self, lugares)
	for ponto: Vector2 in Regioes.FOGUEIRAS:
		_criar_fogueira(ponto)
	clima = Clima.novo(_ambiente, _sol)
	add_child(clima)
	mecanica = Mecanica.nova()
	add_child(mecanica)
	Opcoes.mudou.connect(aplicar_qualidade)
	aplicar_qualidade()


func _erguer_umbraval() -> void:
	_d = Regioes.D_REFUGIO
	_criar_refugio()
	_d = Regioes.D_LAGO
	_criar_lago()
	_d = Regioes.D_CEMITERIO
	_criar_cemiterio()
	_d = Regioes.D_CALDEIRA
	_criar_caldeira()
	_d = Regioes.D_TRONO
	_criar_trono()
	_d = Vector2.ZERO
	Cenarios.vila_do_refugio(self)
	Cenarios.circulo_dos_portais(self)
	Cenarios.entradas_de_umbraval(self)


func _process(delta: float) -> void:
	_revisar -= delta
	var camera := get_viewport().get_camera_3d()
	if camera:
		var frente := -camera.global_basis.z
		pedacos.direcao = Vector2(frente.x, frente.z).normalized()
		if _revisar <= 0.0:
			_revisar = 0.5
			for p in _vivos:
				var perto := p.global_position.distance_to(camera.global_position) < ALCANCE_VIVO
				if p.visible != perto:
					p.visible = perto
					p.process_mode = Node.PROCESS_MODE_INHERIT if perto else Node.PROCESS_MODE_DISABLED


## Ajusta sombras, luz indireta e o alcance do mundo ao nível escolhido.
func aplicar_qualidade() -> void:
	var q := Opcoes.qualidade
	_ambiente.ssil_enabled = q == 0
	_ambiente.ssao_enabled = q < 2
	_ambiente.glow_enabled = q < 2
	_sol.directional_shadow_max_distance = [110.0, 75.0, 45.0][q]
	_sol.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if q == 0 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_sol.directional_shadow_blend_splits = q == 0
	if q != _qualidade_feita:
		_qualidade_feita = q
		pedacos.refazer()


## Diz em volta de quem o reino deve ser carregado.
func focar(p: Vector2) -> void:
	if not _esperando:
		pedacos.foco = p


## Espera o chão em volta do ponto existir. Quem chama já escureceu a tela.
func aguardar(p: Vector2) -> void:
	focar(p)
	# Enquanto espera, ninguém puxa o carregamento para outro ponto.
	_esperando = true
	apressar(true)
	while not pedacos.pronto_em(p):
		await get_tree().process_frame
	apressar(false)
	_esperando = false


## Com a tela coberta, desligar o 3D deixa a máquina toda para o carregamento.
func apressar(ligado: bool) -> void:
	pedacos.com_pressa = ligado
	get_viewport().disable_3d = ligado


## Altura do chão em qualquer ponto do plano XZ.
func altura(p: Vector2) -> float:
	return Masmorra.FUNDO if masmorra else Terreno.altura(p)


func no_chao(p: Vector2, acima := 0.0) -> Vector3:
	return Vector3(p.x, altura(p) + acima, p.y)


## Dá para uma pessoa parar neste ponto?
func pisavel(p: Vector2, nada := false) -> bool:
	if masmorra:
		return masmorra.pisavel(p)
	return p.length() < Regioes.limite(p) + 20.0 and not Terreno.no_vazio(Terreno.altura(p)) and not Terreno.na_lava(p) and (nada or not Terreno.fundo_demais(p))


# --- Dungeons -----------------------------------------------------------------------

## Troca o reino por um andar. Quem chama já escureceu a tela e vai mover o jogador.
func entrar_na_masmorra(nova: Masmorra) -> void:
	sair_da_masmorra()
	for no: Node in get_children():
		if no is Node3D and (no as Node3D).visible and not no is Combatente:
			(no as Node3D).visible = false
			_ocultos.append(no)
	clima.process_mode = Node.PROCESS_MODE_DISABLED
	pedacos.process_mode = Node.PROCESS_MODE_DISABLED
	masmorra = nova
	add_child(nova)
	var ar: Color = Masmorra.TEMAS[nova.tema].ar
	_ambiente.background_mode = Environment.BG_COLOR
	_ambiente.background_color = ar.darkened(0.5)
	_ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_ambiente.ambient_light_color = ar.lightened(0.6)
	_ambiente.ambient_light_energy = 1.7
	_ambiente.fog_density = 0.011
	_ambiente.fog_light_color = ar.lightened(0.12)


func sair_da_masmorra() -> void:
	if masmorra == null:
		return
	masmorra.queue_free()
	masmorra = null
	for no in _ocultos:
		if is_instance_valid(no):
			no.visible = true
	_ocultos.clear()
	clima.process_mode = Node.PROCESS_MODE_INHERIT
	pedacos.process_mode = Node.PROCESS_MODE_INHERIT
	_ambiente.background_mode = Environment.BG_SKY
	_ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	clima._pintar()


## O mesmo, nas coordenadas da região que está sendo construída.
func _chao(p: Vector2, acima := 0.0) -> Vector3:
	return no_chao(p + _d, acima)


func mostrar_barreira(visivel: bool) -> void:
	if is_instance_valid(_barreira):
		_barreira.visible = visivel


func abrir_trono() -> void:
	if not is_instance_valid(_barreira):
		return
	var some := create_tween()
	some.tween_property(_barreira, "scale:y", 0.01, 1.2)
	some.tween_callback(_barreira.queue_free)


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
	add_child(sol)
	var pintura := ShaderMaterial.new()
	pintura.shader = load("res://sombreadores/ceu.gdshader")
	pintura.set_shader_parameter("ruido", _nevoa)
	if Regioes.reino > 0:
		var f: Dictionary = Reinos.FICHAS[Regioes.reino]
		sol.light_color = f.sol
		sol.light_energy = f.luz
		for par: String in ["alto", "horizonte"]:
			pintura.set_shader_parameter(par, f.ceu[par])
		pintura.set_shader_parameter("com_nuvens", 0.0 if f.mecanica == "ar" else 1.0)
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
	a.fog_density = 0.0009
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


# --- Chão e água --------------------------------------------------------------------

func _material_do_chao() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load("res://sombreadores/terreno.gdshader")
	material.set_shader_parameter("ruido", _nevoa)
	var fotos := {"mata": "forest", "trilha": "trail", "rocha": "lichen_rock", "lama": "mud", "piso": "flagstone"}
	for nome: String in fotos:
		material.set_shader_parameter(nome + "_c", load(Acervo.TEXTURAS % [fotos[nome], "color"]))
		material.set_shader_parameter(nome + "_n", load(Acervo.TEXTURAS % [fotos[nome], "normal"]))
	if Regioes.reino > 0:
		var f: Dictionary = Reinos.FICHAS[Regioes.reino]
		for par: Array in [["tom_a", f.chao.tom_a], ["tom_b", f.chao.tom_b], ["tom_rocha", f.chao.rocha]]:
			var cor: Color = par[1]
			material.set_shader_parameter(par[0], Vector3(cor.r, cor.g, cor.b))
		material.set_shader_parameter("folhas", f.chao.folhas)
		material.set_shader_parameter("claro", f.chao.claro)
		material.set_shader_parameter("neve_em", f.chao.neve)
		material.set_shader_parameter("brilho_do_mar", 0.32 if f.mecanica == "ar" else 0.0)
	return material


## Rios e lagos são uma lâmina só: ela aparece onde o relevo desce abaixo do nível dela.
func _criar_agua() -> void:
	var ficha: Dictionary = Reinos.FICHAS[Regioes.reino].agua if Regioes.reino > 0 else {"modo": "agua"}
	if ficha.modo == "":
		return
	var material := ShaderMaterial.new()
	material.shader = load("res://sombreadores/%s.gdshader" % {"agua": "agua", "lodo": "agua", "gelo": "gelo", "lava": "lava", "nuvem": "nuvem"}[ficha.modo])
	material.set_shader_parameter("ruido", _nevoa)
	if ficha.has("raso"):
		material.set_shader_parameter("raso", ficha.raso)
		material.set_shader_parameter("fundo", ficha.fundo)
	var forma := PlaneMesh.new()
	forma.size = Vector2.ONE * (Regioes.LIMITE_MEDIO * 2.0 + 900.0)
	if ficha.modo == "nuvem":
		forma.size *= 2.0
		forma.subdivide_width = 90
		forma.subdivide_depth = 90
	var lamina := Formas.malha(forma, material)
	lamina.position.y = Terreno.NIVEL_AGUA if ficha.modo != "nuvem" else Terreno._base - 72.0
	lamina.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lamina)
	if ficha.modo == "gelo":
		var chao := StaticBody3D.new()
		var colisor := CollisionShape3D.new()
		var caixa := BoxShape3D.new()
		caixa.size = Vector3(forma.size.x, 2.0, forma.size.y)
		colisor.shape = caixa
		colisor.position.y = Terreno.NIVEL_AGUA - 1.0
		chao.add_child(colisor)
		add_child(chao)


# --- Peças ------------------------------------------------------------------------------------

## Coloca um modelo apoiado no chão. "solido" cria colisão com a forma dele.
func _por(caminho: String, p: Vector2, giro := 0.0, escala := 1.0, solido := true, acima := 0.0) -> Node3D:
	var no := Acervo.modelo(caminho)
	no.position = _chao(p, acima)
	no.rotation.y = giro
	no.scale = Vector3.ONE * escala
	add_child(no)
	for filho: Node in no.find_children("*", "MeshInstance3D", true, false):
		var malha := filho as MeshInstance3D
		# Peça pequena some antes da grande.
		malha.visibility_range_end = clampf(malha.get_aabb().size.length() * escala * 42.0, 55.0, 520.0)
		if solido:
			_solidificar(malha)
	return no


func _solidificar(malha: MeshInstance3D) -> void:
	if not _formas.has(malha.mesh):
		_formas[malha.mesh] = malha.mesh.create_trimesh_shape()
	var corpo := StaticBody3D.new()
	var colisor := CollisionShape3D.new()
	colisor.shape = _formas[malha.mesh]
	corpo.add_child(colisor)
	malha.add_child(corpo)


## Fileira de peças iguais entre dois pontos, sorteando entre os modelos dados.
func _fileira(modelos: Array, a: Vector2, b: Vector2, passo: float, escala := 1.0, folga := 0.0) -> void:
	var d := (b - a).normalized()
	var quantas := maxi(int(roundf(a.distance_to(b) / passo)), 1)
	for i in quantas:
		var p := a.lerp(b, (i + 0.5) / quantas)
		if folga > 0.0 and Terreno.distancia_da_estrada(p + _d) < folga:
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
	corpo.position = _chao(meio, 4.0)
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
	lamina.visibility_range_end = 700.0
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
	_vivos.append(p)


# --- Regiões --------------------------------------------------------------------------------

func _criar_refugio() -> void:
	_por("construcoes/shelter", Vector2(15, 81), -1.35, 1.35)
	_por("construcoes/brazier", Vector2(12.6, 82.6), 0.3, 1.1)
	_luz(_chao(Vector2(12.6, 82.6), 2.0), Color("ff8a3c"), 3.0, 10.0)
	_por("objetos/stump", Vector2(12.2, 78.4), 0.0, 0.9)
	_por("construcoes/stall", Vector2(8, 66), 2.8, 1.1)
	_por("construcoes/sunken_cart", Vector2(-9, 64), 0.7)
	_por("construcoes/bench", Vector2(-2.4, 74.4), 0.9)
	_por("construcoes/bench", Vector2(4.2, 74), -0.8)
	for item: Array in [["barrel", 14.2, 77.2], ["barrel", 15.0, 76.6], ["cask", -8.6, 86], ["crate_a", 9.8, 64.4], ["crate_b", 6.0, 64.2],
			["basket", 7.0, 67.4], ["bucket", -15, 78.4], ["crate_a", -16.2, 78], ["jug", 9.2, 67.6], ["pot", -6.2, 86.6], ["chest", 16.4, 73.4],
			["dead_log", -9, 52], ["barrel", 4.8, 87.4]]:
		_por("objetos/" + item[0], Vector2(item[1], item[2]), _sorte.randf() * TAU)
	for p: Vector2 in [Vector2(3, 58), Vector2(9, 60.5), Vector2(-9, 77), Vector2(6.4, 83.5)]:
		_por("construcoes/post_lantern_lit", p, _sorte.randf() * TAU)
		_luz(_chao(p, 3.0), Color("ffbe78"), 2.2, 10.0)
	var muro := ["construcoes/drystone_a", "construcoes/drystone_b", "construcoes/drystone_low", "construcoes/drystone_gap"]
	var cerca := [Vector2(-40, 90), Vector2(-39, 60), Vector2(-28, 43), Vector2(-3, 38), Vector2(18, 42), Vector2(38, 56), Vector2(46, 76), Vector2(36, 102), Vector2(6, 113), Vector2(-24, 105), Vector2(-40, 90)]
	for i in cerca.size() - 1:
		_fileira(muro, cerca[i], cerca[i + 1], 4.0, 1.0, 4.4)
	_particulas(_chao(Vector2(0, 76), 3.0), Color("ffc78a"), Vector3(20, 3, 16), 30)


func _criar_lago() -> void:
	for i in 130:
		var p := Vector2(_sorte.randf_range(-95, -50), _sorte.randf_range(-35, 80))
		var m := Terreno.margem(p + _d)
		if m > -4.5 and m < 1.5 and Terreno.distancia_da_estrada(p + _d) > 3.0:
			_por("construcoes/reeds", p, _sorte.randf() * TAU, _sorte.randf_range(0.8, 1.4), false)
	_por("construcoes/bridge_broken", Vector2(-73, 34), 2.7, 1.5)
	_por("construcoes/waypoint_circle", Vector2(-50, -8), 0.4, 1.5)
	_por("objetos/dead_tree_a", Vector2(-60, 36), 1.2, 1.4)
	_por("objetos/dead_log", Vector2(-66, 13), 0.4, 1.5)
	_por("construcoes/cairn", Vector2(-52, 14), 0.0, 1.0)
	for d: Array in [[-69, -14, 1.6], [-48, 2, 1.1], [-66, 46, 1.2]]:
		_por("objetos/boulder_large", Vector2(d[0], d[1]), _sorte.randf() * TAU, d[2], true, -0.2)
	_particulas(_chao(Vector2(-84, 34)) * Vector3(1, 0, 1) + Vector3.UP * 0.6, Color("a8d4ff"), Vector3(14, 1.6, 26), 45)


func _criar_cemiterio() -> void:
	var lapides := ["gravestone", "grave_cross", "grave_slab", "gravestone"]
	for coluna in 7:
		for linha in 6:
			var p := Vector2(49.5 + coluna * 5.2, 5.0 + linha * 5.0) + Vector2(_sorte.randf_range(-0.7, 0.7), _sorte.randf_range(-0.6, 0.6))
			if Terreno.distancia_da_estrada(p + _d) < 2.8 or _sorte.randf() < 0.2:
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
		_luz(_chao(p, 2.0), Color("ff9a5a"), 2.6, 9.0)
	var grade := ["construcoes/iron_fence", "construcoes/iron_fence", "construcoes/iron_fence", "construcoes/iron_fence_broken"]
	var contorno := [Vector2(45, 34), Vector2(67, 37), Vector2(85, 32), Vector2(89, 10), Vector2(86, -14)]
	for i in contorno.size() - 1:
		_fileira(grade, contorno[i], contorno[i + 1], 2.0, 1.0, 4.0)
	_fileira(grade, Vector2(45, 34), Vector2(44.5, 4), 2.0, 1.0, 4.0)
	_particulas(_chao(Vector2(66, 8), 1.0), Color("cfe0ff"), Vector3(20, 1.4, 20), 40)


func _criar_caldeira() -> void:
	var cota: float = Regioes.LISTA[4].cota
	for bacia: Dictionary in Terreno.BACIAS:
		_superficie_liquida(bacia, "lava", cota + Terreno.NIVEL_LAVA)
		_luz(Vector3(bacia.centro.x, cota + 1.8, bacia.centro.y), Color("ff6a26"), 5.0, 18.0)
		_parede_da_lava(bacia)
	for r: Array in [["rock_face_a", -86, -62, 1.4, 2.6], ["rock_face_b", -82, -82, 0.9, 3.4], ["rock_face_a", -66, -97, 0.1, 2.8],
			["rock_face_b", -40, -88, -0.6, 3.6], ["rock_face_a", -30, -66, -1.4, 2.4], ["rock_face_b", -84, -44, 1.9, 2.8]]:
		var paredao := _por("objetos/" + r[0], Vector2(r[1], r[2]), r[3], r[4], true, -0.8)
		_escurecer(paredao)
	for i in 22:
		var p: Vector2 = Vector2(-58, -62) + Vector2(_sorte.randf_range(-30, 30), _sorte.randf_range(-25, 25))
		if Terreno.distancia_da_estrada(p + _d) < 5.0 or p.distance_to(Vector2(-60, -72)) < 11.0 or Terreno.na_lava(p + _d, 1.0):
			continue
		_escurecer(_por("objetos/" + ["boulder_large", "scree_shards", "rock_chunk_b"][i % 3], p, _sorte.randf() * TAU, _sorte.randf_range(0.8, 2.2), i % 3 == 0, -0.15))
	_particulas(_chao(Vector2(-58, -62), 2.5), Color("ff8a3a"), Vector3(26, 3, 22), 110)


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
		colisor.position = Vector3(p.x, float(Regioes.LISTA[4].cota), p.y)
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
	var c := Vector2(28, -82)
	var o := 18.0
	var norte := c.y - 20.0
	var sul := -61.0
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
		_luz(_chao(Vector2(c.x + lado * 5.2, sul + 2.0), 3.6), Color("ffb46a"), 3.0, 12.0)
		_por("construcoes/brazier", Vector2(c.x + lado * 5.0, norte + 6.0), 0.0, 1.3)
		_luz(_chao(Vector2(c.x + lado * 5.0, norte + 6.0), 2.6), Color("ff9a4a"), 3.5, 13.0)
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
		peca.position = _chao(p, float(bloco[3]) + bloco[0].y * 0.5)
		peca.rotation.z = bloco[2]
		add_child(peca)
		peca.create_convex_collision()
	_luz(_chao(Vector2(c.x, norte + 3.5), 5.5), Color("ffcf94"), 3.0, 14.0)
	# Castelo distante, atrás das montanhas.
	var castelo := Acervo.modelo("construcoes/storm_crown")
	castelo.position = Vector3(c.x + _d.x + 60, 92, c.y + _d.y - 420)
	castelo.scale = Vector3.ONE * 5.0
	castelo.rotation.y = 0.2
	add_child(castelo)
	_particulas(_chao(c, 2.5), Color("ffd9a0"), Vector3(16, 3, 18), 45)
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


## Marcos ao lado da estrada: dizem que o caminho continua.
func _criar_estradas() -> void:
	var marcos := [["warden_stone", 1.2], ["cairn", 1.0], ["wall_ruin", 1.2], ["warden_stone", 1.2], ["hall_column_broken", 0.9], ["obelisk", 1.5], ["cairn", 1.1], ["post_lantern_lit", 1.0]]
	var n := 0
	for caminho: Array in Regioes.CAMINHOS:
		for i in range(1, caminho.size() - 1):
			var p: Vector2 = caminho[i]
			var rumo: Vector2 = ((caminho[i + 1] as Vector2) - (caminho[i - 1] as Vector2)).normalized()
			p += rumo.orthogonal() * (5.4 if n % 2 == 0 else -5.4)
			n += 1
			if Regioes.perto_de_lugar_calmo(p) or Terreno.margem(p) < 4.0:
				continue
			var marco: Array = marcos[n % marcos.size()]
			_por("construcoes/" + marco[0], p, -rumo.angle(), marco[1], true, -0.1)
			if marco[0] == "post_lantern_lit":
				_luz(no_chao(p, 3.0), Color("ffbe78"), 2.2, 10.0)


## Pontes de tábuas com pilares de pedra, onde a estrada cruza o rio.
func _criar_pontes() -> void:
	var tabua := Acervo.material("planks", 1.6, Color("a8825c"))
	var pedra := Acervo.material("castle_wall", 2.2, Color("b0a498"))
	for ponte: Array in Regioes.PONTES:
		var meio: Vector2 = ponte[0]
		var rumo := Vector2.from_angle(ponte[1])
		var topo := 2.75
		var meia := 20.0
		while meia < 40.0 and Terreno.altura(meio + rumo * meia) < topo - 0.45 and Terreno.altura(meio - rumo * meia) < topo - 0.45:
			meia += 1.0
		var grupo := Node3D.new()
		add_child(grupo)
		grupo.position = Vector3(meio.x, 0, meio.y)
		grupo.rotation.y = -float(ponte[1])
		var pecas := [[Vector3(meia * 2.0, 0.35, 5.0), Vector3(0, topo - 0.17, 0), tabua, 0.0]]
		# Rampas nas duas pontas, enterradas no barranco.
		for lado: float in [-1.0, 1.0]:
			pecas.append([Vector3(9.0, 0.35, 5.0), Vector3(lado * (meia + 4.25), topo - 0.95, 0), tabua, -lado * 0.18])
			for corrimao: float in [-2.4, 2.4]:
				pecas.append([Vector3(meia * 1.0, 0.14, 0.16), Vector3(lado * meia * 0.5, topo + 1.0, corrimao), tabua, 0.0])
		for i in 5:
			for beira: float in [-2.4, 2.4]:
				pecas.append([Vector3(0.22, 1.2, 0.22), Vector3((i - 2) * meia * 0.48, topo + 0.5, beira), tabua, 0.0])
			if i % 2 == 0:
				pecas.append([Vector3(1.6, 8.0, 4.4), Vector3((i - 2) * meia * 0.36, topo - 4.3, 0), pedra, 0.0])
		for peca: Array in pecas:
			var no := Formas.caixa(peca[0], peca[2])
			no.position = peca[1]
			no.rotation.z = peca[3]
			no.visibility_range_end = 500.0
			grupo.add_child(no)
			no.create_convex_collision()


func _criar_fogueira(p: Vector2) -> void:
	var base := _chao(p)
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
	_vivos.append(chama)
	_luz(base + Vector3.UP * 1.4, Color("ff9a4d"), 3.5, 13.0)
