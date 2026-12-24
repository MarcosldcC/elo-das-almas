extends Node3D
## Fotografa o elenco e os cenários. Uso: godot res://testes/fotos.tscn -- PASTA [elenco|reino|jogo]

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var pasta := args[0]
	var modo := args[1] if args.size() > 1 else ""
	if modo == "jogo":
		await _jogo(pasta)
		get_tree().quit()
		return
	if modo == "telas":
		await _telas(pasta)
		get_tree().quit()
		return
	if modo == "reino":
		await _reino(pasta)
		get_tree().quit()
		return
	var mundo := Mundo.new()
	Jogo.mundo = mundo
	add_child(mundo)
	var camera := Camera3D.new()
	camera.fov = 62.0
	add_child(camera)
	await mundo.aguardar(Regioes.REFUGIO)
	await _elenco(mundo, camera, pasta)
	get_tree().quit()


## Passeia pelo reino. SO=nome1,nome2 fotografa só alguns pontos; REINO=3 vai a outro reino.
func _reino(pasta: String) -> void:
	var p := await _abrir_jogo()
	var m: Mundo = p._mundo
	var j := Jogo.jogador
	var santuario := {}
	for lugar in m.lugares:
		if not santuario.has(lugar.tipo):
			santuario[lugar.tipo] = lugar
	var cenas := {
		"aldeia": [Regioes.D_REFUGIO + Vector2(-3, 72.5), -0.6], "estrada": [Vector2(60, 1790), 0.5], "mata": [Vector2(-200, 1235), 1.4], "lago": [Regioes.D_LAGO + Vector2(-60, 22), 1.3],
		"nado": [Regioes.D_LAGO + Vector2(-110, 40), 0.6], "ponte": [Vector2(60, 450), 0.0], "cemiterio": [Regioes.D_CEMITERIO + Vector2(62, 21), -0.1], "caldeira": [Regioes.D_CALDEIRA + Vector2(-66, -44), 0.1],
		"trono": [Regioes.D_TRONO + Vector2(28, -48), 0.0], "montaria": [Vector2(240, 1190), -1.2], "tempestade": [Vector2(200, -880), 0.4], "neblina": [Vector2(-1390, 180), 0.2], "cinzas": [Vector2(-1190, -760), 0.2],
	}
	for tipo: String in santuario:
		cenas["l_" + tipo] = [santuario[tipo].centro + Vector2(0, 11), 0.0]
	if Regioes.reino > 0:
		var r := Regioes.reino
		var norte := Reinos.ponto(r, "arena")
		cenas = {}
		for nome: String in ["vila", "a", "b", "masmorra", "arena"]:
			var meio := Reinos.ponto(r, nome)
			var rumo := (norte - meio).angle() if nome != "arena" else (norte - Vector2.ZERO).angle()
			cenas["%d_%s" % [r, nome]] = [meio - Vector2.from_angle(rumo) * (9.0 if nome != "arena" else 13.0), -rumo - PI * 0.5]
	var so := OS.get_environment("SO")
	for nome: String in cenas:
		if so != "" and not nome in so.split(","):
			continue
		j.desmontar()
		Jogo.bloqueado = true
		j.global_position = m.no_chao(cenas[nome][0], 0.2)
		await m.aguardar(cenas[nome][0])
		m.apressar(true)
		while m.pedacos.progresso(Pedacos.ANEIS[Opcoes.qualidade]) < 1.0:
			await get_tree().process_frame
		m.apressar(false)
		j.global_position = m.no_chao(cenas[nome][0], 0.2)
		j.girar_camera(cenas[nome][1])
		j.corpo.rotation.y = float(cenas[nome][1]) + PI
		j._inclinacao = -0.16
		j.centralizar_camera()
		Jogo.bloqueado = false
		if nome == "montaria":
			j._alternar_montaria()
		if nome in ["tempestade", "neblina", "cinzas"]:
			m.clima.mudar(nome)
			m.clima._passou = Clima.TRANSICAO
			m.clima._estado = Clima.TEMPOS[nome].duplicate()
			m.clima._pintar()
		if nome in ["montaria", "nado"]:
			Input.action_press("frente")
		await get_tree().create_timer(1.6).timeout
		if OS.get_environment("HORA") != "":
			Jogo.hora = float(OS.get_environment("HORA"))
			m.clima._pintar()
			await get_tree().create_timer(0.3).timeout
		await _foto(pasta + "/r_" + nome)
		Input.action_release("frente")


func _abrir_jogo() -> Node3D:
	Jogo.apagar_gravacao()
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
	Jogo.tutorial = 99
	Jogo.nivel = 9 if reino == 0 else int(Reinos.FICHAS[reino].nivel)
	Jogo.pontos = 5
	Jogo.missao = 4
	Jogo.xp = 120
	Jogo.ouro = 340
	Jogo.atributos.espirito = 12
	for t: String in ["lobo", "aranha", "cervo"]:
		Jogo.guardar_alma(t, -1, 9)
	Jogo.alma_ativa = 1
	p._criar_jogador()
	p._povoar()
	Jogo.jogador._invulneravel = 9999.0
	Jogo.bloqueado = false
	return p


## Casas, portais, dungeons e painéis novos.
func _telas(pasta: String) -> void:
	var p := await _abrir_jogo()
	var m: Mundo = p._mundo
	var j := Jogo.jogador
	var i := p._interface as Interface
	Jogo.missao = 8
	Jogo.ouro = 5400
	Jogo.minerio = 22
	Jogo.pontos_talento = 6
	for k in 17:
		Jogo.guardar_item(Itens.sortear(9, 6.0))
	Jogo.usando.reserva = Jogo.itens[1].id
	for item in Jogo.itens:
		if item.lugar == "armadura":
			Jogo.equipar(item)
	for t: String in ["pele_dura", "folego_longo", "pes_leves", "voz_mansa", "laco_forte"]:
		Jogo.talentos.append(t)
	var mover := func(onde: Vector2, guinada: float) -> void:
		j.global_position = m.no_chao(onde, 0.2)
		await m.aguardar(onde)
		j.girar_camera(guinada)
		j.corpo.rotation.y = guinada + PI
		j._inclinacao = -0.14
		j.centralizar_camera()
		await get_tree().create_timer(1.4).timeout
	var so := OS.get_environment("SO")
	var quer := func(nome: String) -> bool: return so == "" or nome in so.split(",")
	var casa: Node3D
	for ponto in m.pontos:
		if ponto.tipo == "porta":
			casa = (ponto.no as Node3D).get_parent()
			break
	if quer.call("vila"):
		await mover.call(Regioes.D_REFUGIO + Vector2(3, 58), PI + 0.15)
		await _foto(pasta + "/t_vila")
	if quer.call("casa"):
		await mover.call(Vector2(casa.position.x, casa.position.z), casa.rotation.y)
		j.global_position = casa.to_global(Vector3(2.6, 0.3, 2.2))
		j.girar_camera(casa.rotation.y + 0.75)
		await get_tree().create_timer(0.8).timeout
		await _foto(pasta + "/t_casa")
	if quer.call("noite"):
		Jogo.hora = 21.5
		m.clima._pintar()
		await mover.call(Regioes.D_REFUGIO + Vector2(-3, 70), -0.4)
		await _foto(pasta + "/t_noite")
		Jogo.hora = 10.0
		m.clima._pintar()
	if quer.call("portais"):
		await mover.call(Missoes.PORTAIS + Vector2(0, 15), 0.0)
		await _foto(pasta + "/t_portais")
	if quer.call("escolha"):
		i.escolher_arma()
		await _foto(pasta + "/t_escolha")
		i.fechar_tela()
	for aba in 4:
		if quer.call("painel"):
			i._abrir_atributos()
			(i._tela.find_children("*", "Painel", true, false)[0] as Painel).abrir(aba)
			await _foto(pasta + "/t_painel_%d" % aba)
			i.fechar_tela()
	if quer.call("forja"):
		i.abrir_forja()
		await _foto(pasta + "/t_forja")
		i.fechar_tela()
	Jogo.bloqueado = false
	for tema: Array in [["umbraval", 1, ""], ["abismo", 2, ""], ["gelo", 1, ""], ["fogo", 1, ""], ["umbraval", 5, "bispo"], ["abismo", 25, "dragao_osso"], ["abismo", 30, "rainha"]]:
		var nome := "d_%s_%d" % [tema[0], tema[1]]
		if not quer.call(nome):
			continue
		p._limpar_inimigos()
		var d := Masmorra.nova(tema[0], tema[1], 12, ["esquecido", "velador"], tema[2], 7)
		p._descida = {"abismo": tema[0] == "abismo", "andar": tema[1], "ouro": 0, "retorno": Vector3.ZERO}
		m.entrar_na_masmorra(d)
		for ficha: Array in d.inimigos:
			p._criar_inimigo(ficha[0], ficha[1], ficha[2])
		j.global_position = (d.entrada + Vector3(0, 0, -6.0)) if tema[2] != "" else Vector3(d.inimigos[0][1].x, Masmorra.FUNDO + 0.3, d.inimigos[0][1].y + 3.0)
		j.girar_camera(0.0)
		j._inclinacao = -0.12
		j.centralizar_camera()
		await get_tree().create_timer(2.0).timeout
		await _foto(pasta + "/t_" + nome)
	m.sair_da_masmorra()


## Monta situações de jogo e fotografa a interface em cada uma.
func _jogo(pasta: String) -> void:
	var p := await _abrir_jogo()
	var j := Jogo.jogador
	p._interface._abrir_pausa()
	p._interface._abrir_configuracoes(p._interface._abrir_pausa)
	await _foto(pasta + "/j_config_video")
	(p._interface._tela.find_children("*", "Configuracoes", true, false)[0] as Configuracoes)._abrir(1)
	await _foto(pasta + "/j_config_teclas")
	p._interface._abrir_pausa()
	await _foto(pasta + "/j_pausa")
	p._interface.fechar_tela()
	j.global_position = p._mundo.no_chao(Regioes.D_REFUGIO + Vector2(-3, 71), 0.4)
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
		c.position = mundo.no_chao(Regioes.D_REFUGIO + onde)
		c.rotation.y = 0.35
		if i % 2 == 1 and f.has("ataques"):
			c.atacar(f.ataques[0].get("anim", ""), 0.6, 0.9)
		else:
			c.mover(5.0 if i == 2 else 0.0)
		i += 1
	camera.position = mundo.no_chao(Regioes.D_REFUGIO + Vector2(-1.5, 79), 4.2)
	camera.look_at(mundo.no_chao(Regioes.D_REFUGIO + Vector2(-2.6, 66), 0.6))
	camera.fov = 58
	await get_tree().create_timer(0.5).timeout
	await _foto(pasta + "/elenco")
	camera.position = mundo.no_chao(Regioes.D_REFUGIO + Vector2(-10.2, 73.2), 1.7)
	camera.look_at(mundo.no_chao(Regioes.D_REFUGIO + Vector2(-11, 70), 1.25))
	camera.fov = 42
	await _foto(pasta + "/kaion")


func _foto(caminho: String) -> void:
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(caminho + ".png")
