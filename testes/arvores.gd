extends Node3D
## Vitrine rápida das plantas, para conferir folhas e sombras.

func _ready() -> void:
	var oficina := Mundo.new()
	oficina._nevoa = oficina._textura_ruido()
	oficina._criar_luz()
	for n in oficina.get_children():
		oficina.remove_child(n)
		add_child(n)
	var i := 0
	for nome: String in ["CommonTree_1", "Birch_2", "Pine_1", "CommonTree_3", "TwistedTree_1", "Bush_Common", "Fern_1", "Grass_Common_Short"]:
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.use_colors = true
		multi.mesh = oficina._vestir_planta(nome, 0.05, nome.begins_with("Bush") or nome.begins_with("Fern") or nome.begins_with("Grass"))
		multi.instance_count = 1
		multi.set_instance_transform(0, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * (0.6 if "Birch" in nome or "Twisted" in nome else 1.0)), Vector3(i * 4.6 - 16, 0, -3 if i % 2 == 0 else 0)))
		multi.set_instance_color(0, [Color("c8622a"), Color("dba23c"), Color("9a6a3a"), Color("b5432c"), Color("b8382c"), Color("c8622a"), Color("a85f2e"), Color("c9a560")][i].srgb_to_linear())
		var no := MultiMeshInstance3D.new()
		no.multimesh = multi
		no.lod_bias = 5.0
		add_child(no)
		i += 1
	var chao := Formas.caixa(Vector3(80, 0.1, 40), Acervo.material("forest", 4.0))
	add_child(chao)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 3.2, 15)
	camera.rotation_degrees.x = 3
	camera.fov = 66
	add_child(camera)
	for k in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	oficina.free()
	get_tree().quit()
