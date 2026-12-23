extends Node3D
## Conduz a partida: menu, abertura, inimigos, diálogos, chefes e descanso.

const ALCANCE_INTERACAO := 3.4
const SEM_COROA := {"man_ranger": Criaturas._VESTE_NOBRE, "man_hair": ["Hair_Man_Long", "Beard_Short"]}
const FRAGMENTOS := {"cervo": "da água", "ossario": "do osso", "vorgath": "do fogo"}

var _mundo: Mundo
var _interface: Interface
var _camera_cena: Camera3D
var _moradores := {}
var _inimigos: Array[Criatura] = []
var _farol: MeshInstance3D
var _no_menu := true
var _carregando: CanvasLayer
var pronto := false
var _giro_menu := 0.0


func _ready() -> void:
	await _mostrar_carregamento()
	_mundo = Mundo.new()
	Jogo.mundo = _mundo
	add_child(_mundo)
	_interface = Interface.new()
	add_child(_interface)
	_camera_cena = Camera3D.new()
	_camera_cena.fov = 60.0
	_camera_cena.far = 420.0
	add_child(_camera_cena)
	_criar_moradores()
	_interface.usar_mapa(_mundo.fotografar_mapa())
	_interface.nova_jornada.connect(_comecar)
	_interface.continuar_jornada.connect(_continuar)
	_interface.voltar_ao_menu.connect(func() -> void: get_tree().reload_current_scene())
	Jogo.missao_mudou.connect(_ao_mudar_missao)
	Jogo.bloqueado = true
	Audio.batalha(false)
	_camera_cena.make_current()
	_interface.abrir_menu()
	_carregando.queue_free()
	pronto = true


## Montar o mundo leva alguns segundos: mostra um aviso antes de travar a tela.
func _mostrar_carregamento() -> void:
	_carregando = CanvasLayer.new()
	_carregando.layer = 10
	add_child(_carregando)
	var fundo := ColorRect.new()
	fundo.color = Color("160a0c")
	_carregando.add_child(fundo)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var texto := Estilo.titulo("Erguendo Umbraval...", 38)
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texto.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	fundo.add_child(texto)
	texto.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in 3:
		await get_tree().process_frame


func _process(delta: float) -> void:
	if not pronto:
		return
	if _no_menu:
		_giro_menu += delta * 0.04
		var p: Vector2 = Regioes.REFUGIO + Vector2.from_angle(sin(_giro_menu) * 0.5 - 1.2) * 21.0
		_camera_cena.position = _mundo.no_chao(p, 6.0)
		_camera_cena.look_at(_mundo.no_chao(Regioes.REFUGIO + Vector2(-9, 4), 3.0))
		return
	if Jogo.bloqueado or not is_instance_valid(Jogo.jogador):
		_interface.dica("")
		return
	var alvo := _interacao_proxima()
	_interface.dica(alvo.get("dica", ""))
	_vigiar_batalha()


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("interagir") and not Jogo.bloqueado and is_instance_valid(Jogo.jogador):
		var alvo := _interacao_proxima()
		if not alvo.is_empty():
			(alvo.acao as Callable).call()


# --- Início ------------------------------------------------------------------------

func _comecar(morte_definitiva: bool) -> void:
	_no_menu = false
	Jogo.reiniciar()
	Jogo.morte_definitiva = morte_definitiva
	await _abertura()
	_criar_jogador()
	_povoar()
	Jogo.gravar()
	await _interface.escurecer(0.0, 1.2)
	await _interface.conversar([
		["Kaion", "Eu... estou vivo? Cadê minha espada? Cadê minha força?"],
		["O Elo", "Nível zero. Sem armadura. Sem coroa. Mas quem morre por traição ganha um elo com as almas."],
		["O Elo", "Sobreviva. Prenda almas. Cobre a dívida."],
	])
	Jogo.bloqueado = false


func _continuar() -> void:
	_no_menu = false
	if not Jogo.carregar():
		_interface.avisar("Gravação ilegível", "Uma nova jornada vai começar")
		_comecar(false)
		return
	if Jogo.missao >= Missoes.MISSAO_TRONO:
		_mundo.abrir_trono()
	_criar_jogador()
	_povoar()
	Jogo.bloqueado = false


func _criar_jogador() -> void:
	var jogador := Jogador.new()
	Jogo.jogador = jogador
	_mundo.add_child(jogador)
	_por_na_fogueira()
	jogador.morreu.connect(_ao_morrer_jogador)
	jogador.centralizar_camera()
	jogador.invocar_almas()
	_interface.ligar_jogador(jogador)
	_criar_farol()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _por_na_fogueira() -> void:
	var p: Vector2 = Regioes.FOGUEIRAS[Jogo.fogueira] + Vector2(0, 2.6)
	Jogo.jogador.global_position = _mundo.no_chao(p, 0.3)
	Jogo.jogador.velocity = Vector3.ZERO
	Jogo.jogador.girar_camera(0.0)
	Jogo.jogador.corpo.rotation.y = PI


## Cena da traição, no Trono Partido.
func _abertura() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Jogo.bloqueado = true
	_interface.mostrar_jogo(false)
	var centro: Vector2 = Regioes.TRONO
	var kaion := _ator(Jogador.DADOS_CORPO, centro + Vector2(0, -5), 0.0) as CorpoHumano
	kaion.definir_item("silver_dagger", false)
	var aldric := _ator(Criaturas.DADOS.aldric.merged({"escala": 1.04, "roupas": SEM_COROA}, true), centro + Vector2(1.5, -6.1), -0.35) as CorpoHumano
	var guarda := Elenco.GUARDA
	var guardas := [_ator(guarda, centro + Vector2(-3.0, -7.4), 0.5), _ator(guarda, centro + Vector2(4.0, -7.8), -0.5)]
	_mundo.mostrar_barreira(false)
	_camera_cena.make_current()
	_camera_cena.position = _mundo.no_chao(centro + Vector2(-0.9, 0.6), 1.9)
	_camera_cena.look_at(_mundo.no_chao(centro + Vector2(0.5, -6.2), 1.35))
	await _interface.conversar([
		["Kaion", "Acabou. O Rei Oco caiu. Dez anos de guerra, e a coroa é nossa."],
		["Aldric", "Nossa? Você era o mais forte de Umbraval, irmão."],
		["Aldric", "Mas uma coroa só cabe em uma cabeça."],
	])
	aldric.gesto("Sword_Lunge", 1.0, 1.2)
	Audio.tocar("corte")
	await get_tree().create_timer(0.55).timeout
	Audio.tocar("pesado")
	Efeitos.faisca(kaion.global_position + Vector3.UP * 1.2, Color("ff4a5a"), 40)
	kaion.morrer()
	await get_tree().create_timer(1.5).timeout
	await _interface.conversar([
		["Aldric", "Aqui, quem morre não volta. É a lei."],
		["O Elo", "Lei negada."],
	])
	await _interface.escurecer(1.0, 1.0)
	for ator: Node in [kaion, aldric] + guardas:
		ator.queue_free()
	_mundo.mostrar_barreira(true)


func _ator(dados: Dictionary, p: Vector2, giro: float) -> Corpo:
	var corpo := Corpo.criar(dados)
	_mundo.add_child(corpo)
	corpo.position = _mundo.no_chao(p, 0.15)
	corpo.rotation.y = giro
	return corpo


# --- Povoamento ------------------------------------------------------------------------

func _criar_moradores() -> void:
	for chave: String in Elenco.MORADORES:
		var f: Dictionary = Elenco.MORADORES[chave]
		var morador := Morador.novo(f.nome, f.titulo, f.corpo)
		_mundo.add_child(morador)
		morador.position = _mundo.no_chao(f.lugar)
		_moradores[chave] = morador


func _povoar() -> void:
	for antigo in _inimigos:
		if is_instance_valid(antigo):
			antigo.queue_free()
	_inimigos.clear()
	for alma: Node in get_tree().get_nodes_in_group("almas"):
		alma.queue_free()
	for ficha: Array in Regioes.INIMIGOS:
		if not ficha[0] in Jogo.chefes_mortos:
			_criar_inimigo(ficha[0], ficha[1])


func _criar_inimigo(tipo: String, p: Vector2) -> Criatura:
	var inimigo := Criatura.nova(tipo)
	_mundo.add_child(inimigo)
	inimigo.casa = _mundo.no_chao(p, 0.3)
	inimigo.global_position = inimigo.casa
	inimigo.morreu.connect(_ao_morrer_inimigo)
	inimigo.enfureceu.connect(_ao_enfurecer)
	_inimigos.append(inimigo)
	return inimigo


## Coluna de luz que marca o objetivo à distância.
func _criar_farol() -> void:
	var material := Efeitos._material_luz(Color(1.0, 0.82, 0.45, 0.2))
	_farol = Formas.cilindro(0.35, 0.12, 60.0, material, 12)
	_farol.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mundo.add_child(_farol)
	_mover_farol()


func _mover_farol() -> void:
	if is_instance_valid(_farol):
		_farol.position = _mundo.no_chao(Jogo.missao_atual().alvo, 36.0)
		_farol.visible = Jogo.missao_atual().evento != ""


# --- Acontecimentos ------------------------------------------------------------------------

func _ao_mudar_missao() -> void:
	_mover_farol()
	if Jogo.contagem == 0 and is_instance_valid(Jogo.jogador):
		Jogo.gravar()


func _ao_morrer_inimigo(quem: Combatente) -> void:
	var inimigo := quem as Criatura
	if inimigo.tipo == "aldric":
		_desfecho(inimigo)
		return
	var ganho := Jogo.ganhar_xp(inimigo.nivel, inimigo.chefe)
	Efeitos.numero(inimigo.centro() + Vector3.UP * 0.8, "+%d XP" % ganho, Color("ffd9a0"), 0.9)
	Efeitos.faisca(inimigo.centro(), Color("ffb27a"), 30)
	Alma.soltar(inimigo.tipo, inimigo.global_position + Vector3.UP * 1.1)
	if inimigo.chefe:
		Jogo.chefes_mortos.append(inimigo.tipo)
		Efeitos.camera_lenta(0.25, 0.9)
		if FRAGMENTOS.has(inimigo.tipo):
			_interface.avisar("Fragmento %s" % FRAGMENTOS[inimigo.tipo], "Um pedaço da lâmina partida", "espada")
	Jogo.avancar_se(inimigo.tipo)
	_inimigos.erase(inimigo)
	await get_tree().create_timer(3.0).timeout
	if is_instance_valid(inimigo):
		inimigo.queue_free()


## Na metade da vida, chefes aceleram e chamam ajuda.
func _ao_enfurecer(chefe: Criatura) -> void:
	_interface.avisar(chefe.nome, "Entrou em fúria")
	Efeitos.impacto(chefe.global_position, 7.0, Color("ff5a5f"))
	Audio.tocar("terremoto")
	Jogo.jogador.tremer(0.5)
	var reforco: String = chefe.dados.get("reforco", "")
	if reforco == "":
		return
	for lado: float in [-1.0, 1.0]:
		var p := Vector2(chefe.global_position.x + lado * 4.5, chefe.global_position.z + 1.5)
		var ajuda := _criar_inimigo(reforco, p)
		ajuda.em_luta = true
		Efeitos.faisca(ajuda.centro(), Color("ff7a5a"), 24)


func _ao_morrer_jogador(_quem: Combatente) -> void:
	Audio.batalha(false)
	await get_tree().create_timer(1.8).timeout
	Jogo.bloqueado = true
	await _interface.escurecer(1.0, 0.8)
	if Jogo.morte_definitiva:
		Jogo.apagar_gravacao()
		await _interface.conversar([["O Elo", "Morte definitiva. Kaion chegou ao nível %d. A jornada termina aqui." % Jogo.nivel]])
		get_tree().reload_current_scene()
		return
	await _interface.conversar([["O Elo", "Ainda não. Levante."]])
	_descansar()
	await _interface.escurecer(0.0, 0.8)
	Jogo.bloqueado = false


func _descansar() -> void:
	Jogo.pocoes = Jogo.POCOES_MAX
	_por_na_fogueira()
	Jogo.jogador.restaurar()
	Jogo.jogador.invocar_almas()
	_povoar()
	Jogo.gravar()


func _vigiar_batalha() -> void:
	var luta := false
	for inimigo in _inimigos:
		if is_instance_valid(inimigo) and inimigo.em_luta and not inimigo.morto:
			luta = true
			if inimigo.chefe and inimigo.distancia_ate(Jogo.jogador) < 40.0:
				_interface.mostrar_chefe(inimigo)
	Audio.batalha(luta)


# --- Interações -------------------------------------------------------------------------------

func _interacao_proxima() -> Dictionary:
	var eu := Jogo.jogador.global_position
	if Jogo.jogador.morto:
		return {}
	for no: Node in get_tree().get_nodes_in_group("almas"):
		var alma := no as Alma
		if alma.global_position.distance_to(eu) < ALCANCE_INTERACAO:
			return {"dica": "Prender a alma: %s" % Criaturas.DADOS[alma.tipo].nome, "acao": alma.prender}
	for chave: String in _moradores:
		var morador: Morador = _moradores[chave]
		if morador.global_position.distance_to(eu) < ALCANCE_INTERACAO:
			return {"dica": "Falar com %s" % morador.nome, "acao": _falar_com.bind(chave)}
	for i in _mundo.fogueiras.size():
		if _mundo.fogueiras[i].distance_to(eu) < ALCANCE_INTERACAO:
			return {"dica": "Descansar na fogueira", "acao": _usar_fogueira.bind(i)}
	return {}


func _usar_fogueira(indice: int) -> void:
	for inimigo in _inimigos:
		if is_instance_valid(inimigo) and inimigo.em_luta:
			_interface.avisar("Agora não", "Há inimigos lutando com você")
			return
	Jogo.bloqueado = true
	Jogo.fogueira = indice
	await _interface.escurecer(1.0, 0.4)
	_descansar()
	await _interface.escurecer(0.0, 0.5)
	Jogo.bloqueado = false
	_interface.avisar("Descanso", "Vida e poções cheias. Jogo gravado. Os inimigos voltaram.")


func _falar_com(chave: String) -> void:
	Jogo.bloqueado = true
	await _interface.conversar(_falas_de(chave))
	if chave == "runa":
		Jogo.pocoes = Jogo.POCOES_MAX
		Jogo.jogador.curar(Jogo.jogador.vida_maxima)
		Efeitos.subida(Jogo.jogador, Color("9fd0ff"))
		Audio.tocar("alma")
	elif chave == "tome":
		Jogo.avancar_se("falar_tome")
	elif chave == "brasa" and Jogo.missao == Missoes.MISSAO_FORJA:
		await _forjar()
	Jogo.bloqueado = false


func _forjar() -> void:
	(_moradores.brasa.corpo as CorpoHumano).gesto("Chop", 1.0, 1.6)
	for i in 3:
		Audio.tocar("golpe")
		Efeitos.faisca(_mundo.no_chao(Vector2(12.2, 78.4), 1.0), Color("ffb84d"), 20)
		await get_tree().create_timer(0.45).timeout
	Jogo.tem_lamina = true
	Jogo.jogador.atualizar_arma()
	Efeitos.subida(Jogo.jogador, Color("8fe0ff"))
	_mundo.abrir_trono()
	Jogo.avancar_se("falar_brasa")
	_interface.avisar("Lâmina do Crepúsculo", "+18 de dano. A barreira do Trono caiu.", "espada")


func _falas_de(chave: String) -> Array:
	match chave:
		"tome":
			if Jogo.missao == 0:
				return [
					["Tomé", "Eu conheço esse rosto. Enterraram você ontem, rapaz."],
					["Tomé", "Aldric tomou a coroa e fechou o Trono com uma barreira. Só a Lâmina do Crepúsculo a corta, e ela foi partida em três."],
					["Tomé", "Comece pela mata. Os lobos avisam antes do bote: espere, esquive e bata."],
				]
			if Jogo.missao >= Missoes.LISTA.size() - 1:
				return [["Tomé", "Aldric não agiu sozinho. Quem ergueu a barreira ainda está por aí. Essa história continua."]]
			return [["Tomé", "%s. Siga a coluna de luz." % Jogo.missao_atual().texto], ["Tomé", "Esquive bem na hora do golpe e o tempo fica mais lento."]]
		"brasa":
			if Jogo.missao == Missoes.MISSAO_FORJA:
				return [["Brasa", "Água, osso e fogo. Os três pedaços! Segura firme que isso vai doer no ouvido."]]
			if Jogo.tem_lamina:
				return [["Brasa", "Essa lâmina não enferruja nem perdoa. Vá cobrar o que é seu."]]
			return [["Brasa", "Me traga os três fragmentos: um no Lago, um no cemitério, um na Caldeira. Eu faço o resto."]]
		_:
			return [["Runa", "Fique parado um instante. Pronto: feridas fechadas e frascos cheios."], ["Runa", "As almas que caem voltam sozinhas. Você, não abuse."]]


# --- Final -----------------------------------------------------------------------------------------

func _desfecho(aldric: Criatura) -> void:
	Jogo.bloqueado = true
	Audio.batalha(false)
	Efeitos.camera_lenta(0.25, 1.2)
	await get_tree().create_timer(1.6).timeout
	await _interface.conversar([
		["Aldric", "Você devia... estar morto."],
		["Kaion", "Eu estava."],
		["Aldric", "Não fui eu quem planejou. Me poupe e eu digo quem ergueu a barreira."],
	])
	var escolha := await _interface.perguntar("O Elo", "A dívida é sua. O que você faz?", [
		"Poupar: descobrir o mandante", "Acabar: prender a alma dele",
	])
	var ganho := Jogo.ganhar_xp(aldric.nivel, true)
	Jogo.chefes_mortos.append("aldric")
	_inimigos.erase(aldric)
	if escolha == 0:
		Jogo.destino_aldric = "poupado"
		await _interface.conversar([
			["Aldric", "Foi a Rainha sem Nome. Ela vive embaixo do Trono, e já sabe que você voltou."],
			["Kaion", "Então ela sabe o que vem agora."],
		])
	else:
		Jogo.destino_aldric = "preso"
		if Jogo.almas.size() >= Jogo.vagas_de_alma():
			Jogo.almas.pop_front()
		Jogo.almas.append("aldric")
		Jogo.alma_ativa = Jogo.almas.size() - 1
		Jogo.almas_mudaram.emit()
		Audio.tocar("alma")
		await _interface.conversar([
			["O Elo", "Alma presa: Aldric, o Coroado. O traidor agora luta por você."],
			["Kaion", "Irmão... levante. Temos trabalho."],
		])
	aldric.queue_free()
	Jogo.avancar_se("aldric")
	Jogo.gravar()
	_interface.avisar("Fim do capítulo 1", "+%d XP. Umbraval segue aberta para explorar." % ganho)
	Jogo.bloqueado = false
