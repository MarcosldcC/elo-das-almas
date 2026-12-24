extends Node
## Um robô simples enfrenta cada chefe no nível esperado e relata como foi.
## Uso: godot --headless res://testes/equilibrio.tscn

const LUTAS := [["lobo", 0, false], ["cervo", 4, false], ["ossario", 8, false], ["vorgath", 11, false], ["aldric", 14, true]]


func _ready() -> void:
	var p: Node3D = (load("res://cenas/principal.tscn") as PackedScene).instantiate()
	add_child(p)
	while not p.pronto:
		await get_tree().process_frame
	p._interface.fechar_tela()
	p._no_menu = false
	Jogo.reiniciar()
	p._criar_jogador()
	p._mundo.abrir_trono()
	if "todos" in OS.get_cmdline_user_args():
		for tipo: String in ["bispo", "hjorna", "rei_oco", "khazur", "rainha_tocas", "mae_lodo", "colosso_lodo", "ignar", "ferreiro_infernal", "leviana", "rei_afogado", "menir", "primeiro_druida", "tormenta", "arcanjo",
				"carcereiro", "gemea", "devorador", "cavaleiro_vazio", "dragao_osso", "rainha"]:
			# "-- todos ignar rainha" mede só esses.
			var pedidos := OS.get_cmdline_user_args()
			if pedidos.size() > 1 and not tipo in pedidos:
				continue
			await _lutar(p, tipo, int(Criaturas.DADOS[tipo].nivel) - 1, false)
		get_tree().quit()
		return
	for luta: Array in LUTAS:
		await _lutar(p, luta[0], luta[1], luta[2])
	get_tree().quit()


func _vestir(item: Dictionary) -> Dictionary:
	Jogo.itens.append(item)
	return item


func _lutar(p: Node3D, tipo: String, nivel: int, lamina: bool) -> void:
	Jogo.reiniciar()
	Jogo.nivel = nivel
	# Equipamento de quem veio lutando até aqui: raro, do próprio nível.
	Jogo.equipar(_vestir(Itens.criar("arma", "espada", 14, 4) if lamina else Itens.criar("arma", "espada", maxi(nivel, 1), 0 if nivel < 3 else (1 if nivel < 12 else 2))))
	if nivel > 3:
		Jogo.equipar(_vestir(Itens.criar("armadura", "malha", nivel, 1 if nivel < 12 else 2)))
	Jogo.pontos_talento = nivel
	for ramo: Array in Talentos.RAMOS.values():
		for t: String in ramo:
			Jogo.aprender(t)
	for i in nivel * 3:
		Jogo.atributos[["forca", "vitalidade", "forca", "vitalidade", "agilidade"][i % 5]] += 1
	Jogo.guardar_alma("lobo" if nivel < 6 else "esquecido", -1, maxi(nivel, 1))
	var j := Jogo.jogador
	j.restaurar()
	p._povoar()
	var chefe: Criatura
	if p._fichas.any(func(f: Dictionary) -> bool: return f.tipo == tipo):
		chefe = p.inimigo_mais_perto(tipo, Regioes.BOSQUE)
	else:
		await p._mundo.aguardar(Vector2(340, 1650))
		chefe = p._criar_inimigo(tipo, Vector2(340, 1650))
	j.global_position = chefe.global_position
	await p._mundo.aguardar(Vector2(chefe.casa.x, chefe.casa.z))
	j.global_position = chefe.global_position + Vector3(0, 0.5, 6)
	j.invocar_almas()
	Jogo.bloqueado = false
	var inicio := Time.get_ticks_msec()
	while is_instance_valid(chefe) and not chefe.morto and not j.morto and Time.get_ticks_msec() - inicio < 150000:
		await get_tree().physics_frame
		var d := chefe.global_position - j.global_position
		j.girar_camera(atan2(-d.x, -d.z))
		var perigo := chefe._estado == Criatura.Estado.PREPARANDO and chefe._tempo > float(chefe._ataque.prep) - 0.2
		# O robô só reage a parte dos golpes, como alguém aprendendo.
		if perigo and randf() < 0.09:
			Input.action_press("esquerda")
			j._esquivar()
			Input.action_release("esquerda")
		elif j.espera_tecnica <= 0.0 and j._estado == Jogador.Estado.LIVRE and j.distancia_ate(chefe) < 4.0 and j.folego > 40.0:
			j._usar_tecnica()
		elif j.vida < j.vida_maxima * 0.4 and Jogo.pocoes > 0:
			j._beber()
		elif j.distancia_ate(chefe) > 1.7:
			Input.action_press("frente")
			continue
		else:
			j._pedir_golpe()
		Input.action_release("frente")
	Input.action_release("frente")
	var venceu := not j.morto and (not is_instance_valid(chefe) or chefe.morto)
	print("%-10s nv%2d  %s  %3ds  vida %d/%d  pocoes %d  vida do chefe %d" % [tipo, nivel, "VENCEU" if venceu else "perdeu",
		(Time.get_ticks_msec() - inicio) / 1000, int(j.vida), int(j.vida_maxima), Jogo.pocoes, 0 if venceu else int(chefe.vida)])
	Jogo.bloqueado = true
	await get_tree().create_timer(4.0).timeout
	p._interface._dialogo.visible = false
	p._limpar_inimigos()
