extends Node3D
## Conduz a partida: menu, abertura, inimigos, diálogos, chefes e descanso.

const ALCANCE_INTERACAO := 3.4
const SEM_COROA := {"man_ranger": Criaturas._VESTE_NOBRE, "man_hair": ["Hair_Man_Long", "Beard_Short"]}
const SURGIR := 92.0 ## inimigos existem só a esta distância de quem joga
const SUMIR := 135.0
const RASTRO := 0.12 ## segundos entre uma criatura nova e outra, para não travar a imagem
const FRAGMENTOS := {"cervo": "da água", "ossario": "do osso", "vorgath": "do fogo"}
const PERDA_NA_QUEDA := 0.3 ## do ouro ganho dentro da dungeon
const CHEFES_DO_ABISMO := ["carcereiro", "gemea", "devorador", "cavaleiro_vazio", "dragao_osso", "rainha"]

var _mundo: Mundo
var _interface: Interface
var _camera_cena: Camera3D
var _moradores := {}
var _inimigos: Array[Criatura] = []
var _fichas: Array[Dictionary] = [] ## todos os inimigos do reino: tipo, ponto, nivel, morto, no
var _modelos: Array[Corpo] = []
var _vez_ficha := 0
var _espera_ficha := 0.0
var _texto_carga: Label
var _descida := {} ## dungeon em andamento: abismo, andar, ouro, retorno
var _estoque: Array[Dictionary] = []
var _farol: MeshInstance3D
var _no_menu := true
var _carregando: CanvasLayer
var pronto := false
var _giro_menu := 0.0


func _ready() -> void:
	await _mostrar_carregamento()
	Regioes.usar(Jogo.reino)
	_mundo = Mundo.new()
	Jogo.mundo = _mundo
	add_child(_mundo)
	_interface = Interface.new()
	add_child(_interface)
	_camera_cena = Camera3D.new()
	_camera_cena.fov = 60.0
	_camera_cena.far = Mundo.VISTA_LONGE
	add_child(_camera_cena)
	_criar_moradores()
	_aquecer()
	_interface.usar_mapa(load("res://sombreadores/imagens/mapa%s.webp" % ("" if Regioes.reino == 0 else "_%d" % Regioes.reino)))
	_interface.nova_jornada.connect(_comecar)
	_interface.continuar_jornada.connect(_continuar)
	_interface.voltar_ao_menu.connect(_sair_para_o_menu)
	Jogo.missao_mudou.connect(_ao_mudar_missao)
	Jogo.bloqueado = true
	Audio.batalha(false)
	_camera_cena.make_current()
	_enquadrar_menu()
	var onde := Regioes.chegada() if Jogo.retomar == "" else _ponto_de_volta()
	_mundo.focar(onde)
	_mundo.apressar(true)
	while _mundo.pedacos.progresso(3) < 1.0 or not _mundo.pedacos.pronto_em(onde):
		_texto_carga.text = "%s  %d%%" % ["Erguendo Umbraval..." if Regioes.reino == 0 else "Atravessando para %s..." % Reinos.FICHAS[Regioes.reino].nome, int(_mundo.pedacos.progresso(3) * 100)]
		await get_tree().process_frame
	_mundo.apressar(false)
	if Jogo.retomar == "":
		_interface.abrir_menu()
	else:
		_entrar()
	_carregando.queue_free()
	pronto = true


## Entra no jogo com a jornada que já está na memória: gravação ou travessia de portal.
func _entrar() -> void:
	var pelo_portal := Jogo.retomar == "portal"
	Jogo.retomar = ""
	_no_menu = false
	if Jogo.reino == 0 and Jogo.missao >= Missoes.MISSAO_TRONO:
		_mundo.abrir_trono()
	_criar_jogador()
	_povoar()
	Jogo.bloqueado = false
	if pelo_portal:
		Jogo.gravar()
		if Jogo.reino > 0:
			_interface.anunciar(Reinos.FICHAS[Jogo.reino].nome)
			_interface.avisar(Reinos.FICHAS[Jogo.reino].nome, Reinos.FICHAS[Jogo.reino].frase)


func _sair_para_o_menu() -> void:
	Audio.calar()
	Jogo.reiniciar()
	Jogo.retomar = ""
	Jogo.bloqueado = true
	Jogo.recarregar()


## Carrega já os bichos do reino: o primeiro de cada tipo não trava a imagem ao surgir.
func _aquecer() -> void:
	var tipos := {}
	for ficha: Array in Regioes.INIMIGOS:
		tipos[ficha[0]] = true
	for grupo: Array in Regioes.FAUNA:
		for tipo: String in grupo:
			tipos[tipo] = true
	for tipo: String in tipos:
		_modelos.append(Corpo.criar(Criaturas.DADOS[tipo]))


func _exit_tree() -> void:
	for modelo in _modelos:
		modelo.free()
	_modelos.clear()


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
	_texto_carga = texto
	texto.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in 3:
		await get_tree().process_frame


func _process(delta: float) -> void:
	if not pronto:
		return
	if _no_menu:
		_giro_menu += delta * 0.04
		_enquadrar_menu()
		return
	if is_instance_valid(Jogo.jogador):
		var eu := Jogo.jogador.global_position
		if _mundo.masmorra:
			_mundo.masmorra.revelar(Vector2(eu.x, eu.z))
		else:
			_mundo.focar(Vector2(eu.x, eu.z))
			_acompanhar(delta, Vector2(eu.x, eu.z))
	if Jogo.bloqueado or not is_instance_valid(Jogo.jogador):
		_interface.dica("")
		return
	var alvo := _interacao_proxima()
	_interface.dica(alvo.get("dica", ""))
	_vigiar_batalha()
	if not _mundo.masmorra:
		_descobrir(Jogo.jogador.global_position)


func _enquadrar_menu() -> void:
	var p: Vector2 = Regioes.chegada() + Vector2.from_angle(sin(_giro_menu) * 0.5 - 1.2) * 15.0
	_camera_cena.position = _mundo.no_chao(p, 5.0)
	_camera_cena.look_at(_mundo.no_chao(Regioes.chegada() + Vector2(-9, 4), 3.0))


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("trilha") and not Jogo.bloqueado and is_instance_valid(Jogo.jogador):
		_chamar_trilha()
		return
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
	await _mundo.aguardar(Regioes.FOGUEIRAS[Jogo.fogueira])
	_criar_jogador()
	_povoar()
	Jogo.gravar()
	await _interface.escurecer(0.0, 1.2)
	await _interface.conversar(Falas.DESPERTAR)
	Jogo.bloqueado = false


func _continuar() -> void:
	if not Jogo.carregar():
		_interface.avisar("Gravação ilegível", "Uma nova jornada vai começar")
		_comecar(false)
		return
	if Jogo.reino != Regioes.reino:
		Jogo.retomar = "gravacao"
		Jogo.recarregar()
		return
	await _interface.escurecer(1.0, 0.3)
	await _mundo.aguardar(_ponto_de_volta())
	_entrar()
	await _interface.escurecer(0.0, 0.8)


## Cama onde dormiu por último ou fogueira em que descansou.
func _ponto_de_volta() -> Vector2:
	if not Jogo.cama.is_empty() and Jogo.cama.reino == Regioes.reino:
		return Vector2(Jogo.cama.x, Jogo.cama.z)
	Jogo.fogueira = clampi(Jogo.fogueira, 0, Regioes.FOGUEIRAS.size() - 1)
	return Regioes.FOGUEIRAS[Jogo.fogueira] + Vector2(0, 2.6)


func _viajar(destino: int) -> void:
	Jogo.bloqueado = true
	Audio.tocar("alma")
	await _interface.escurecer(1.0, 0.6)
	Jogo.reino = destino
	Jogo.fogueira = 0
	Jogo.cama = {}
	Jogo.contagem = 0
	if destino > 0 and int(Jogo.etapas.get(destino, 0)) == 1:
		for i in 3:
			if Jogo.marcos_feitos.has(destino * 10 + i):
				Jogo.contagem += 1
	Jogo.retomar = "portal"
	Jogo.recarregar()


func _criar_jogador() -> void:
	var jogador := Jogador.new()
	Jogo.jogador = jogador
	_mundo.add_child(jogador)
	_por_na_fogueira()
	jogador.morreu.connect(_ao_morrer_jogador)
	jogador.centralizar_camera()
	jogador.invocar_almas()
	_interface.ligar_jogador(jogador)
	for i in _mundo.lugares.size():
		if _numero_do_lugar(i) in Jogo.baus:
			_apagar_bau(i)
	for ponto in _mundo.pontos:
		if ponto.tipo == "marco" and Jogo.marcos_feitos.has(Regioes.reino * 10 + int(ponto.numero)):
			Cenarios.acender_marco(_mundo, ponto)
	_criar_farol()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _por_na_fogueira() -> void:
	var p := _ponto_de_volta()
	Jogo.jogador.global_position = _mundo.no_chao(p, 0.4)
	Jogo.jogador.velocity = Vector3.ZERO
	Jogo.jogador.girar_camera(0.0)
	Jogo.jogador.corpo.rotation.y = PI
	Jogo.jogador.centralizar_camera()


## Cena da traição, no Trono Partido.
func _abertura() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Jogo.bloqueado = true
	_interface.mostrar_jogo(false)
	var centro: Vector2 = Regioes.TRONO
	await _interface.escurecer(1.0, 0.2)
	await _mundo.aguardar(centro)
	_interface.escurecer(0.0, 0.8)
	var kaion := _ator(Jogador.DADOS_CORPO, centro + Vector2(0, -5), 0.0) as CorpoHumano
	kaion.empunhar("black_longsword", "")
	var aldric := _ator(Criaturas.DADOS.aldric.merged({"escala": 1.04, "roupas": SEM_COROA}, true), centro + Vector2(1.5, -6.1), -0.35) as CorpoHumano
	var guarda := Elenco.GUARDA
	var guardas := [_ator(guarda, centro + Vector2(-3.0, -7.4), 0.5), _ator(guarda, centro + Vector2(4.0, -7.8), -0.5)]
	_mundo.mostrar_barreira(false)
	_camera_cena.make_current()
	_camera_cena.position = _mundo.no_chao(centro + Vector2(-0.9, 0.6), 1.9)
	_camera_cena.look_at(_mundo.no_chao(centro + Vector2(0.5, -6.2), 1.35))
	await _interface.conversar(Falas.ABERTURA)
	aldric.gesto("Sword_Lunge", 1.0, 1.2)
	Audio.tocar("corte")
	await get_tree().create_timer(0.55).timeout
	Audio.tocar("pesado")
	Efeitos.faisca(kaion.global_position + Vector3.UP * 1.2, Color("ff4a5a"), 40)
	kaion.morrer()
	await get_tree().create_timer(1.5).timeout
	await _interface.conversar(Falas.TRAICAO)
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
	var todos := Elenco.moradores()
	for chave: String in todos:
		var f: Dictionary = todos[chave]
		var morador := Morador.novo(f.nome, f.titulo, f.corpo)
		morador.papel = f.get("papel", chave)
		for p: Vector2 in f.get("rota", []):
			morador.rota.append(p)
		_mundo.add_child(morador)
		morador.position = _mundo.no_chao(f.lugar)
		_moradores[chave] = morador


## Põe todos os inimigos de volta nas fichas. Eles só ganham corpo quando alguém chega perto.
func _povoar() -> void:
	for antigo in _inimigos:
		if is_instance_valid(antigo):
			antigo.queue_free()
	_inimigos.clear()
	for alma: Node in get_tree().get_nodes_in_group("almas"):
		alma.queue_free()
	if _fichas.is_empty():
		for ficha: Array in Regioes.INIMIGOS + Regioes.povoar_estradas() + Lugares.guardas(_mundo.lugares):
			_fichas.append({"tipo": ficha[0], "ponto": ficha[1], "nivel": ficha[2] if ficha.size() > 2 else 0})
	for ficha in _fichas:
		ficha.morto = ficha.tipo in Jogo.chefes_mortos
		ficha.no = null


func _acompanhar(delta: float, eu: Vector2) -> void:
	_espera_ficha -= delta
	if _espera_ficha > 0.0:
		return
	_espera_ficha = RASTRO
	if _mundo.masmorra:
		return
	for i in _fichas.size():
		_vez_ficha = (_vez_ficha + 1) % _fichas.size()
		var ficha := _fichas[_vez_ficha]
		if ficha.morto:
			continue
		var longe := eu.distance_to(ficha.ponto)
		if ficha.no == null:
			if longe < SURGIR:
				_dar_corpo(ficha)
				return
		elif longe > SUMIR and is_instance_valid(ficha.no) and not (ficha.no as Criatura).em_luta:
			_inimigos.erase(ficha.no)
			(ficha.no as Criatura).queue_free()
			ficha.no = null


func _dar_corpo(ficha: Dictionary) -> Criatura:
	var inimigo := _criar_inimigo(ficha.tipo, ficha.ponto, ficha.nivel)
	ficha.no = inimigo
	inimigo.morreu.connect(func(_quem: Combatente) -> void: ficha.morto = true)
	return inimigo


## Cria já, sem esperar o jogador: usado na história e nos testes.
func inimigo_mais_perto(tipo: String, de: Vector2) -> Criatura:
	var melhor := {}
	for ficha in _fichas:
		if ficha.tipo == tipo and not ficha.morto and (melhor.is_empty() or de.distance_to(ficha.ponto) < de.distance_to(melhor.ponto)):
			melhor = ficha
	if melhor.is_empty():
		return null
	return melhor.no if melhor.no != null else _dar_corpo(melhor)


func _criar_inimigo(tipo: String, p: Vector2, nivel := 0) -> Criatura:
	var inimigo := Criatura.nova(tipo, false, nivel)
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
	_farol = Formas.cilindro(3.2, 0.5, 320.0, material, 12)
	_farol.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mundo.add_child(_farol)
	_mover_farol()


func _mover_farol() -> void:
	if is_instance_valid(_farol) and not _mundo.masmorra:
		_farol.position = _mundo.no_chao(Jogo.missao_atual().alvo, 166.0)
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
	Jogo.treinar_almas(inimigo.nivel, inimigo.chefe)
	if Jogo.tem("sede"):
		Jogo.jogador.curar(Jogo.jogador.vida_maxima * 0.08)
	_dar_espolio(inimigo)
	Efeitos.numero(inimigo.centro() + Vector3.UP * 0.8, "+%d XP" % ganho, Color("ffd9a0"), 0.9)
	Efeitos.faisca(inimigo.centro(), Color("ffb27a"), 30)
	Alma.soltar(inimigo.tipo, inimigo.nivel, inimigo.global_position + Vector3.UP * 1.1)
	if inimigo.chefe and _mundo.masmorra:
		Efeitos.camera_lenta(0.25, 0.9)
		_vencer_arena(inimigo)
	elif inimigo.chefe:
		Jogo.chefes_mortos.append(inimigo.tipo)
		Efeitos.camera_lenta(0.25, 0.9)
		if FRAGMENTOS.has(inimigo.tipo):
			_interface.avisar("Fragmento %s" % FRAGMENTOS[inimigo.tipo], "Um pedaço da lâmina partida", "espada")
	Jogo.avancar_se(inimigo.tipo)
	_inimigos.erase(inimigo)
	if Jogo.reino > 0 and inimigo.tipo == Reinos.FICHAS[Jogo.reino].chefe:
		_conquistar_selo()
	await get_tree().create_timer(3.0).timeout
	if is_instance_valid(inimigo):
		inimigo.queue_free()


## Ouro, minério e, às vezes, um equipamento.
func _dar_espolio(inimigo: Criatura) -> void:
	_dar_ouro(inimigo.nivel * (12 if inimigo.chefe else 1) + randi_range(1, 4))
	if inimigo.chefe:
		Jogo.minerio += 3 + int(inimigo.nivel / 12.0)
		_dar_item(Itens.sortear(inimigo.nivel, 1.0, "", 3 if randf() < 0.35 else 2))
		if randf() < 0.5:
			_dar_item(Itens.sortear(inimigo.nivel, 3.0))
		return
	if randf() < 0.2:
		Jogo.minerio += 1
	if randf() < 0.075:
		_dar_item(Itens.sortear(inimigo.nivel))


func _dar_ouro(quanto: int) -> int:
	var total := int(quanto * (1.0 + Jogo.bonus("ouro") * 0.01) * (1.3 if Jogo.tem("tesoureiro") else 1.0))
	Jogo.ouro += total
	return total


## Guarda na bolsa; se não couber, vira ouro.
func _dar_item(item: Dictionary) -> void:
	var cor: Color = Itens.RARIDADES[item.raridade].cor
	if Jogo.guardar_item(item):
		_interface.avisar(item.nome, "%s, nível %d" % [Itens.RARIDADES[item.raridade].nome, item.nivel], "espada", cor)
	else:
		Jogo.ouro += Itens.venda(item)
		_interface.avisar("Bolsa cheia", "%s virou %d de ouro" % [item.nome, Itens.venda(item)])


func _conquistar_selo() -> void:
	Jogo.ganhar_selo(Jogo.reino)
	Jogo.pontos_talento += 1
	_dar_item(Itens.sortear(int(Reinos.FICHAS[Jogo.reino].nivel) + 5, 1.0, "", 4 if randf() < 0.3 else 3))
	Jogo.gravar()
	await get_tree().create_timer(2.0).timeout
	_interface.anunciar("Selo de %s" % Reinos.FICHAS[Jogo.reino].nome)
	_interface.avisar("%d de %d selos" % [Jogo.selos.size(), Reinos.QUANTOS], "+1 ponto de habilidade", "alma")
	_mundo.clima.mudar("limpo")
	Audio.falar(Falas.SELO[0][0], Falas.SELO[0][1])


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
		Jogo.recarregar()
		return
	await _interface.conversar(Falas.MORTE)
	if _mundo.masmorra:
		var perdido := int(maxi(Jogo.ouro - int(_descida.ouro), 0) * PERDA_NA_QUEDA)
		Jogo.ouro -= perdido
		_mundo.sair_da_masmorra()
		_descida = {}
		if perdido > 0:
			_interface.avisar("A descida cobrou", "-%d de ouro" % perdido)
	await _mundo.aguardar(_ponto_de_volta())
	_descansar()
	await _interface.escurecer(0.0, 0.8)
	Jogo.bloqueado = false


func _descansar() -> void:
	Jogo.pocoes = Jogo.POCOES_MAX
	_por_na_fogueira()
	Jogo.jogador.restaurar()
	if _mundo.mecanica:
		_mundo.mecanica.medida = 1.0
	Jogo.jogador.invocar_almas()
	_estoque.clear()
	_povoar()
	_mover_farol()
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
	if Jogo.jogador.morto or Jogo.jogador.nadando:
		return {}
	for no: Node in get_tree().get_nodes_in_group("almas"):
		var alma := no as Alma
		if alma.global_position.distance_to(eu) < ALCANCE_INTERACAO:
			return {"dica": _dica_da_alma(alma), "acao": _prender.bind(alma)}
	for chave: String in _moradores:
		var morador: Morador = _moradores[chave]
		if morador.global_position.distance_to(eu) < ALCANCE_INTERACAO:
			return {"dica": "Falar com %s" % morador.nome, "acao": _falar_com.bind(chave)}
	if _mundo.masmorra:
		return _ponto_proximo(_mundo.masmorra.pontos, eu)
	for i in _mundo.lugares.size():
		if _numero_do_lugar(i) in Jogo.baus:
			continue
		if (_mundo.lugares[i].lugar_bau as Vector3).distance_to(eu) < 2.8:
			return {"dica": "Abrir o baú", "acao": _abrir_bau.bind(i)}
	for i in _mundo.fogueiras.size():
		if _mundo.fogueiras[i].distance_to(eu) < ALCANCE_INTERACAO:
			return {"dica": "Descansar na fogueira", "acao": _usar_fogueira.bind(i)}
	return _ponto_proximo(_mundo.pontos, eu)


## A gravação guarda lugares de todos os reinos em uma lista só.
func _numero_do_lugar(i: int) -> int:
	return Regioes.reino * 1000 + i


func _ponto_proximo(pontos: Array[Dictionary], eu: Vector3) -> Dictionary:
	var melhor := {}
	var menor := INF
	for ponto in pontos:
		var d := (ponto.onde as Vector3).distance_to(eu + Vector3.UP * 0.8)
		if d < float(ponto.alcance) and d < menor:
			var dica := _dica_do_ponto(ponto)
			if dica != "":
				menor = d
				melhor = {"dica": dica, "acao": _usar_ponto.bind(ponto)}
	return melhor


func _dica_do_ponto(ponto: Dictionary) -> String:
	match ponto.tipo:
		"porta": return "Fechar a porta" if (ponto.no as Porta).aberta else "Abrir a porta"
		"cama": return "Dormir até amanhecer"
		"portal":
			if ponto.destino == 0:
				return "Voltar para Umbraval"
			return "Atravessar para %s  ·  nível %d" % [Reinos.FICHAS[ponto.destino].nome, Reinos.FICHAS[ponto.destino].nivel] if Jogo.missao >= Missoes.MISSAO_SELOS else "O portal dorme"
		"masmorra": return "Entrar na dungeon"
		"abismo": return "Descer ao abismo" if Jogo.missao >= Missoes.MISSAO_SELOS else ""
		"marco": return "" if int(Jogo.etapas.get(Jogo.reino, 0)) != 1 or Jogo.marcos_feitos.has(Jogo.reino * 10 + int(ponto.numero)) else "Acionar: %s" % ponto.objeto
		"bau": return "" if ponto.aberto else "Abrir o baú"
		"descer": return "Descer ao andar %d" % (int(_descida.andar) + 1) if _descida.abismo or int(_descida.andar) < Masmorra.ANDARES_POR_DUNGEON else "Sair da dungeon"
		"voltar": return "Voltar à superfície"
		"fonte": return "Descansar" if not ponto.get("usada", false) else ""
		"segredo": return "Empurrar a parede rachada"
	return ""


func _usar_ponto(ponto: Dictionary) -> void:
	match ponto.tipo:
		"porta": (ponto.no as Porta).alternar(Jogo.jogador.global_position)
		"cama": _dormir(ponto)
		"portal":
			if ponto.destino > 0 and Jogo.missao < Missoes.MISSAO_SELOS:
				_interface.avisar("O portal dorme", "Primeiro, acerte as contas com Aldric")
			elif not _em_perigo():
				_viajar(ponto.destino)
		"masmorra": _entrar_na_dungeon(false)
		"abismo": _entrar_na_dungeon(true)
		"marco": _acionar_marco(ponto)
		"bau": _abrir_bau_da_masmorra(ponto)
		"descer": _descer()
		"voltar": _subir()
		"fonte":
			if _em_perigo():
				return
			ponto.usada = true
			Jogo.jogador.curar(Jogo.jogador.vida_maxima)
			Jogo.pocoes = Jogo.POCOES_MAX
			Jogo.jogador.invocar_almas()
			Efeitos.subida(Jogo.jogador, Color("ffd9a0"))
			_interface.avisar("Descanso curto", "Vida e poções cheias")
		"segredo":
			_mundo.masmorra.pontos.erase(ponto)
			Audio.tocar("terremoto")
			Jogo.jogador.tremer(0.3)
			var some := create_tween()
			some.tween_property(ponto.no, "position:y", -4.0, 1.4)
			some.tween_callback((ponto.no as Node).queue_free)
			_interface.avisar("Passagem secreta", "")


func _em_perigo() -> bool:
	if _inimigos.any(func(i: Criatura) -> bool: return is_instance_valid(i) and i.em_luta and not i.morto and i.distancia_ate(Jogo.jogador) < 45.0):
		_interface.avisar("Agora não", "Há inimigos lutando com você")
		return true
	return false


## Trajeto de luzes até a missão. Dentro de dungeon, aponta a saída.
func _chamar_trilha() -> void:
	if _mundo.masmorra:
		_interface.avisar("Sem trilha aqui", "O mapa do canto mostra as salas visitadas")
		return
	var missao := Jogo.missao_atual()
	var eu := Vector2(Jogo.jogador.global_position.x, Jogo.jogador.global_position.z)
	Trilha.mostrar(eu, missao.alvo)


## Deita, passa a noite e acorda às sete com tudo cheio. A cama vira o ponto de volta.
func _dormir(ponto: Dictionary) -> void:
	if _em_perigo():
		return
	Jogo.bloqueado = true
	var j := Jogo.jogador
	j.desmontar()
	var antes := j.global_position
	j.global_position = ponto.onde
	j.deitar(float(ponto.giro))
	await get_tree().create_timer(1.6).timeout
	await _interface.escurecer(1.0, 1.0)
	Jogo.hora = 7.0
	Jogo.cama = {"reino": Regioes.reino, "x": antes.x, "z": antes.z}
	_mundo.clima.mudar("limpo" if randf() < 0.6 else (Reinos.FICHAS[Regioes.reino].clima as Array).pick_random() if Regioes.reino > 0 else "nublado")
	_descansar()
	j.global_position = antes + Vector3.UP * 0.1
	j.levantar()
	await get_tree().create_timer(0.5).timeout
	await _interface.escurecer(0.0, 1.2)
	Jogo.bloqueado = false
	_interface.avisar("Bom dia", "Tudo cheio e jogo gravado. Você volta para esta cama se cair.")


func _acionar_marco(ponto: Dictionary) -> void:
	if _em_perigo():
		return
	Jogo.marcos_feitos.append(Jogo.reino * 10 + int(ponto.numero))
	(Jogo.jogador.corpo as CorpoHumano).gesto("Interact", 1.2, 0.8)
	Cenarios.acender_marco(_mundo, ponto)
	Efeitos.impacto(ponto.onde, 8.0, ponto.cor)
	Audio.tocar("alma")
	Jogo.jogador.tremer(0.2)
	Jogo.avancar_se("marco")
	Jogo.gravar()
	if int(Jogo.etapas.get(Jogo.reino, 0)) == 2:
		_interface.avisar(Criaturas.DADOS[Reinos.FICHAS[Jogo.reino].chefe].nome, "O guardião acordou")


# --- Dungeons e abismo ------------------------------------------------------------------------

func _entrar_na_dungeon(abismo: bool) -> void:
	if _em_perigo():
		return
	var andar := 1
	if abismo and Jogo.andar_abismo > 1:
		Jogo.bloqueado = true
		if await _interface.perguntar("O Elo", "Até onde o abismo já conhece você?", ["Andar %d" % Jogo.andar_abismo, "Desde o começo"]) == 0:
			andar = Jogo.andar_abismo
	Jogo.bloqueado = true
	Jogo.gravar()
	_descida = {"abismo": abismo, "andar": andar, "ouro": Jogo.ouro, "retorno": Jogo.jogador.global_position}
	Jogo.jogador.desmontar()
	await _montar_andar()


func _montar_andar() -> void:
	await _interface.escurecer(1.0, 0.5)
	_limpar_inimigos()
	var andar: int = _descida.andar
	var f := _ficha_do_andar(andar)
	var nova := Masmorra.nova(f.tema, andar, f.nivel, f.fauna, f.chefe, randi())
	_mundo.entrar_na_masmorra(nova)
	var j := Jogo.jogador
	j.global_position = nova.entrada
	j.velocity = Vector3.ZERO
	j.girar_camera(0.0)
	j.corpo.rotation.y = PI
	j.centralizar_camera()
	for ficha: Array in nova.inimigos:
		_criar_inimigo(ficha[0], ficha[1], ficha[2])
	j.invocar_almas()
	if is_instance_valid(_farol):
		_farol.visible = false
	await get_tree().process_frame
	await _interface.escurecer(0.0, 0.7)
	_interface.anunciar(f.titulo)
	if f.chefe == "rainha":
		await _interface.conversar(Falas.RAINHA_ENCONTRO)
	Jogo.bloqueado = false


## Quem mora e quem manda em cada andar.
func _ficha_do_andar(andar: int) -> Dictionary:
	if not _descida.abismo:
		var fim := andar >= Masmorra.ANDARES_POR_DUNGEON
		if Regioes.reino == 0:
			return {"tema": "umbraval", "nivel": 8 + andar, "fauna": ["esquecido", "esquecido", "ladrao", "velador"], "chefe": "bispo" if fim else "", "titulo": "Catacumbas  ·  Andar %d" % andar}
		var f: Dictionary = Reinos.FICHAS[Regioes.reino]
		return {"tema": f.tema, "nivel": int(f.nivel) + 2 + andar, "fauna": f.fauna, "chefe": f.chefe_masmorra if fim else "", "titulo": "%s  ·  Andar %d" % [f.nomes[3], andar]}
	var nivel := 14 + int(andar * 1.65)
	var chefe := ""
	if andar % 5 == 0:
		@warning_ignore("integer_division")
		chefe = CHEFES_DO_ABISMO[(andar / 5 - 1) % CHEFES_DO_ABISMO.size()]
		if chefe == "rainha" and Jogo.missao != Missoes.MISSAO_RAINHA:
			chefe = "cavaleiro_vazio"
	return {"tema": "abismo", "nivel": nivel, "fauna": _fauna_por_nivel(nivel), "chefe": chefe, "titulo": "Abismo  ·  Andar %d" % andar}


## As cinco criaturas comuns de nível mais próximo.
func _fauna_por_nivel(nivel: int) -> Array:
	var comuns := Criaturas.DADOS.keys().filter(func(t: String) -> bool: return not Criaturas.DADOS[t].get("chefe", false))
	comuns.sort_custom(func(a: String, b: String) -> bool: return absi(int(Criaturas.DADOS[a].nivel) - nivel) < absi(int(Criaturas.DADOS[b].nivel) - nivel))
	return comuns.slice(0, 5)


func _descer() -> void:
	if _em_perigo():
		return
	if not _descida.abismo and int(_descida.andar) >= Masmorra.ANDARES_POR_DUNGEON:
		await _subir()
		return
	Jogo.bloqueado = true
	if _descida.abismo and int(_descida.andar) + 1 == Missoes.ANDAR_DA_RAINHA and Jogo.missao < Missoes.MISSAO_RAINHA:
		await _interface.conversar(Falas.ABISMO_FECHADO)
		Jogo.bloqueado = false
		return
	_descida.andar += 1
	await _montar_andar()


func _subir() -> void:
	if _em_perigo():
		return
	Jogo.bloqueado = true
	await _interface.escurecer(1.0, 0.5)
	_limpar_inimigos()
	_mundo.sair_da_masmorra()
	var volta: Vector3 = _descida.retorno
	_descida = {}
	await _mundo.aguardar(Vector2(volta.x, volta.z))
	Jogo.jogador.global_position = volta + Vector3.UP * 0.3
	Jogo.jogador.velocity = Vector3.ZERO
	Jogo.jogador.centralizar_camera()
	_povoar()
	Jogo.jogador.invocar_almas()
	_mover_farol()
	Jogo.gravar()
	await _interface.escurecer(0.0, 0.6)
	Jogo.bloqueado = false


func _limpar_inimigos() -> void:
	for antigo in _inimigos:
		if is_instance_valid(antigo):
			antigo.queue_free()
	_inimigos.clear()
	for ficha in _fichas:
		ficha.no = null
	for alma: Node in get_tree().get_nodes_in_group("almas"):
		alma.queue_free()


## Chefe de andar caiu: abre a saída e, no abismo, marca o ponto de retorno.
func _vencer_arena(chefe: Criatura) -> void:
	if _inimigos.any(func(i: Criatura) -> bool: return i != chefe and is_instance_valid(i) and i.chefe and not i.morto):
		return
	if chefe.tipo == "rainha":
		_fim_da_rainha()
		return
	_mundo.masmorra.mostrar_saida()
	if _descida.abismo:
		Jogo.andar_abismo = maxi(Jogo.andar_abismo, int(_descida.andar) + 1)
		_interface.avisar("Ponto de retorno", "O abismo recomeça no andar %d" % Jogo.andar_abismo)
	elif not Regioes.reino in Jogo.masmorras:
		Jogo.masmorras.append(Regioes.reino)
		Jogo.pontos_talento += 1
		_dar_item(Itens.sortear(chefe.nivel, 1.0, "", 4))
		_interface.avisar("Dungeon vencida", "+1 ponto de habilidade", "alma")
	Jogo.gravar()


func _abrir_bau_da_masmorra(ponto: Dictionary) -> void:
	if _em_perigo():
		return
	ponto.aberto = true
	var nivel := _mundo.masmorra.nivel
	var ouro := _dar_ouro(20 + nivel * 8 + randi_range(0, 25))
	Jogo.minerio += randi_range(1, 3)
	(Jogo.jogador.corpo as CorpoHumano).gesto("Interact", 1.3, 0.8)
	Efeitos.faisca(ponto.onde, Color("ffd45e"), 40)
	Audio.tocar("missao")
	_mundo._escurecer(ponto.no)
	_interface.avisar("Baú aberto", "+%d de ouro" % ouro, "espada")
	_dar_item(Itens.sortear(nivel, float(ponto.sorte) * (1.4 if Jogo.tem("tesoureiro") else 1.0)))


func _dica_da_alma(alma: Alma) -> String:
	var chance := Jogo.chance_de_prender(alma.nivel)
	var nome := "%s nível %d" % [Criaturas.DADOS[alma.tipo].nome, alma.nivel]
	if chance <= 0.0:
		return "%s: forte demais para o seu elo" % nome
	return "Prender %s  ·  %d%%  ·  %d %s" % [nome, roundi(chance * 100), alma.tentativas, "tentativa" if alma.tentativas == 1 else "tentativas"]


## Puxa a alma; se ela ceder e não houver vaga, o jogador escolhe quem libertar.
func _prender(alma: Alma) -> void:
	if alma.parada:
		return
	if Jogo.chance_de_prender(alma.nivel) <= 0.0:
		_interface.avisar("Impossível", "Chegue ao nível %d para tentar" % (alma.nivel - int(Jogo.CHANCES[-1][0])))
		return
	alma.parada = true
	Jogo.jogador.prender(true)
	Efeitos.subida(alma, Corpo.COR_ESPECTRAL)
	await get_tree().create_timer(0.8).timeout
	if not is_instance_valid(alma):
		return
	Jogo.jogador.prender(false)
	if Jogo.jogador.morto:
		alma.parada = false
		return
	if not alma.tentar():
		alma.parada = alma.tentativas <= 0
		_interface.avisar("A alma escapou" if alma.tentativas <= 0 else "Ela resistiu", "" if alma.tentativas <= 0 else "Restam %d" % alma.tentativas)
		return
	var nome: String = Criaturas.DADOS[alma.tipo].nome
	if Jogo.ha_vaga():
		Jogo.guardar_alma(alma.tipo, -1, alma.nivel)
	else:
		var sai := await _escolher_quem_sai(nome)
		if sai < 0:
			alma.fugir()
			_interface.avisar("Alma libertada", nome)
			Jogo.avancar_se("alma")
			return
		Jogo.guardar_alma(alma.tipo, sai, alma.nivel)
	Audio.tocar("alma")
	Efeitos.subida(Jogo.jogador, Corpo.COR_ESPECTRAL)
	_interface.avisar("Alma presa", nome, "alma")
	alma.queue_free()
	Jogo.avancar_se("alma")


## Devolve a posição da alma que sai, ou -1 para deixar a nova ir embora.
func _escolher_quem_sai(nova: String) -> int:
	Jogo.bloqueado = true
	var opcoes := []
	for presa in Jogo.almas:
		opcoes.append("Libertar %s nv %d" % [Jogo.nome_da_alma(presa), presa.n])
	opcoes.append("Deixar a nova ir")
	var escolha := await _interface.perguntar("O Elo", "%s cedeu, mas o elo está cheio. Quem você liberta?" % nova, opcoes)
	Jogo.bloqueado = false
	return escolha if escolha < Jogo.almas.size() else -1


func _abrir_bau(numero: int) -> void:
	var lugar: Dictionary = _mundo.lugares[numero]
	if _em_perigo():
		return
	Jogo.baus.append(_numero_do_lugar(numero))
	(Jogo.jogador.corpo as CorpoHumano).gesto("Interact", 1.3, 0.8)
	var ganhou := "+%d de ouro" % _dar_ouro(25 + int(lugar.nivel) * 9 + randi_range(0, 20))
	if numero % 3 == 0:
		Jogo.pontos += 1
		ganhou += ", +1 ponto de atributo"
	elif Jogo.pocoes < Jogo.POCOES_MAX:
		Jogo.pocoes += 1
		ganhou += ", +1 poção"
	Jogo.minerio += 1
	Efeitos.faisca((lugar.lugar_bau as Vector3) + Vector3.UP * 0.8, Color("ffd45e"), 40)
	Audio.tocar("missao")
	_interface.avisar("Baú aberto", ganhou, "espada")
	_dar_item(Itens.sortear(int(lugar.nivel), 1.8 if Jogo.tem("tesoureiro") else 1.3))
	_apagar_bau(numero)
	Jogo.status_mudou.emit()
	Jogo.gravar()


func _apagar_bau(numero: int) -> void:
	_mundo._escurecer(_mundo.lugares[numero].bau)


## Anuncia o lugar na primeira visita e o marca no mapa.
func _descobrir(eu: Vector3) -> void:
	for i in _mundo.lugares.size():
		if _numero_do_lugar(i) in Jogo.descobertos or Vector2(eu.x, eu.z).distance_to(_mundo.lugares[i].centro) > Lugares.DESCOBRIR:
			continue
		Jogo.descobertos.append(_numero_do_lugar(i))
		Jogo.ganhar_xp(maxi(Jogo.nivel, 1), false)
		_interface.anunciar(_mundo.lugares[i].nome)


func _usar_fogueira(indice: int) -> void:
	for inimigo in _inimigos:
		if is_instance_valid(inimigo) and inimigo.em_luta:
			_interface.avisar("Agora não", "Há inimigos lutando com você")
			return
	Jogo.bloqueado = true
	Jogo.fogueira = indice
	Jogo.cama = {}
	await _interface.escurecer(1.0, 0.4)
	_descansar()
	await _interface.escurecer(0.0, 0.5)
	Jogo.bloqueado = false
	_interface.avisar("Descanso", "Vida e poções cheias. Jogo gravado. Os inimigos voltaram.")


func _falar_com(chave: String) -> void:
	var quem: Morador = _moradores[chave]
	Jogo.bloqueado = true
	match quem.papel:
		"tome": await _falar_com_tome()
		"brasa":
			if Jogo.missao == Missoes.MISSAO_FORJA:
				await _interface.conversar(Falas.BRASA_FORJA)
				await _forjar()
			else:
				await _interface.conversar(Falas.BRASA_DEPOIS if Jogo.tem_lamina else Falas.BRASA_ESPERA)
				await _interface.abrir_forja()
		"runa":
			await _interface.conversar(Falas.RUNA)
			Jogo.pocoes = Jogo.POCOES_MAX
			Jogo.jogador.curar(Jogo.jogador.vida_maxima)
			Efeitos.subida(Jogo.jogador, Color("9fd0ff"))
			Audio.tocar("alma")
		"loja":
			if quem.nome == "Lia":
				await _interface.conversar(Falas.LIA)
			_encher_estoque()
			await _interface.abrir_loja(_estoque)
		"forja": await _interface.abrir_forja()
		"estalagem": await _interface.conversar(Falas.MARTA)
		"guia":
			var etapa := int(Jogo.etapas.get(Jogo.reino, 0))
			await _interface.conversar(Falas.do_guia(Jogo.reino, etapa))
			Jogo.avancar_se("guia")
		_:
			var ditas := Falas.PASSANTES.filter(func(f: Array) -> bool: return f[0] == quem.nome)
			await _interface.conversar([ditas.pick_random()])
	Jogo.bloqueado = false


func _falar_com_tome() -> void:
	if Jogo.missao == 0:
		await _interface.conversar(Falas.TOME_INICIO)
		var tipo: String = await _interface.escolher_arma()
		var arma := Itens.criar("arma", tipo, 2, 1)
		Jogo.guardar_item(arma)
		Jogo.usando.reserva = Jogo.usando.arma
		Jogo.equipar(arma, "arma")
		await _interface.conversar(Falas.TOME_CERVO)
		Jogo.avancar_se("falar_tome")
		_interface.avisar("Cervo de Tomé", "Aperte %s para montar" % Opcoes.nome_da_tecla("montar"))
	elif Jogo.missao > Missoes.MISSAO_RAINHA:
		await _interface.conversar(Falas.TOME_FIM)
	elif Jogo.missao == Missoes.MISSAO_RAINHA:
		await _interface.conversar(Falas.TOME_RAINHA)
	elif Jogo.missao == Missoes.MISSAO_SELOS:
		await _interface.conversar(Falas.TOME_SELOS)
	else:
		await _interface.conversar(Falas.TOME_AJUDA)


## Prateleira da loja: muda a cada descanso.
func _encher_estoque() -> void:
	if not _estoque.is_empty():
		return
	var nivel := maxi(Jogo.nivel, int(Reinos.FICHAS[Regioes.reino].nivel) if Regioes.reino > 0 else 2)
	for lugar: String in ["arma", "arma", "arma", "armadura", "armadura", "amuleto", "amuleto"]:
		_estoque.append(Itens.sortear(nivel, 1.6, lugar))


func _forjar() -> void:
	(_moradores.brasa.corpo as CorpoHumano).gesto("Chop", 1.0, 1.6)
	for i in 3:
		Audio.tocar("golpe")
		Efeitos.faisca(_mundo.no_chao(Regioes.D_REFUGIO + Vector2(12.2, 78.4), 1.0), Color("ffb84d"), 20)
		await get_tree().create_timer(0.45).timeout
	Jogo.tem_lamina = true
	if Jogo.itens.size() >= Itens.LIMITE_BOLSA:
		for item in Jogo.itens.duplicate():
			if not Jogo.em_uso(item):
				Jogo.vender(item)
				break
	var lamina := Jogo.dar_lamina()
	Jogo.usando.reserva = Jogo.usando.arma
	Jogo.equipar(lamina, "arma")
	Efeitos.subida(Jogo.jogador, Color("8fe0ff"))
	_mundo.abrir_trono()
	Jogo.avancar_se("falar_brasa")
	_interface.avisar("Lâmina do Crepúsculo", "Espada lendária. Sua arma anterior virou reserva.", "espada")


# --- Final -----------------------------------------------------------------------------------------

func _desfecho(aldric: Criatura) -> void:
	Jogo.bloqueado = true
	Audio.batalha(false)
	Efeitos.camera_lenta(0.25, 1.2)
	await get_tree().create_timer(1.6).timeout
	await _interface.conversar(Falas.ALDRIC_FIM)
	var escolha := await _interface.perguntar("O Elo", "A dívida é sua. O que você faz?", [
		"Poupar: descobrir o mandante", "Acabar: prender a alma dele",
	])
	var ganho := Jogo.ganhar_xp(aldric.nivel, true)
	Jogo.chefes_mortos.append("aldric")
	_inimigos.erase(aldric)
	if escolha == 0:
		Jogo.destino_aldric = "poupado"
		await _interface.conversar(Falas.ALDRIC_POUPADO)
	else:
		Jogo.destino_aldric = "preso"
		Jogo.guardar_alma("aldric", -1 if Jogo.ha_vaga() else await _sair_por("Aldric"))
		Audio.tocar("alma")
		await _interface.conversar(Falas.ALDRIC_PRESO)
	aldric.queue_free()
	Jogo.avancar_se("aldric")
	Jogo.gravar()
	_interface.avisar("Fim do capítulo 1", "+%d XP. Os portais acordaram: fale com Tomé." % ganho)
	Jogo.bloqueado = false


## No final Aldric sempre entra: alguém precisa sair.
func _sair_por(nome: String) -> int:
	var opcoes := Jogo.almas.map(func(presa: Dictionary) -> String: return "Libertar %s" % Jogo.nome_da_alma(presa))
	return await _interface.perguntar("O Elo", "O elo está cheio. Quem sai para %s entrar?" % nome, opcoes)


## Último andar: a escolha final muda as falas, a recompensa e o destino do elo.
func _fim_da_rainha() -> void:
	Jogo.bloqueado = true
	Audio.batalha(false)
	Efeitos.camera_lenta(0.25, 1.4)
	await get_tree().create_timer(1.8).timeout
	await _interface.conversar(Falas.RAINHA_QUEDA)
	var escolha: int = await _interface.perguntar("O Elo", "Ela já foi alguém. O que você faz?", ["Devolver o nome dela", "Tomar o elo para si"])
	Jogo.chefes_mortos.append("rainha")
	Jogo.avancar_se("rainha")
	await _interface.conversar(Falas.FIM_NOME if escolha == 0 else Falas.FIM_COROA)
	_dar_item(Itens.criar("amuleto", "chave", 60, 4, "Nome de Ísis") if escolha == 0 else Itens.criar("armadura", "placas", 60, 4, "Manto da Rainha"))
	Jogo.pontos_talento += 3
	Jogo.andar_abismo = Missoes.ANDAR_DA_RAINHA + 1
	_mundo.masmorra.mostrar_saida()
	Jogo.gravar()
	await _interface.mostrar_creditos()
	Jogo.bloqueado = false
	_interface.avisar("Fim", "O abismo continua para baixo. Umbraval espera em cima.")
