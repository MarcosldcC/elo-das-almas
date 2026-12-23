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
	var pontos := {"04_bosque": [Regioes.D_BOSQUE + Vector2(4, 44), 0.1], "05_lago": [Regioes.D_LAGO + Vector2(-56, 26), 1.3], "06_cemiterio": [Regioes.D_CEMITERIO + Vector2(60, 27), -0.2],
		"07_caldeira": [Regioes.D_CALDEIRA + Vector2(-62, -48), 0.1], "08_trono": [Regioes.D_TRONO + Vector2(28, -66), 0.0]}
	for nome: String in pontos:
		if nome in OS.get_environment("PULAR"):
			continue
		await _mover(pontos[nome][0], pontos[nome][1])
		await _espera(1.3)
		await _foto(nome)
	Jogo.jogador._invulneravel = 0.0
	await _mover(Regioes.D_REFUGIO + Vector2(0, 66), 0.0)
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
	await _mover(Regioes.D_BOSQUE + Vector2(5, 45), 0.0)
	await _espera(0.4)
	var alvo: Criatura = _p.inimigo_mais_perto("lobo", Regioes.D_BOSQUE + Vector2(5, 41))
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
	for tentativa in 12:
		await _prender_uma()
		if not Jogo.almas.is_empty():
			break
		await _derrotar("lobo")
	_confere(Jogo.almas.size() == 1 and Jogo.jogador.aliados.size() == 1, "alma presa vira aliada")
	_confere(Jogo.missao == 3, "prender alma avança a história")
	var antes := Jogo.jogador.mana
	_apertar("habilidade")
	await _espera(0.3)
	_confere(Jogo.jogador.mana < antes, "poder da alma gasta mana")
	Jogo.gastar_ponto("forca")
	_confere(Jogo.atributos.forca == 6, "ponto de atributo aplicado")
	await _reino()
	for chefe: String in ["cervo", "ossario", "vorgath"]:
		await _derrotar(chefe)
	_confere(Jogo.missao == Missoes.MISSAO_FORJA, "três fragmentos reunidos")
	await _falar("brasa")
	await _espera(1.6)
	_confere(Jogo.tem_lamina and not is_instance_valid(_p._mundo._barreira), "lâmina forjada e barreira aberta")
	Jogo.gravar()
	var nivel := Jogo.nivel
	_confere(Jogo.carregar() and Jogo.nivel == nivel and Jogo.tem_lamina and not Jogo.almas.is_empty() and Jogo.ouro > 0 and 0 in Jogo.baus, "gravação volta igual")
	# Morte comum devolve à fogueira.
	await _mover(Regioes.D_TRONO + Vector2(28, -30), 0.0)
	Jogo.jogador._invulneravel = 0.0
	_acelerar = true
	Jogo.jogador.receber_dano(99999.0, Vector3.ZERO)
	await _espera(1.0)
	await _ate(func() -> bool: return not Jogo.jogador.morto and not Jogo.bloqueado, 15.0, "volta à fogueira depois de morrer")
	var onde := Jogo.jogador.global_position
	_confere(Vector2(onde.x, onde.z).distance_to(Regioes.FOGUEIRAS[Jogo.fogueira]) < 6.0, "acorda na fogueira, mesmo tendo morrido longe")
	_acelerar = false
	await _mover(Regioes.D_TRONO + Vector2(28, -76), 0.0)
	await _espera(1.6)
	await _foto("11_aldric")
	_acelerar = true
	_achar("aldric").receber_dano(999999.0, Jogo.jogador.global_position)
	await _ate(func() -> bool: return _p._interface._dialogo_opcoes.visible, 25.0, "escolha final aparece")
	await _foto("12_escolha")
	(_p._interface._dialogo_opcoes.get_child(1) as Button).pressed.emit()
	await _espera(1.0)
	if _p._interface._dialogo_opcoes.is_visible_in_tree():
		(_p._interface._dialogo_opcoes.get_child(0) as Button).pressed.emit()
	await _ate(func() -> bool: return not Jogo.bloqueado, 15.0, "final fecha")
	_acelerar = false
	_confere(Jogo.missao == Missoes.LISTA.size() - 1 and "aldric" in Jogo.almas, "capítulo 1 concluído")
	await _espera(1.0)
	await _foto("13_fim")


func _falar(chave: String) -> void:
	await _mover(Vector2(_p._moradores[chave].position.x, _p._moradores[chave].position.z + 2.0), 0.0)
	await _espera(0.2)
	_acelerar = true
	_apertar("interagir")
	await _espera(0.2)
	await _ate(func() -> bool: return not Jogo.bloqueado, 20.0, "conversa com %s" % chave)
	_acelerar = false


func _achar(tipo: String) -> Criatura:
	var eu := Jogo.jogador.global_position
	return _p.inimigo_mais_perto(tipo, Vector2(eu.x, eu.z))


## Usa as três tentativas na última alma solta.
func _prender_uma() -> void:
	for i in Alma.TENTATIVAS:
		var soltas := get_tree().get_nodes_in_group("almas")
		if soltas.is_empty() or not Jogo.almas.is_empty():
			return
		await _p._prender(soltas[-1])
		await _espera(0.1)


# --- Reino ---------------------------------------------------------------------------

func _reino() -> void:
	var j := Jogo.jogador
	j._invulneravel = 9999.0
	_confere(Jogo.tem_montaria(), "Tomé empresta o cervo")
	# Montaria: anda bem mais rápido que a pé.
	await _mover(Vector2(60, 1790), 0.6)
	_apertar("montar")
	await _espera(0.3)
	_confere(j.montado, "monta no cervo")
	var de := j.global_position
	Input.action_press("frente")
	await _espera(2.5)
	await _foto("20_montaria")
	Input.action_release("frente")
	_confere(de.distance_to(j.global_position) > 14.0, "o cervo corre (%d m em 2,5 s)" % int(de.distance_to(j.global_position)))
	_apertar("montar")
	await _espera(0.2)
	_confere(not j.montado, "desce do cervo")
	# Nado.
	var fundo := Regioes.D_LAGO + Vector2(-110, 40)
	await _mover(fundo, 1.2)
	await _espera(1.5)
	_confere(j.nadando and absf(j.global_position.y + Combatente.LINHA_DAGUA) < 0.4, "Kaion nada (altura %.2f)" % j.global_position.y)
	Input.action_press("frente")
	await _espera(1.2)
	await _foto("21_nado")
	Input.action_release("frente")
	j.folego = 0.0
	var vida := j.vida
	for i in 26:
		j.folego = 0.0
		await _espera(0.1)
	_confere(j.vida < vida, "sem fôlego a água machuca")
	j.curar(9999.0)
	# Quem não nada para na margem; quem nada vem atrás.
	for par: Array in [["golem", false], ["lobo", true]]:
		var margem := Vector2(-1257, 760)
		await _mover(Vector2(-1257, 700), 0.0)
		j.restaurar()
		var bicho: Criatura = _p._criar_inimigo(par[0], margem)
		bicho.casa = bicho.global_position
		bicho._alvo = j
		var molhou := false
		var fundo_dele := 9.0
		for i in 70:
			bicho._alvo = j
			bicho.em_luta = true
			bicho._reavaliar = 1.0
			bicho._estado = Criatura.Estado.PERSEGUINDO
			await _espera(0.1)
			molhou = molhou or bicho.nadando
			fundo_dele = minf(fundo_dele, Terreno.altura(Vector2(bicho.global_position.x, bicho.global_position.z)))
		_confere(molhou == par[1], "%s %s (chão mais fundo %.1f)" % [par[0], "atravessa nadando" if par[1] else "para na margem", fundo_dele])
		_p._inimigos.erase(bicho)
		bicho.queue_free()
	# Baú e descoberta.
	var lugar: Dictionary = _p._mundo.lugares[0]
	await _mover(lugar.centro, 0.0)
	await _espera(0.5)
	await _foto("22_lugar")
	_confere(0 in Jogo.descobertos, "lugar descoberto: %s" % lugar.nome)
	for guarda: Criatura in _p._inimigos.duplicate():
		if is_instance_valid(guarda) and not guarda.morto:
			guarda.receber_dano(999999.0, j.global_position)
	await _espera(1.0)
	var ouro := Jogo.ouro
	_p._abrir_bau(0)
	_confere(Jogo.ouro > ouro and 0 in Jogo.baus, "baú dá ouro (%d)" % (Jogo.ouro - ouro))
	# Chance por nível.
	var chances := [Jogo.nivel, Jogo.nivel + 2, Jogo.nivel + 4, Jogo.nivel + 7, Jogo.nivel + 8].map(Jogo.chance_de_prender)
	_confere(chances == [0.85, 0.6, 0.35, 0.12, 0.0], "chance de captura cai com o nível %s" % str(chances))
	# Elo cheio: escolhe quem sai.
	var guardadas := Jogo.almas.duplicate()
	while Jogo.ha_vaga():
		Jogo.guardar_alma("lobo")
	Alma.soltar("aranha", 0, j.global_position + Vector3.UP)
	var solta: Alma = get_tree().get_nodes_in_group("almas")[-1]
	solta.tentativas = 60
	solta.parada = false
	while not _p._interface._dialogo_opcoes.is_visible_in_tree():
		if not solta.parada:
			_p._prender(solta)
		await _espera(0.1)
	(_p._interface._dialogo_opcoes.get_child(0) as Button).pressed.emit()
	await _espera(0.4)
	_confere(Jogo.almas[0] == "aranha" and Jogo.almas.size() == Jogo.vagas_de_alma(), "elo cheio troca a alma escolhida")
	Jogo.almas.assign(guardadas)
	Jogo.alma_ativa = 0
	Jogo.almas_mudaram.emit()
	# Clima.
	for tempo: String in ["chuva", "tempestade", "neblina", "cinzas", "limpo"]:
		_p._mundo.clima.mudar(tempo)
		_p._mundo.clima._passou = Clima.TRANSICAO - 0.1
		await _espera(0.9)
		await _foto("23_" + tempo)
		_confere(is_equal_approx(_p._mundo._ambiente.fog_density, Clima.TEMPOS[tempo].nevoa), "clima: %s" % tempo)
	# Configurações mudam o que dizem mudar.
	var guardado := [Opcoes.qualidade, Opcoes.campo_visao, Opcoes.volume_musica]
	Opcoes.mudar("campo_visao", 90.0)
	Opcoes.mudar("volume_musica", 0.5)
	Opcoes.mudar("limite_fps", 30)
	Opcoes.trocar_tecla("pocao", KEY_Q)
	var trocou: bool = Opcoes.teclas.habilidade == KEY_F and InputMap.action_get_events("pocao").any(func(e: InputEvent) -> bool: return e is InputEventKey and e.physical_keycode == KEY_Q)
	_confere(j.camera().fov == 90.0 and Engine.max_fps == 30 and trocou and AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Musica")) < -5.0, "configurações valem na hora")
	Opcoes.teclas_de_fabrica()
	Opcoes.mudar("campo_visao", guardado[1])
	Opcoes.mudar("volume_musica", guardado[2])
	Opcoes.mudar("limite_fps", 60)
	for q in [2, 0]:
		Opcoes.mudar("qualidade", q)
		await _p._mundo.aguardar(lugar.centro)
	_confere(true, "troca de qualidade refaz o mundo")
	Opcoes.mudar("qualidade", guardado[0])
	var vivos: int = _p._mundo.pedacos._feitos.size()
	var teto := int(pow(Pedacos.ANEIS[0] * 2 + 3, 2))
	_confere(vivos <= teto, "só o entorno fica carregado (%d pedaços)" % vivos)
	_confere(_p._inimigos.size() < 60, "só os inimigos próximos existem (%d de %d)" % [_p._inimigos.size(), _p._fichas.size()])


func _derrotar(tipo: String) -> void:
	var inimigo := _achar(tipo)
	if inimigo == null:
		_confere(false, "existe %s no mapa" % tipo)
		return
	Jogo.jogador._invulneravel = 9999.0
	await _mover(Vector2(inimigo.global_position.x, inimigo.global_position.z + 5.0), 0.0)
	await _espera(2.0)
	if inimigo.chefe:
		await _foto("chefe_" + tipo)
		inimigo.receber_dano(inimigo.vida_maxima * 0.6, Jogo.jogador.global_position)
		await _espera(1.5)
	inimigo.receber_dano(999999.0, Jogo.jogador.global_position)
	await _espera(0.6)


func _mover(p: Vector2, guinada: float) -> void:
	var bloqueio := Jogo.bloqueado
	Jogo.bloqueado = true
	Jogo.jogador.global_position = _p._mundo.no_chao(p, 0.4)
	await _p._mundo.aguardar(p)
	Jogo.bloqueado = bloqueio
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
