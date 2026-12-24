extends Node3D
## Fotografa as nove armas na mão, no meio do golpe. Uso: godot res://testes/arsenal.tscn -- PASTA

func _ready() -> void:
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-40, 30, 0)
	add_child(luz)
	var ar := WorldEnvironment.new()
	ar.environment = Environment.new()
	ar.environment.background_mode = Environment.BG_COLOR
	ar.environment.background_color = Color("5a5260")
	ar.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ar.environment.ambient_light_color = Color.WHITE
	ar.environment.ambient_light_energy = 0.7
	add_child(ar)
	var camera := Camera3D.new()
	camera.position = Vector3(8.0, 1.9, 13.5)
	camera.fov = 34
	add_child(camera)
	var i := 0
	for tipo: String in Armas.TIPOS:
		for linha in 2:
			var c := Corpo.criar(Jogador.DADOS_CORPO) as CorpoHumano
			add_child(c)
			c.position = Vector3(i * 2.0, linha * 2.9, 0)
			c.rotation.y = 0.5
			c.empunhar(Armas.TIPOS[tipo].mao_r, Armas.TIPOS[tipo].mao_l)
			if linha == 0:
				c._anim.play(Armas.TIPOS[tipo].combo[0].anim)
				c._anim.seek(c._anim.current_animation_length * float(CorpoHumano.IMPACTO.get(Armas.TIPOS[tipo].combo[0].anim, 0.4)), true)
				c._anim.pause()
				for no: Node in c.find_children("*", "Corrente", true, false):
					(no as Corrente).varrer(0.5, 0.3, 2.0, 0.5)
		i += 1
	await get_tree().create_timer(0.45).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + "/arsenal.png")
	get_tree().quit()
