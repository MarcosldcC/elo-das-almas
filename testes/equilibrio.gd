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
	for luta: Array in LUTAS:
		await _lutar(p, luta[0], luta[1], luta[2])
	get_tree().quit()


func _lutar(p: Node3D, tipo: String, nivel: int, lamina: bool) -> void:
	Jogo.reiniciar()
	Jogo.nivel = nivel
	Jogo.tem_lamina = lamina
	for i in nivel * 3:
		Jogo.atributos[["forca", "vitalidade", "agilidade"][i % 3]] += 1
	Jogo.almas.append("lobo" if nivel < 6 else "esquecido")
	var j := Jogo.jogador
	j.restaurar()
	p._povoar()
	var chefe: Criatura = p.inimigo_mais_perto(tipo, Regioes.BOSQUE)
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
