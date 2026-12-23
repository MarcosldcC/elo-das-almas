extends SceneTree
## Fotografa cada árvore de lado e monta a grade usada na versão de longe.
## Uso: godot --path . -s ferramentas/fotografar_arvores.gd   (precisa de tela, mesmo que virtual)

const CELULA := 256
const DESTINO := "res://sombreadores/imagens/arvores.png"


func _init() -> void:
	_fotografar.call_deferred()


func _fotografar() -> void:
	var grade := Image.create(CELULA * 4, CELULA * 4, false, Image.FORMAT_RGBA8)
	var estudio := SubViewport.new()
	estudio.size = Vector2i(CELULA * 2, CELULA * 2)
	estudio.transparent_bg = true
	estudio.own_world_3d = true
	estudio.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(estudio)
	var ar := Environment.new()
	ar.background_mode = Environment.BG_COLOR
	ar.background_color = Color(0, 0, 0, 0)
	ar.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ar.ambient_light_color = Color.WHITE
	ar.ambient_light_energy = 0.62
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.environment = ar
	camera.far = 80.0
	estudio.add_child(camera)
	# Luz de cima e fraca: dá volume à copa sem marcar a hora do dia.
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-62, 25, 0)
	luz.light_energy = 0.9
	estudio.add_child(luz)
	camera.make_current()
	for i in Plantas.ARVORES.size():
		var nome: String = Plantas.ARVORES[i]
		var lado := Plantas.quadro(nome)
		var no := MeshInstance3D.new()
		no.mesh = Plantas.malha(nome)
		no.lod_bias = 50.0
		estudio.add_child(no)
		camera.size = lado
		camera.position = Vector3(0, lado * 0.5, 40.0)
		for espera in 6:
			await process_frame
		var foto := estudio.get_texture().get_image()
		foto.convert(Image.FORMAT_RGBA8)
		foto.resize(CELULA, CELULA, Image.INTERPOLATE_LANCZOS)
		grade.blit_rect(foto, Rect2i(0, 0, CELULA, CELULA), Vector2i(i % 4, i >> 2) * CELULA)
		no.queue_free()
	grade.fix_alpha_edges()
	grade.save_png(DESTINO)
	print("arvores prontas")
	quit()
