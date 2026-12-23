extends Node3D
## Fotografa nado, boia e cavalgada de lado. Uso: godot res://testes/movimentos.tscn -- PASTA

func _ready() -> void:
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-45, 40, 0)
	add_child(luz)
	var ar := WorldEnvironment.new()
	ar.environment = Environment.new()
	ar.environment.background_mode = Environment.BG_COLOR
	ar.environment.background_color = Color("55606e")
	ar.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ar.environment.ambient_light_color = Color.WHITE
	ar.environment.ambient_light_energy = 0.6
	add_child(ar)
	var camera := Camera3D.new()
	camera.position = Vector3(1.2, 1.9, 8.2)
	camera.fov = 48
	add_child(camera)
	camera.rotation_degrees.y = 6
	for i in 6:
		var c := Corpo.criar(Jogador.DADOS_CORPO) as CorpoHumano
		c.definir_item("silver_dagger", false)
		c.definir_item("black_longsword", false)
		add_child(c)
		c.position = Vector3(-3.0 + (i % 3) * 3.2, 0.2 if i > 2 else 2.4, 0)
		c.rotation.y = PI * 0.5
		if i < 3:
			c.nadar(3.0)
			c.rotation.x = 0.0
			c.rotation_degrees = Vector3(70, 90, 0)
		elif i == 3:
			c.nadar(0.0)
		else:
			c.cavalgar(9.0)
			c.position.y += Jogador.ALTURA_SELA
			var cervo := Corpo.criar(Jogador.MONTARIA)
			add_child(cervo)
			cervo.position = c.position - Vector3.UP * Jogador.ALTURA_SELA
			cervo.rotation.y = PI * 0.5
			if i == 5:
				cervo.mover(9.0)
		c._anim.seek(0.18 + i * 0.3, true)
	await get_tree().create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + "/movimentos.png")
	get_tree().quit()
