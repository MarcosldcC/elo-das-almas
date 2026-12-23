extends Node
## Teste de ponta a ponta: joga a história inteira sozinho e confere cada etapa.
## Uso: godot --headless res://testes/roteiro.tscn
## Com "-- --fotos=PASTA" (e sem --headless) também grava imagens.

var _falhas := 0
var _pasta := ""
var _p: Node3D
var _acelerar := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for argumento in OS.get_cmdline_user_args():
		if argumento.begins_with("--fotos="):
			_pasta = argumento.trim_prefix("--fotos=")
	Jogo.apagar_gravacao()
	_p = (load("res://cenas/principal.tscn") as PackedScene).instantiate()
	add_child(_p)
	while not _p.pronto:
		await get_tree().process_frame
	await _espera(1.0)
	await _foto("01_menu")
	_p._interface.fechar_tela()
	_p._comecar(false)
	await _espera(1.2)
	await _foto("02_traicao")
	_acelerar = true
	await _ate(func() -> bool: return is_instance_valid(Jogo.jogador) and not Jogo.bloqueado, 40.0, "abertura termina")
	_acelerar = false
	_confere(Jogo.nivel == 0 and Jogo.missao == 0, "começa no nível zero")
	await _espera(1.0)
	await _foto("03_refugio")
	await _passeio()
	await _combate_real()
	await _historia()
	print("RESULTADO: %s" % ("TUDO CERTO" if _falhas == 0 else "%d FALHAS" % _falhas))
	get_tree().quit(_falhas)


func _process(_delta: float) -> void:
	if _acelerar:
		_p._interface._avancar = true


func _passeio() -> void:
	if _pasta == "":
		return
	Jogo.jogador._invulneravel = 9999.0
	var pontos := {"04_bosque": [Vector2(4, 44), 0.1], "05_lago": [Vector2(-56, 26), 1.3], "06_cemiterio": [Vector2(60, 27), -0.2],
		"07_caldeira": [Vector2(-62, -48), 0.1], "08_trono": [Vector2(28, -66), 0.0]}
	for nome: String in pontos:
		if nome in OS.get_environment("PULAR"):
			continue
		_mover(pontos[nome][0], pontos[nome][1])
		await _espera(1.3)
		await _foto(nome)
	Jogo.jogador._invulneravel = 0.0
	_mover(Vector2(0, 66), 0.0)
	_p._povoar()
	await _espera(0.5)
	_apertar("painel")
	await _espera(0.4)
	await _foto("09_atributos")
	_p._interface.fechar_tela()
	_apertar("mapa")
	await _espera(0.4)
	await _foto("09_mapa")
	_p._interface.fechar_tela()


## Luta de verdade contra um lobo, usando só os controles.
func _combate_real() -> void:
	_mover(Vector2(5, 45), 0.0)
	await _espera(0.4)
	var alvo: Criatura = _p._inimigos[0]
	var fotografou := false
	for i in 200:
		if alvo.morto or Jogo.jogador.morto:
			break
		var d := alvo.global_position - Jogo.jogador.global_position
		Jogo.jogador.girar_camera(atan2(-d.x, -d.z))
		if Jogo.jogador.distancia_ate(alvo) > 1.6:
			Input.action_press("frente")
		else:
			Input.action_release("frente")
			_apertar("atacar")
			if not fotografou and _pasta != "":
				fotografou = true
				await _espera(0.2)
				await _foto("10_combate")
		await _espera(0.1)
	Input.action_release("frente")
	_confere(alvo.morto, "os golpes derrotam um lobo")
	_confere(Jogo.nivel > 0, "derrotar dá experiência e nível (nível %d)" % Jogo.nivel)
	var vida := Jogo.jogador.vida
	Jogo.jogador._invulneravel = 0.0
	Jogo.jogador.receber_dano(10.0, Vector3.ZERO)
	_confere(Jogo.jogador.vida < vida, "o jogador sente dano")


func _historia() -> void:
	await _falar("tome")
	_confere(Jogo.missao == 1, "Tomé libera a missão dos lobos")
	for i in 3:
		await _derrotar("lobo")
	_confere(Jogo.missao == 2, "três lobos completam a missão")
	var almas := get_tree().get_nodes_in_group("almas")
	_confere(not almas.is_empty(), "inimigo solta alma")
	(almas[-1] as Alma).prender()
	await _espera(0.3)
	_confere(Jogo.almas.size() == 1 and Jogo.jogador.aliados.size() == 1, "alma presa vira aliada")
	_confere(Jogo.missao == 3, "prender alma avança a história")
	var antes := Jogo.jogador.mana
	_apertar("habilidade")
	await _espera(0.3)
	_confere(Jogo.jogador.mana < antes, "poder da alma gasta mana")
	Jogo.gastar_ponto("forca")
	_confere(Jogo.atributos.forca == 6, "ponto de atributo aplicado")
	for chefe: String in ["cervo", "ossario", "vorgath"]:
		await _derrotar(chefe)
	_confere(Jogo.missao == Missoes.MISSAO_FORJA, "três fragmentos reunidos")
	await _falar("brasa")
	await _espera(1.6)
	_confere(Jogo.tem_lamina and not is_instance_valid(_p._mundo._barreira), "lâmina forjada e barreira aberta")
	Jogo.gravar()
	var nivel := Jogo.nivel
	_confere(Jogo.carregar() and Jogo.nivel == nivel and Jogo.tem_lamina and Jogo.almas.size() == 1, "gravação volta igual")
	# Morte comum devolve à fogueira.
	Jogo.jogador._invulneravel = 0.0
	_acelerar = true
	Jogo.jogador.receber_dano(99999.0, Vector3.ZERO)
	await _espera(1.0)
	await _ate(func() -> bool: return not Jogo.jogador.morto and not Jogo.bloqueado, 15.0, "volta à fogueira depois de morrer")
	_acelerar = false
	_mover(Vector2(28, -76), 0.0)
	await _espera(1.6)
	await _foto("11_aldric")
	_acelerar = true
	_achar("aldric").receber_dano(999999.0, Jogo.jogador.global_position)
	await _ate(func() -> bool: return _p._interface._dialogo_opcoes.visible, 25.0, "escolha final aparece")
	await _foto("12_escolha")
	(_p._interface._dialogo_opcoes.get_child(1) as Button).pressed.emit()
	await _ate(func() -> bool: return not Jogo.bloqueado, 15.0, "final fecha")
	_acelerar = false
	_confere(Jogo.missao == Missoes.LISTA.size() - 1 and "aldric" in Jogo.almas, "capítulo 1 concluído")
	await _espera(1.0)
	await _foto("13_fim")


func _falar(chave: String) -> void:
	_mover(Vector2(_p._moradores[chave].position.x, _p._moradores[chave].position.z + 2.0), 0.0)
	await _espera(0.2)
	_acelerar = true
	_apertar("interagir")
	await _espera(0.2)
	await _ate(func() -> bool: return not Jogo.bloqueado, 20.0, "conversa com %s" % chave)
	_acelerar = false


func _achar(tipo: String) -> Criatura:
	for inimigo: Criatura in _p._inimigos:
		if is_instance_valid(inimigo) and inimigo.tipo == tipo and not inimigo.morto:
			return inimigo
	return null


func _derrotar(tipo: String) -> void:
	var inimigo := _achar(tipo)
	if inimigo == null:
		_confere(false, "existe %s no mapa" % tipo)
		return
	Jogo.jogador._invulneravel = 9999.0
	_mover(Vector2(inimigo.global_position.x, inimigo.global_position.z + 5.0), 0.0)
	await _espera(2.0)
	if inimigo.chefe:
		await _foto("chefe_" + tipo)
		inimigo.receber_dano(inimigo.vida_maxima * 0.6, Jogo.jogador.global_position)
		await _espera(1.5)
	inimigo.receber_dano(999999.0, Jogo.jogador.global_position)
	await _espera(0.6)


func _mover(p: Vector2, guinada: float) -> void:
	Jogo.jogador.global_position = _p._mundo.no_chao(p, 0.4)
	Jogo.jogador.velocity = Vector3.ZERO
	Jogo.jogador.girar_camera(guinada)
	Jogo.jogador.corpo.rotation.y = guinada + PI


func _apertar(acao: String) -> void:
	var evento := InputEventAction.new()
	evento.action = acao
	evento.pressed = true
	Input.parse_input_event(evento)


func _espera(segundos: float) -> void:
	await get_tree().create_timer(segundos).timeout


func _ate(condicao: Callable, limite: float, nome: String) -> void:
	var fim := Time.get_ticks_msec() + int(limite * 4000)
	while not condicao.call() and Time.get_ticks_msec() < fim:
		await get_tree().process_frame
	_confere(condicao.call(), nome)


func _confere(certo: bool, nome: String) -> void:
	print("%s  %s" % ["ok   " if certo else "FALHA", nome])
	if not certo:
		_falhas += 1


func _foto(nome: String) -> void:
	if _pasta == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_pasta, nome])
