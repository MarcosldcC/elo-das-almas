extends Node
## Mede o peso das cenas: triângulos, chamadas de desenho, memória e tempo de processador.
## REINO=3 mede outro reino. SO_MEDIA=1 pula alta e baixa.
## Uso: godot res://testes/peso.tscn   (com --headless mede só o galope: tempo de cada quadro ao carregar pedaços)

var PONTOS := {"aldeia": [Regioes.D_REFUGIO + Vector2(-3, 72.5), -0.6], "mata": [Vector2(-200, 1235), 1.4],
	"cemiterio": [Regioes.D_CEMITERIO + Vector2(62, 21), -0.1], "lago": [Regioes.D_LAGO + Vector2(-60, 22), 1.3]}


func _ready() -> void:
	Jogo.reino = int(OS.get_environment("REINO"))
	var p: Node3D = (load("res://cenas/principal.tscn") as PackedScene).instantiate()
	add_child(p)
	while not p.pronto:
		await get_tree().process_frame
	p._interface.fechar_tela()
	p._no_menu = false
	var reino := Jogo.reino
	Jogo.reiniciar()
	Jogo.reino = reino
	for t: String in ["lobo", "aranha"]:
		Jogo.guardar_alma(t, -1, 9)
	p._criar_jogador()
	p._povoar()
	var j := Jogo.jogador
	Jogo.bloqueado = false
	if reino > 0:
		PONTOS = {"vila": [Reinos.ponto(reino, "vila") + Vector2(0, 14), 0.0], "territorio": [Reinos.ponto(reino, "a") + Vector2(0, 14), 0.0]}
	if DisplayServer.get_name() == "headless":
		await _galope(p)
		get_tree().quit()
		return
	var tela := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(tela, true)
	Opcoes.nitidez = 1
	for q in 3:
		if q != 1 and OS.get_environment("SO_MEDIA") != "":
			continue
		Opcoes.qualidade = q
		Opcoes.aplicar()
		for nome: String in PONTOS:
			p._mundo.focar(PONTOS[nome][0])
			j.global_position = p._mundo.no_chao(PONTOS[nome][0], 0.4)
			await p._mundo.aguardar(PONTOS[nome][0])
			p._mundo.apressar(true)
			while p._mundo.pedacos.progresso(Pedacos.ANEIS[q]) < 1.0:
				await get_tree().process_frame
			p._mundo.apressar(false)
			j._invulneravel = 9999.0
			j.global_position = p._mundo.no_chao(PONTOS[nome][0], 0.4)
			j.girar_camera(PONTOS[nome][1])
			j.centralizar_camera()
			var fisica := 0.0
			var logica := 0.0
			var preparo := 0.0
			var n := 4
			for i in n:
				await get_tree().process_frame
				fisica += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
				logica += Performance.get_monitor(Performance.TIME_PROCESS)
				preparo += RenderingServer.viewport_get_measured_render_time_cpu(tela)
			print("%s %-10s tri %.2f mi  desenhos %d  objetos %d  video %d MB (texturas %d)  fisica %.2f ms  logica %.2f ms  preparo %.2f ms" % [Opcoes.QUALIDADES[q], nome,
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6,
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576,
				fisica / n * 1000, logica / n * 1000, preparo / n])
	get_tree().quit()


## Atravessa o reino a galope e anota quanto cada quadro ocupou o processador.
func _galope(p: Node3D) -> void:
	var j := Jogo.jogador
	Jogo.missao = 4
	Engine.max_fps = 0
	for q in 3:
		Opcoes.qualidade = q
		Opcoes.aplicar()
		Engine.max_fps = 0
		var rota: Array = Regioes.estradas()[4] if Regioes.reino == 0 else Regioes.estradas()[1] + Regioes.estradas()[3]
		await p._mundo.aguardar(rota[0])
		var tempos: Array[float] = []
		var onde: Vector2 = rota[0]
		var proximo := 1
		var antes := Time.get_ticks_usec()
		var fim := antes + 25_000_000
		var buracos := 0
		while Time.get_ticks_usec() < fim and proximo < rota.size():
			var agora := Time.get_ticks_usec()
			var delta := (agora - antes) / 1e6
			antes = agora
			tempos.append(delta * 1000)
			onde = onde.move_toward(rota[proximo], Jogador.GALOPE * delta)
			if onde.distance_to(rota[proximo]) < 0.5:
				proximo += 1
			j._invulneravel = 9999.0
			j.global_position = p._mundo.no_chao(onde, 0.1)
			if not p._mundo.pedacos.pronto_em(onde, 0):
				buracos += 1
			await get_tree().process_frame
		tempos.sort()
		var n := tempos.size()
		print("galope %-6s quadros %d  mediana %.2f ms  99%% %.2f ms  99,9%% %.2f ms  pior %.1f ms  sem chão %d" % [Opcoes.QUALIDADES[q], n, tempos[n / 2], tempos[int(n * 0.99)], tempos[int(n * 0.999)], tempos[-1], buracos])
