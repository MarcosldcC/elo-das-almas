class_name Efeitos
## Efeitos visuais curtos. Todos se apagam sozinhos.

const FONTE := preload("res://fontes/Cinzel-Bold.woff2")

static var _ponto: GradientTexture2D


static func numero(posicao: Vector3, texto: String, cor: Color, tamanho := 1.0) -> void:
	var rotulo := Label3D.new()
	rotulo.text = texto
	rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	rotulo.no_depth_test = true
	rotulo.font = FONTE
	rotulo.font_size = 64
	rotulo.outline_size = 18
	rotulo.outline_modulate = Color(0.08, 0.02, 0.1, 0.9)
	rotulo.modulate = cor
	rotulo.pixel_size = 0.0055 * tamanho
	Jogo.mundo.add_child(rotulo)
	rotulo.global_position = posicao + Vector3(randf_range(-0.4, 0.4), 0, randf_range(-0.4, 0.4))
	var t := rotulo.create_tween()
	t.tween_property(rotulo, "position:y", rotulo.position.y + 1.1, 0.75).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.parallel().tween_property(rotulo, "modulate:a", 0.0, 0.3).set_delay(0.45)
	t.parallel().tween_property(rotulo, "outline_modulate:a", 0.0, 0.3).set_delay(0.45)
	t.tween_callback(rotulo.queue_free)


static func faisca(posicao: Vector3, cor: Color, quantidade := 14) -> void:
	var p := _particulas(cor, quantidade, 0.5)
	p.explosiveness = 1.0
	p.one_shot = true
	p.spread = 180.0
	p.initial_velocity_min = 2.5
	p.initial_velocity_max = 6.5
	p.gravity = Vector3(0, -9, 0)
	Jogo.mundo.add_child(p)
	p.global_position = posicao
	p.emitting = true
	p.get_tree().create_timer(1.2).timeout.connect(p.queue_free)


## Coluna de partículas subindo em volta de alguém (cura, nível, alma).
static func subida(quem: Node3D, cor: Color) -> void:
	var p := _particulas(cor, 40, 1.1)
	p.one_shot = true
	p.explosiveness = 0.4
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = 0.8
	p.emission_ring_inner_radius = 0.5
	p.emission_ring_height = 0.2
	p.direction = Vector3.UP
	p.spread = 8.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 3.5
	p.gravity = Vector3.ZERO
	quem.add_child(p)
	p.emitting = true
	p.get_tree().create_timer(2.5).timeout.connect(p.queue_free)


## Rastro em meia-lua do golpe.
static func arco(posicao: Vector3, guinada: float, raio: float, cor: Color, largo := false) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var passos := 18
	var abertura := 2.4 if largo else 2.0
	for i in passos + 1:
		var f := float(i) / passos
		var angulo := lerpf(-abertura * 0.5, abertura * 0.5, f)
		var direcao := Vector3(sin(angulo), 0, cos(angulo))
		var espessura := sin(f * PI) * raio * (0.4 if largo else 0.28)
		st.set_color(Color(1, 1, 1, f))
		st.add_vertex(direcao * raio)
		st.set_color(Color(1, 1, 1, 0))
		st.add_vertex(direcao * (raio - espessura))
	var material := _material_luz(cor)
	material.vertex_color_use_as_albedo = true
	var lamina := Formas.malha(st.commit(), material)
	lamina.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Jogo.mundo.add_child(lamina)
	lamina.global_position = posicao
	lamina.rotation = Vector3(0, guinada, randf_range(-0.35, 0.35))
	var t := lamina.create_tween()
	t.tween_property(material, "albedo_color:a", 0.0, 0.2)
	t.parallel().tween_property(lamina, "scale", Vector3.ONE * 1.12, 0.2)
	t.tween_callback(lamina.queue_free)


## Círculo vermelho que se enche até o momento do impacto.
static func aviso_circular(posicao: Vector3, raio: float, duracao: float) -> Node3D:
	var grupo := Node3D.new()
	Jogo.mundo.add_child(grupo)
	grupo.global_position = Vector3(posicao.x, Jogo.mundo.altura(Vector2(posicao.x, posicao.z)) + 0.12, posicao.z)
	var borda := _disco(raio, Color(1.0, 0.2, 0.12, 0.16))
	var cheio := _disco(raio, Color(1.0, 0.32, 0.14, 0.26))
	cheio.position.y = 0.03
	cheio.scale = Vector3(0.05, 1, 0.05)
	grupo.add_child(borda)
	grupo.add_child(cheio)
	var t := grupo.create_tween()
	t.tween_property(cheio, "scale", Vector3.ONE, duracao)
	t.tween_callback(grupo.queue_free)
	return grupo


## Retângulo no chão que enche até o momento da investida.
static func aviso_faixa(de: Vector3, direcao: Vector3, longe: float, largo: float, duracao: float) -> Node3D:
	var grupo := Node3D.new()
	Jogo.mundo.add_child(grupo)
	grupo.global_position = de + Vector3.UP * 0.14
	grupo.rotation.y = atan2(direcao.x, direcao.z)
	var borda := Formas.caixa(Vector3(largo, 0.02, longe), _material_luz(Color(1.0, 0.2, 0.12, 0.16)))
	borda.position.z = longe * 0.5
	var cheio := Formas.caixa(Vector3(largo, 0.03, longe), _material_luz(Color(1.0, 0.32, 0.14, 0.26)))
	grupo.add_child(borda)
	grupo.add_child(cheio)
	cheio.scale.z = 0.02
	var t := grupo.create_tween()
	t.tween_property(cheio, "scale:z", 1.0, duracao)
	t.parallel().tween_property(cheio, "position:z", longe * 0.5, duracao)
	t.tween_callback(grupo.queue_free)
	return grupo


static func aviso_leque(de: Vector3, direcao: Vector3, longe: float, meia_abertura: float, duracao: float) -> Node3D:
	var no := Formas.malha(_leque(longe, meia_abertura), _material_luz(Color(1.0, 0.26, 0.12, 0.1)))
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Jogo.mundo.add_child(no)
	no.global_position = de + Vector3.UP * 0.14
	no.rotation.y = atan2(direcao.x, direcao.z)
	var t := no.create_tween()
	t.tween_property(no.material_override, "albedo_color:a", 0.46, duracao)
	t.tween_callback(no.queue_free)
	return no


static func _leque(longe: float, meia_abertura: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 14:
		var a := lerpf(-meia_abertura, meia_abertura, i / 14.0)
		var b := lerpf(-meia_abertura, meia_abertura, (i + 1) / 14.0)
		for v: Vector3 in [Vector3.ZERO, Vector3(sin(a), 0, cos(a)) * longe, Vector3(sin(b), 0, cos(b)) * longe]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	return st.commit()


## Jorro de partículas em cone.
static func sopro(de: Vector3, direcao: Vector3, longe: float, cor: Color) -> void:
	var p := _particulas(cor, 90, 0.6)
	p.one_shot = true
	p.explosiveness = 0.35
	p.direction = direcao
	p.spread = 28.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = longe * 1.0
	p.initial_velocity_max = longe * 1.9
	(p.mesh as QuadMesh).size = Vector2.ONE * 0.75
	Jogo.mundo.add_child(p)
	p.global_position = de
	p.emitting = true
	p.get_tree().create_timer(1.6).timeout.connect(p.queue_free)


## Risco de luz entre dois pontos, para investidas.
static func rastro(de: Vector3, ate: Vector3, cor: Color) -> void:
	if de.distance_to(ate) < 0.3:
		return
	var risco := Formas.cilindro(0.5, 0.05, de.distance_to(ate), _material_luz(Color(cor, 0.5)), 8)
	Jogo.mundo.add_child(risco)
	risco.global_position = (de + ate) * 0.5 + Vector3.UP * 1.0
	risco.quaternion = Quaternion(Vector3.UP, (ate - de).normalized())
	var t := risco.create_tween()
	t.tween_property(risco.material_override, "albedo_color:a", 0.0, 0.3)
	t.tween_callback(risco.queue_free)


## Raio que cai do alto em um ponto.
static func relampago(alvo: Vector3, cor := Color(0.8, 0.88, 1.0, 0.95), de_onde := 46.0) -> void:
	var material := _material_luz(cor)
	var de := alvo + Vector3(randf_range(-0.2, 0.2) * de_onde, de_onde, randf_range(-0.2, 0.2) * de_onde)
	for i in 9:
		var ate := de.lerp(alvo, 1.0 / (9 - i)) + (Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * de_onde * 0.035 if i < 8 else Vector3.ZERO)
		var trecho := Formas.cilindro(0.09, 0.09, de.distance_to(ate), material, 5)
		Jogo.mundo.add_child(trecho)
		trecho.global_position = (de + ate) * 0.5
		trecho.quaternion = Quaternion(Vector3.UP, (ate - de).normalized())
		var some := trecho.create_tween()
		some.tween_interval(0.16)
		some.tween_callback(trecho.queue_free)
		de = ate


## Onda de choque no chão.
static func impacto(posicao: Vector3, raio: float, cor := Color("ffb27a")) -> void:
	var forma := TorusMesh.new()
	forma.inner_radius = 0.86
	forma.outer_radius = 1.0
	var material := _material_luz(cor)
	var onda := Formas.malha(forma, material)
	Jogo.mundo.add_child(onda)
	onda.global_position = posicao + Vector3.UP * 0.25
	onda.scale = Vector3(0.3, 0.3, 0.3)
	var t := onda.create_tween()
	t.tween_property(onda, "scale", Vector3(raio, 0.6, raio), 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.parallel().tween_property(material, "albedo_color:a", 0.0, 0.4)
	t.tween_callback(onda.queue_free)
	faisca(posicao + Vector3.UP * 0.4, cor, 26)


## Área colorida que permanece no chão por um tempo.
static func poca(posicao: Vector3, raio: float, cor: Color, duracao: float) -> void:
	var disco := _disco(raio, Color(cor, 0.5))
	Jogo.mundo.add_child(disco)
	disco.global_position = posicao + Vector3.UP * 0.1
	disco.scale = Vector3(0.1, 1, 0.1)
	var t := disco.create_tween()
	t.tween_property(disco, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(duracao - 0.8)
	t.tween_property(disco.material_override, "albedo_color:a", 0.0, 0.5)
	t.tween_callback(disco.queue_free)


## Pausa mínima no impacto, que dá peso ao golpe.
static func congelar(segundos: float) -> void:
	camera_lenta(0.06, segundos)


static func camera_lenta(escala: float, segundos: float) -> void:
	Engine.time_scale = escala
	await Jogo.get_tree().create_timer(segundos, true, false, true).timeout
	Engine.time_scale = 1.0


static func _particulas(cor: Color, quantidade: int, vida: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.amount = quantidade
	p.lifetime = vida
	var forma := QuadMesh.new()
	forma.size = Vector2.ONE * 0.2
	forma.material = _material_fagulha(cor)
	p.mesh = forma
	var curva := Curve.new()
	curva.add_point(Vector2(0, 1))
	curva.add_point(Vector2(1, 0))
	p.scale_amount_curve = curva
	return p


## Ponto de luz macio, sempre virado para a câmera.
static func _material_fagulha(cor: Color) -> StandardMaterial3D:
	if _ponto == null:
		var degrade := Gradient.new()
		degrade.set_color(0, Color.WHITE)
		degrade.set_color(1, Color(1, 1, 1, 0))
		degrade.add_point(0.35, Color(1, 1, 1, 0.55))
		_ponto = GradientTexture2D.new()
		_ponto.gradient = degrade
		_ponto.fill = GradientTexture2D.FILL_RADIAL
		_ponto.fill_from = Vector2(0.5, 0.5)
		_ponto.fill_to = Vector2(1.0, 0.5)
	var m := _material_luz(cor)
	m.albedo_texture = _ponto
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	return m


static func _disco(raio: float, cor: Color) -> MeshInstance3D:
	var disco := Formas.cilindro(raio, raio, 0.02, _material_luz(cor), 40)
	disco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return disco


static func _material_luz(cor: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = cor
	return m
