class_name Configuracoes
extends VBoxContainer
## Tela de configurações. Cada linha muda uma opção na hora e grava.

const ABAS := ["Vídeo", "Controles", "Som e texto", "Jogo"]
const ALTURA := 560.0

var _aba := 0
var _linhas: VBoxContainer
var _botoes: Array[Button] = []
var _esperando := "" ## ação que aguarda uma tecla nova
var _botao_esperando: Button


static func nova() -> Configuracoes:
	return Configuracoes.new()


func _ready() -> void:
	add_theme_constant_override("separation", 14)
	var topo := HBoxContainer.new()
	topo.alignment = BoxContainer.ALIGNMENT_CENTER
	topo.add_theme_constant_override("separation", 10)
	add_child(topo)
	for i in ABAS.size():
		var botao := Estilo.botao(ABAS[i], _abrir.bind(i))
		topo.add_child(botao)
		_botoes.append(botao)
	var rolagem := ScrollContainer.new()
	rolagem.custom_minimum_size = Vector2(860, ALTURA)
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rolagem.follow_focus = true
	add_child(rolagem)
	_linhas = VBoxContainer.new()
	_linhas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_linhas.add_theme_constant_override("separation", 8)
	rolagem.add_child(_linhas)
	_abrir(0)


func _abrir(aba: int) -> void:
	_aba = aba
	_esperando = ""
	for i in _botoes.size():
		_botoes[i].disabled = i == aba
	for antiga in _linhas.get_children():
		antiga.queue_free()
	match aba:
		0: _video()
		1: _controles()
		2: _som()
		3: _jogo()


func _video() -> void:
	_lista("Qualidade gráfica", "qualidade", range(Opcoes.QUALIDADES.size()), func(v: int) -> String: return Opcoes.QUALIDADES[v])
	_lista("Nitidez do 3D", "nitidez", range(Opcoes.NITIDEZ.size()), func(v: int) -> String:
		return "automática" if v == 0 else "%d%%" % roundi(Opcoes.NITIDEZ[v] * 100), "Automática: baixa sozinha quando a placa não dá conta")
	_lista("Limite de quadros", "limite_fps", Opcoes.LIMITES, func(v: int) -> String: return "sem limite" if v == 0 else "%d FPS" % v)
	_lista("V-Sync", "vsync", [false, true], _sim_ou_nao)
	_lista("Tela", "janela", range(Opcoes.JANELAS.size()), func(v: int) -> String: return Opcoes.JANELAS[v])
	if Opcoes.janela == 1:
		_lista("Tamanho da janela", "tamanho", range(Opcoes.TAMANHOS.size()), func(v: int) -> String: return "%d x %d" % [Opcoes.TAMANHOS[v].x, Opcoes.TAMANHOS[v].y])
	_faixa("Campo de visão", "campo_visao", 55.0, 100.0, 5.0, func(v: float) -> String: return "%d graus" % int(v))
	_lista("Mostrar FPS", "mostrar_fps", [false, true], _sim_ou_nao)


func _controles() -> void:
	_faixa("Sensibilidade do mouse", "sensibilidade", 0.2, 3.0, 0.1, func(v: float) -> String: return "%d%%" % roundi(v * 100))
	_lista("Inverter olhar vertical", "inverter_y", [false, true], _sim_ou_nao)
	for par: Array in Opcoes.ACOES:
		var acao: String = par[0]
		var botao: Button
		botao = Estilo.botao(Opcoes.nome_da_tecla(acao), func() -> void: _esperar(acao, botao))
		botao.custom_minimum_size.x = 250
		_linha(par[1]).add_child(botao)
	_linha("Voltar às teclas originais").add_child(Estilo.botao("Restaurar", func() -> void:
		Opcoes.teclas_de_fabrica()
		_abrir(1)))


func _som() -> void:
	var em_por_cento := func(v: float) -> String: return "%d%%" % roundi(v * 100)
	_faixa("Volume geral", "volume_geral", 0.0, 1.0, 0.1, em_por_cento)
	_faixa("Música", "volume_musica", 0.0, 1.0, 0.1, em_por_cento)
	_faixa("Efeitos", "volume_efeitos", 0.0, 1.0, 0.1, em_por_cento)
	_faixa("Vozes", "volume_vozes", 0.0, 1.0, 0.1, em_por_cento)
	_lista("Voz do computador", "voz_do_computador", [false, true], _sim_ou_nao, "Lê as falas que ainda não têm gravação")
	_lista("Legendas", "legendas", [false, true], _sim_ou_nao, "Sem legenda, o texto só aparece quando a fala não tem som")
	_faixa("Tamanho dos diálogos", "escala_dialogo", 0.8, 1.5, 0.1, em_por_cento)
	_faixa("Tamanho da interface", "escala_interface", 0.8, 1.2, 0.1, em_por_cento)


func _jogo() -> void:
	_lista("Dificuldade", "dificuldade", range(Opcoes.DIFICULDADES.size()), func(v: int) -> String: return Opcoes.DIFICULDADES[v],
		"Muda o dano na hora; a vida, nos próximos inimigos que surgirem")
	_lista("Tutorial na tela", "tutorial_ligado", [false, true], _sim_ou_nao)
	_linha("Repetir o tutorial").add_child(Estilo.botao("Recomeçar", func() -> void:
		Jogo.tutorial = 0
		Opcoes.mudar("tutorial_ligado", true)
		_abrir(3)))


# --- Linhas -------------------------------------------------------------------------

func _linha(nome: String, ajuda := "") -> HBoxContainer:
	var linha := HBoxContainer.new()
	linha.custom_minimum_size.y = 56
	linha.add_theme_constant_override("separation", 12)
	var textos := VBoxContainer.new()
	textos.alignment = BoxContainer.ALIGNMENT_CENTER
	textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textos.add_theme_constant_override("separation", -2)
	textos.add_child(Estilo.texto(nome, 23))
	if ajuda != "":
		textos.add_child(Estilo.texto(ajuda, 17, Estilo.SUAVE))
	linha.add_child(textos)
	_linhas.add_child(linha)
	return linha


func _sim_ou_nao(v: bool) -> String:
	return "sim" if v else "não"


## Opção com valores fixos, percorridos com as setas.
func _lista(nome: String, campo: String, valores: Array, mostrar: Callable, ajuda := "") -> void:
	var linha := _linha(nome, ajuda)
	var rotulo := Estilo.texto(mostrar.call(Opcoes.get(campo)), 23, Estilo.OURO, Estilo.FORTE)
	var andar := func(passo: int) -> void:
		var i := posmod(valores.find(Opcoes.get(campo)) + passo, valores.size())
		Opcoes.mudar(campo, valores[i])
		rotulo.text = mostrar.call(valores[i])
		if campo == "janela":
			_abrir(_aba)
	_com_setas(linha, rotulo, andar)


## Opção contínua, em passos.
func _faixa(nome: String, campo: String, menor: float, maior: float, passo: float, mostrar: Callable) -> void:
	var linha := _linha(nome)
	var rotulo := Estilo.texto(mostrar.call(Opcoes.get(campo)), 23, Estilo.OURO, Estilo.FORTE)
	var andar := func(sentido: int) -> void:
		var novo := snappedf(clampf(float(Opcoes.get(campo)) + passo * sentido, menor, maior), passo)
		Opcoes.mudar(campo, novo)
		rotulo.text = mostrar.call(novo)
	_com_setas(linha, rotulo, andar)


func _com_setas(linha: HBoxContainer, rotulo: Label, andar: Callable) -> void:
	rotulo.custom_minimum_size.x = 170
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	linha.add_child(Estilo.botao("<", andar.bind(-1)))
	linha.add_child(rotulo)
	linha.add_child(Estilo.botao(">", andar.bind(1)))


# --- Troca de tecla ---------------------------------------------------------------------

func _esperar(acao: String, botao: Button) -> void:
	if _esperando != "":
		_botao_esperando.text = Opcoes.nome_da_tecla(_esperando)
	_esperando = acao
	_botao_esperando = botao
	botao.text = "Aperte uma tecla"


func _input(evento: InputEvent) -> void:
	if _esperando == "" or not evento.is_pressed():
		return
	var codigo := 0
	if evento is InputEventKey:
		codigo = (evento as InputEventKey).physical_keycode
	elif evento is InputEventMouseButton:
		var botao := (evento as InputEventMouseButton).button_index
		if botao in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			return
		codigo = -botao
	else:
		return
	get_viewport().set_input_as_handled()
	Opcoes.trocar_tecla(_esperando, codigo)
	_esperando = ""
	# Espera o botão soltar para o mesmo clique não abrir outra troca.
	_abrir.call_deferred(1)
