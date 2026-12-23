extends Node
## Mede o peso das cenas: triângulos, chamadas de desenho, memória e tempo de processador.
## Uso: godot res://testes/peso.tscn

const PONTOS := {"aldeia": [Vector2(-3, 72.5), -0.6], "mata": [Vector2(4, 46), 0.0], "cemiterio": [Vector2(62, 21), -0.1], "trono": [Vector2(28, -76), 0.0]}


func _ready() -> void:
	var p: Node3D = (load("res://cenas/principal.tscn") as PackedScene).instantiate()
	add_child(p)
	while not p.pronto:
		await get_tree().process_frame
	p._interface.fechar_tela()
	p._no_menu = false
	Jogo.reiniciar()
	Jogo.almas.assign(["lobo", "aranha"])
	p._criar_jogador()
	p._povoar()
	var j := Jogo.jogador
	Jogo.bloqueado = false
	var tela := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(tela, true)
	for q in 3:
		Jogo.qualidade = q
		p._mundo.aplicar_qualidade()
		for nome: String in PONTOS:
			if q > 0 and nome != "mata":
				continue
			j._invulneravel = 9999.0
			j.global_position = p._mundo.no_chao(PONTOS[nome][0], 0.4)
			j.girar_camera(PONTOS[nome][1])
			j.centralizar_camera()
			var fisica := 0.0
			var logica := 0.0
			var preparo := 0.0
			var n := 40 if DisplayServer.get_name() == "headless" else 5
			for i in n:
				await get_tree().process_frame
				fisica += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
				logica += Performance.get_monitor(Performance.TIME_PROCESS)
				preparo += RenderingServer.viewport_get_measured_render_time_cpu(tela)
			print("%s %-10s tri %.2f mi  desenhos %d  objetos %d  video %d MB (texturas %d)  fisica %.2f ms  logica %.2f ms  preparo %.2f ms" % [Jogo.QUALIDADES[q], nome,
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6,
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576,
				fisica / n * 1000, logica / n * 1000, preparo / n])
	get_tree().quit()
