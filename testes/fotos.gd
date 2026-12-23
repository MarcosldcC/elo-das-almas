extends Node3D
## Fotografa o elenco e os cenários. Uso: godot res://testes/fotos.tscn -- PASTA [elenco|mundo|jogo]

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var pasta := args[0]
	var modo := args[1] if args.size() > 1 else ""
	if modo == "jogo":
		await _jogo(pasta)
		get_tree().quit()
		return
	var mundo := Mundo.new()
	Jogo.mundo = mundo
	Jogo.missao = 0
	var t := Time.get_ticks_msec()
	add_child(mundo)
	print("mundo em %d ms" % (Time.get_ticks_msec() - t))
	var camera := Camera3D.new()
	camera.far = 600.0
	camera.fov = 62.0
	add_child(camera)
	if modo != "mundo":
		await _elenco(mundo, camera, pasta)
	if modo != "elenco":
		var vistas := {
			"refugio": [Vector2(4, 58), 3.0, Vector2(-3, 78), 2.5], "aldeia": [Vector2(-2, 66), 2.4, Vector2(10, 84), 2.2],
			"mata": [Vector2(4, 47), 2.4, Vector2(3, 25), 1.6], "lago": [Vector2(-60, 28), 3.0, Vector2(-84, 30), -0.5],
			"cemiterio": [Vector2(58, 27), 2.6, Vector2(71, -10), 1.8], "caldeira": [Vector2(-66, -42), 3.2, Vector2(-58, -76), 1.0],
			"portao": [Vector2(22, -50), 2.4, Vector2(28, -70), 3.0], "trono": [Vector2(28, -66), 2.6, Vector2(28, -95), 2.6], "alto": [Vector2(0, 118), 70.0, Vector2(0, 0), 0.0],
		}
		for nome: String in vistas:
			var v: Array = vistas[nome]
			camera.position = mundo.no_chao(v[0], v[1])
			camera.look_at(mundo.no_chao(v[2], v[3]))
			await _foto(pasta + "/m_" + nome)
	get_tree().quit()


## Monta situações de jogo e fotografa a interface em cada uma.
func _jogo(pasta: String) -> void:
	get_viewport().scaling_3d_scale = 0.75
	Jogo.apagar_gravacao()
	var p: Node3D = (load("res://cenas/principal.tscn") as PackedScene).instantiate()
	add_child(p)
	while not p.pronto:
		await get_tree().process_frame
	if OS.get_environment("SO") == "":
		await _foto(pasta + "/j_menu")
	p._interface.fechar_tela()
	p._no_menu = false
	Jogo.reiniciar()
	Jogo.nivel = 9
	Jogo.pontos = 5
	Jogo.missao = 4
	Jogo.xp = 120
	Jogo.atributos.espirito = 12
	Jogo.almas.assign(["lobo", "aranha", "cervo"])
	Jogo.alma_ativa = 1
	p._criar_jogador()
	p._povoar()
	var j := Jogo.jogador
	j._invulneravel = 9999.0
	Jogo.bloqueado = false
	for cena: Array in [["j_aldeia", Vector2(-3, 72.5), -0.6, 1.2], ["j_mata", Vector2(4, 46), 0.0, 1.5], ["j_lago", Vector2(-55, 22), 0.9, 1.2],
			["j_cemiterio", Vector2(62, 21), -0.1, 1.5], ["j_chefe", Vector2(70, 0), 0.0, 1.6], ["j_caldeira", Vector2(-60, -60), 0.0, 1.6], ["j_trono", Vector2(28, -76), 0.0, 1.4]]:
		if OS.get_environment("SO") != "" and not cena[0] in OS.get_environment("SO"):
			continue
		j.global_position = p._mundo.no_chao(cena[1], 0.4)
		j.girar_camera(cena[2])
		j.corpo.rotation.y = float(cena[2]) + PI
		j.centralizar_camera()
		await get_tree().create_timer(cena[3]).timeout
		j._pedir_golpe()
		await get_tree().create_timer(0.25).timeout
		await _foto(pasta + "/" + cena[0])
	j.global_position = p._mundo.no_chao(Vector2(-3, 71), 0.4)
	p._interface._abrir_atributos()
	await _foto(pasta + "/j_atributos")
	p._interface.fechar_tela()
	p._interface._abrir_mapa()
	await _foto(pasta + "/j_mapa")
	p._interface.fechar_tela()
	Jogo.bloqueado = true
	p._interface.conversar([["Tomé", "Aldric tomou a coroa e fechou o Trono com uma barreira. Só a Lâmina do Crepúsculo a corta."]])
	await get_tree().create_timer(2.5).timeout
	await _foto(pasta + "/j_dialogo")
	p._interface._dialogo.visible = false
	p._interface.perguntar("O Elo", "A dívida é sua. O que você faz?", ["Poupar: descobrir o mandante", "Acabar: prender a alma dele"])
	await _foto(pasta + "/j_escolha")


func _elenco(mundo: Mundo, camera: Camera3D, pasta: String) -> void:
	var fichas: Array = [Jogador.DADOS_CORPO] + Criaturas.DADOS.values()
	var i := 0
	for f: Dictionary in fichas:
		var c := Corpo.criar(f)
		mundo.add_child(c)
		var onde := Vector2(-11.0 + (i % 6) * 3.4, 70.0 - (i / 6) * 6.0)
		c.position = mundo.no_chao(onde)
		c.rotation.y = 0.35
		if i % 2 == 1 and f.has("ataques"):
			c.atacar(f.ataques[0].get("anim", ""), 0.6, 0.9)
		else:
			c.mover(5.0 if i == 2 else 0.0)
		i += 1
	camera.position = mundo.no_chao(Vector2(-1.5, 79), 4.2)
	camera.look_at(mundo.no_chao(Vector2(-2.6, 66), 0.6))
	camera.fov = 58
	await get_tree().create_timer(0.5).timeout
	await _foto(pasta + "/elenco")
	camera.position = mundo.no_chao(Vector2(-10.2, 73.2), 1.7)
	camera.look_at(mundo.no_chao(Vector2(-11, 70), 1.25))
	camera.fov = 42
	await _foto(pasta + "/kaion")


func _foto(caminho: String) -> void:
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(caminho + ".png")
