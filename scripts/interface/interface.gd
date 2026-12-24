class_name Interface
extends CanvasLayer
## Tudo que aparece por cima do jogo: barras, missão, diálogos, painel e menus.

signal nova_jornada(morte_definitiva: bool)
signal continuar_jornada
signal voltar_ao_menu

const LETRAS_POR_SEGUNDO := 55.0
const COMANDOS := [["", "Mover"], ["correr", "Correr"], ["esquivar", "Esquivar"], ["atacar", "Golpe"], ["ataque_pesado", "Golpe pesado"], ["interagir", "Interagir, prender alma"],
	["habilidade", "Poder da alma"], ["trocar_alma", "Trocar alma"], ["pocao", "Poção"], ["travar", "Travar mira"], ["bloquear", "Bloquear e aparar"], ["tecnica", "Técnica da arma"], ["trocar_arma", "Trocar de arma"], ["trilha", "Mostrar o caminho"], ["montar", "Montar no cervo"], ["painel", "Bolsa e atributos"], ["mapa", "Mapa"]]

var _raiz: Control
var _jogo: Control
var _retrato: TextureRect
var _vida: Barra
var _folego: Barra
var _mana: Barra
var _xp: Barra
var _nivel: Label
var _pontos: Control
var _espaco_pocao: Espaco
var _espaco_poder: Espaco
var _espacos_alma: Array[Espaco] = []
var _poder_nome: Label
var _missao_titulo: Label
var _missao_texto: Label
var _missao_distancia: Label
var _coluna_direita: VBoxContainer
var _minimapa: Minimapa
var _imagem_mapa: Texture2D
var _dica: PanelContainer
var _dica_texto: Label
var _caixa_chefe: VBoxContainer
var _chefe_nome: Label
var _chefe_titulo: Label
var _chefe_barra: Barra
var _chefe: Criatura
var _avisos: VBoxContainer
var _regiao: PanelContainer
var _regiao_nome: Label
var _regiao_atual := ""
var _mira: TextureRect
var _veu: ColorRect
var _dano: TextureRect
var _dialogo: PanelContainer
var _dialogo_retrato: Control
var _dialogo_figura: TextureRect
var _dialogo_nome: Label
var _dialogo_texto: Label
var _dialogo_opcoes: HFlowContainer
var _dialogo_seguir: Control
var _tela: Control
var _painel_aberto := false
var _fps: Label
var _perigo: Barra ## frio, ar ou calor do reino
var _perigo_nome: Label
var _espaco_tecnica: EspacoTecnica
var _ouro: Label
var _avancar := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_raiz = _cheio(Control.new(), self)
	_raiz.theme = Estilo.tema()
	_jogo = _cheio(Control.new(), _raiz)
	_montar_dano()
	_cheio(Placas.new(), _jogo)
	_montar_status()
	_montar_direita()
	_montar_acoes()
	_montar_chefe()
	_montar_centro()
	_jogo.add_child(Tutorial.new())
	_veu = _cheio(ColorRect.new(), _raiz) as ColorRect
	_veu.color = Color(0.05, 0.02, 0.03, 0.0)
	_montar_dialogo()
	_jogo.visible = false
	Jogo.status_mudou.connect(_atualizar_status)
	Jogo.missao_mudou.connect(_atualizar_missao)
	Jogo.almas_mudaram.connect(_atualizar_alma)
	Jogo.aviso.connect(avisar)
	Jogo.subiu_de_nivel.connect(func(n: int) -> void: avisar("Nível %d" % n, "+%d pontos de atributo" % Jogo.PONTOS_POR_NIVEL, "alma"))


## Recebe a vista aérea do mundo, usada no canto e na tela de mapa.
func usar_mapa(imagem: Texture2D) -> void:
	_imagem_mapa = imagem
	_minimapa = Minimapa.novo(imagem)
	_coluna_direita.add_child(_minimapa)
	_coluna_direita.move_child(_minimapa, 0)
	_minimapa.size_flags_horizontal = Control.SIZE_SHRINK_END


func ligar_jogador(jogador: Jogador) -> void:
	jogador.vida_mudou.connect(_atualizar_status)
	jogador.recursos_mudaram.connect(_atualizar_recursos)
	_jogo.visible = true
	_atualizar_status()
	_atualizar_missao()
	_atualizar_alma()


func mostrar_jogo(visivel: bool) -> void:
	_jogo.visible = visivel


func _process(_delta: float) -> void:
	_jogo.modulate.a = 0.0 if _dialogo.visible else 1.0
	if not is_instance_valid(Jogo.jogador):
		return
	var jogador := Jogo.jogador
	var eu := Vector2(jogador.global_position.x, jogador.global_position.z)
	var em_dungeon := Jogo.mundo.masmorra != null
	_missao_distancia.visible = Jogo.missao_atual().evento != "" and not em_dungeon
	var falta := eu.distance_to(Jogo.missao_atual().alvo)
	_missao_distancia.text = "%d metros" % int(falta) if falta < 1000.0 else "%.1f km" % (falta / 1000.0)
	_fps.visible = Opcoes.mostrar_fps
	if _fps.visible:
		_fps.text = "%d FPS  ·  nitidez %d%%" % [Engine.get_frames_per_second(), roundi(Opcoes.escala_3d() * 100)]
	_ouro.text = "%d de ouro" % Jogo.ouro
	var mecanica := Jogo.mundo.mecanica
	_perigo.visible = mecanica != null and mecanica.nome() != "" and Jogo.mundo.masmorra == null
	_perigo_nome.visible = _perigo.visible
	if _perigo.visible:
		_perigo.valor = mecanica.medida
		_perigo._cor = Mecanica.CORES[mecanica.tipo]
		_perigo_nome.text = mecanica.nome()
	if is_instance_valid(_chefe) and not _chefe.morto and _chefe.em_luta and _chefe.distancia_ate(jogador) < 40.0:
		_chefe_barra.valor = _chefe.vida / _chefe.vida_maxima
		_chefe_barra.rotulo = "%d / %d" % [ceili(_chefe.vida), int(_chefe.vida_maxima)]
	else:
		_caixa_chefe.visible = false
	var regiao := Regioes.mais_proxima(eu)
	if not em_dungeon and regiao.nome != _regiao_atual and Regioes.dentro(regiao, eu) < 1.0 and not Jogo.bloqueado:
		_regiao_atual = regiao.nome
		anunciar(regiao.nome)
	_posicionar_mira(jogador)


# --- Montagem ---------------------------------------------------------------------

func _cheio(no: Control, pai: Node) -> Control:
	pai.add_child(no)
	no.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	no.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return no


## Ancora no canto e cresce na direção certa quando o conteúdo muda de tamanho.
func _ancorar(no: Control, canto: Control.LayoutPreset, margem: int) -> void:
	no.set_anchors_and_offsets_preset(canto, Control.PRESET_MODE_MINSIZE, margem)
	no.grow_horizontal = {0.0: Control.GROW_DIRECTION_END, 1.0: Control.GROW_DIRECTION_BEGIN}.get(no.anchor_left, Control.GROW_DIRECTION_BOTH)
	no.grow_vertical = {0.0: Control.GROW_DIRECTION_END, 1.0: Control.GROW_DIRECTION_BEGIN}.get(no.anchor_top, Control.GROW_DIRECTION_BOTH)


## Retrato emoldurado. Devolve o quadro; a figura fica em "Figura".
func _quadro(lado: float) -> Control:
	var quadro := Control.new()
	quadro.custom_minimum_size = Vector2.ONE * lado
	quadro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for camada: String in ["retrato_fundo", "Figura", "retrato"]:
		var i := Estilo.imagem(null if camada == "Figura" else Estilo.peca(camada), Vector2.ZERO)
		i.name = camada
		quadro.add_child(i)
		i.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		if camada == "Figura":
			var folga := lado * 0.125
			i.offset_left = folga
			i.offset_top = folga
			i.offset_right = -folga
			i.offset_bottom = -folga
	return quadro


func _montar_dano() -> void:
	var degrade := Gradient.new()
	degrade.set_color(0, Color(0.6, 0.02, 0.05, 0.0))
	degrade.set_color(1, Color(0.6, 0.02, 0.05, 0.85))
	degrade.set_offset(0, 0.55)
	var textura := GradientTexture2D.new()
	textura.gradient = degrade
	textura.fill = GradientTexture2D.FILL_RADIAL
	textura.fill_from = Vector2(0.5, 0.5)
	textura.fill_to = Vector2(1.0, 1.0)
	_dano = _cheio(TextureRect.new(), _jogo) as TextureRect
	_dano.texture = textura
	_dano.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_dano.modulate.a = 0.0


func _montar_status() -> void:
	var bloco := Control.new()
	bloco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_jogo.add_child(bloco)
	bloco.position = Vector2(26, 22)
	var colunas := [[Estilo.VIDA, Vector2(398, 38), "vida", false, Vector2(136, 16)], [Estilo.FOLEGO, Vector2(330, 27), "folego", true, Vector2(140, 60)],
		[Estilo.MANA, Vector2(330, 27), "mana", true, Vector2(140, 92)]]
	var barras: Array[Barra] = []
	for c: Array in colunas:
		var barra := Barra.nova(c[0], c[1], c[2], c[3])
		bloco.add_child(barra)
		barra.position = c[4]
		barra.size = c[1]
		barras.append(barra)
	_vida = barras[0]
	_folego = barras[1]
	_mana = barras[2]
	var quadro := _quadro(148)
	bloco.add_child(quadro)
	quadro.size = Vector2(148, 148)
	_retrato = quadro.get_node("Figura")
	_retrato.texture = Elenco.retrato("kaion")
	_xp = Barra.nova(Estilo.XP, Vector2(148, 21), "", true)
	bloco.add_child(_xp)
	_xp.position = Vector2(0, 145)
	_xp.size = Vector2(148, 21)
	var escudo := Estilo.imagem(Estilo.peca("escudo"), Vector2(96, 46))
	bloco.add_child(escudo)
	escudo.position = Vector2(26, 120)
	escudo.size = Vector2(96, 46)
	_nivel = Estilo.texto("", 19, Estilo.TEXTO, Estilo.FORTE)
	_nivel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	escudo.add_child(_nivel)
	_nivel.position = Vector2(0, 3)
	_nivel.size = Vector2(96, 26)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 8)
	linha.position = Vector2(162, 126)
	bloco.add_child(linha)
	linha.add_child(Estilo.tecla_de("painel"))
	linha.add_child(Estilo.texto("", 20, Estilo.OURO, Estilo.FORTE))
	_pontos = linha
	_perigo = Barra.nova(Color.WHITE, Vector2(300, 24), "", true)
	bloco.add_child(_perigo)
	_perigo.position = Vector2(162, 162)
	_perigo.size = Vector2(300, 24)
	_perigo_nome = Estilo.texto("", 17, Estilo.TEXTO, Estilo.FORTE)
	bloco.add_child(_perigo_nome)
	_perigo_nome.position = Vector2(162, 186)


func _montar_direita() -> void:
	_coluna_direita = VBoxContainer.new()
	_coluna_direita.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_coluna_direita.add_theme_constant_override("separation", 10)
	_jogo.add_child(_coluna_direita)
	_ancorar(_coluna_direita, Control.PRESET_TOP_RIGHT, 18)
	var painel := PanelContainer.new()
	painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	painel.custom_minimum_size.x = 330
	painel.size_flags_horizontal = Control.SIZE_SHRINK_END
	_coluna_direita.add_child(painel)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 14)
	painel.add_child(linha)
	var icone := Estilo.imagem(Estilo.peca("icone_missao"), Vector2(46, 46))
	icone.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	linha.add_child(icone)
	var textos := VBoxContainer.new()
	textos.add_theme_constant_override("separation", 1)
	textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linha.add_child(textos)
	_missao_titulo = Estilo.titulo("", 20)
	_missao_texto = Estilo.texto("", 20)
	_missao_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_missao_texto.custom_minimum_size.x = 215
	_missao_distancia = Estilo.texto("", 18, Estilo.SUAVE)
	_ouro = Estilo.texto("", 19, Estilo.OURO, Estilo.FORTE)
	_ouro.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_fps = Estilo.texto("", 17, Estilo.SUAVE)
	_fps.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for rotulo: Label in [_ouro, _fps]:
		_coluna_direita.add_child(rotulo)
	for rotulo: Label in [_missao_titulo, _missao_texto, _missao_distancia]:
		textos.add_child(rotulo)


func _montar_acoes() -> void:
	var coluna := VBoxContainer.new()
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.add_theme_constant_override("separation", 4)
	_jogo.add_child(coluna)
	_poder_nome = Estilo.titulo("", 19)
	_poder_nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coluna.add_child(_poder_nome)
	var linha := HBoxContainer.new()
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	linha.add_theme_constant_override("separation", 8)
	coluna.add_child(linha)
	_espaco_pocao = Espaco.new()
	_espaco_poder = Espaco.new()
	_espaco_tecnica = EspacoTecnica.new()
	linha.add_child(_espaco_tecnica)
	linha.add_child(_espaco_pocao)
	linha.add_child(_espaco_poder)
	linha.add_child(Estilo.imagem(Estilo.peca("mira"), Vector2(26, 84)))
	for i in Jogo.VAGAS_MAX:
		var espaco := Espaco.new()
		linha.add_child(espaco)
		_espacos_alma.append(espaco)
	_rotular_teclas()
	Opcoes.teclas_mudaram.connect(_rotular_teclas)
	_ancorar(coluna, Control.PRESET_CENTER_BOTTOM, 34)


func _rotular_teclas() -> void:
	for par: Array in [[_espaco_pocao, "pocao"], [_espaco_poder, "habilidade"], [_espacos_alma[0], "trocar_alma"]]:
		(par[0] as Espaco).tecla = Opcoes.nome_da_tecla(par[1])
		(par[0] as Espaco).queue_redraw()


func _montar_chefe() -> void:
	_caixa_chefe = VBoxContainer.new()
	_caixa_chefe.visible = false
	_caixa_chefe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caixa_chefe.add_theme_constant_override("separation", 0)
	_jogo.add_child(_caixa_chefe)
	_chefe_nome = Estilo.titulo("", 34, Color("ffe2ad"))
	_chefe_titulo = Estilo.texto("", 20, Estilo.SUAVE)
	for rotulo: Label in [_chefe_nome, _chefe_titulo]:
		rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_caixa_chefe.add_child(rotulo)
	_chefe_barra = Barra.nova(Estilo.VIDA, Vector2(760, 34))
	_caixa_chefe.add_child(_chefe_barra)
	_caixa_chefe.add_child(Estilo.divisoria())
	_ancorar(_caixa_chefe, Control.PRESET_CENTER_TOP, 22)


func _montar_centro() -> void:
	_avisos = VBoxContainer.new()
	_avisos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_avisos.add_theme_constant_override("separation", 6)
	_jogo.add_child(_avisos)
	_ancorar(_avisos, Control.PRESET_CENTER_LEFT, 26)
	_regiao = PanelContainer.new()
	_regiao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_regiao.add_theme_stylebox_override("panel", Estilo.faixa(84, 22))
	_regiao.modulate.a = 0.0
	_regiao_nome = Estilo.titulo("", 36, Color("ffe6b8"))
	_regiao.add_child(_regiao_nome)
	_jogo.add_child(_regiao)
	_ancorar(_regiao, Control.PRESET_CENTER_TOP, 190)
	_dica = PanelContainer.new()
	_dica.visible = false
	_dica.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dica.add_theme_stylebox_override("panel", Estilo.painel_simples(28, 18))
	_dica.custom_minimum_size.y = 68
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 12)
	_dica.add_child(linha)
	linha.add_child(Estilo.tecla_de("interagir"))
	_dica_texto = Estilo.texto("", 23)
	linha.add_child(_dica_texto)
	_jogo.add_child(_dica)
	_ancorar(_dica, Control.PRESET_CENTER_BOTTOM, 205)
	_mira = Estilo.imagem(Estilo.peca("mira"), Vector2(40, 40))
	_mira.visible = false
	_jogo.add_child(_mira)


func _montar_dialogo() -> void:
	_dialogo = PanelContainer.new()
	_dialogo.add_theme_stylebox_override("panel", Estilo.painel())
	_dialogo.custom_minimum_size = Vector2(1120, 240)
	_dialogo.visible = false
	_raiz.add_child(_dialogo)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 28)
	_dialogo.add_child(linha)
	_dialogo_retrato = _quadro(168)
	_dialogo_retrato.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_dialogo_figura = _dialogo_retrato.get_node("Figura")
	linha.add_child(_dialogo_retrato)
	var coluna := VBoxContainer.new()
	coluna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coluna.add_theme_constant_override("separation", 8)
	linha.add_child(coluna)
	_dialogo_nome = Estilo.titulo("", 27)
	_dialogo_texto = Estilo.texto("", 27)
	_dialogo_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dialogo_texto.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_dialogo_opcoes = HFlowContainer.new()
	_dialogo_opcoes.add_theme_constant_override("h_separation", 16)
	_dialogo_opcoes.add_theme_constant_override("v_separation", 10)
	var seguir := HBoxContainer.new()
	seguir.alignment = BoxContainer.ALIGNMENT_END
	seguir.add_theme_constant_override("separation", 10)
	seguir.add_child(Estilo.tecla_de("interagir"))
	seguir.add_child(Estilo.texto("continuar", 19, Estilo.SUAVE))
	_dialogo_seguir = seguir
	for no: Control in [_dialogo_nome, _dialogo_texto, _dialogo_opcoes, _dialogo_seguir]:
		coluna.add_child(no)
	_ancorar(_dialogo, Control.PRESET_CENTER_BOTTOM, 44)


# --- Atualização ----------------------------------------------------------------------

func _atualizar_status() -> void:
	if not is_instance_valid(Jogo.jogador):
		return
	var j := Jogo.jogador
	var antes := _vida.valor
	_vida.valor = j.vida / j.vida_maxima
	if _vida.valor < antes - 0.005:
		_dano.modulate.a = 0.75
		create_tween().tween_property(_dano, "modulate:a", 0.0, 0.5)
	_vida.rotulo = "%d / %d" % [ceili(j.vida), int(j.vida_maxima)]
	_nivel.text = "Nv %d" % Jogo.nivel
	_xp.valor = float(Jogo.xp) / Jogo.xp_para_subir()
	_pontos.visible = Jogo.pontos > 0
	(_pontos.get_child(1) as Label).text = "%d pontos para usar" % Jogo.pontos


func _atualizar_recursos() -> void:
	var j := Jogo.jogador
	_folego.valor = j.folego / Jogo.folego_maximo()
	_mana.valor = j.mana / Jogo.mana_maxima()
	_mana.rotulo = "%d / %d" % [int(j.mana), int(Jogo.mana_maxima())]
	_folego.rotulo = "%d / %d" % [int(j.folego), int(Jogo.folego_maximo())]
	_espaco_pocao.atualizar(Estilo.peca("icone_pocao"), false, Jogo.pocoes == 0, str(Jogo.pocoes))
	if not Jogo.almas.is_empty():
		var tipo: String = Criaturas.DADOS[Jogo.almas[Jogo.alma_ativa].t].habilidade
		_espaco_poder.atualizar(Estilo.icone_do_poder(tipo), false, j.mana < float(Criaturas.HABILIDADES[tipo].mana), str(int(Criaturas.HABILIDADES[tipo].mana)))


func _atualizar_missao() -> void:
	var m := Jogo.missao_atual()
	_missao_titulo.text = m.titulo
	var feito := Jogo.selos.size() if m.evento == "selo" else Jogo.contagem
	_missao_texto.text = m.texto + ("  %d/%d" % [feito, m.total] if int(m.total) > 1 else "")
	_missao_distancia.visible = m.evento != ""


func _atualizar_alma() -> void:
	var vagas := Jogo.vagas_de_alma()
	for i in _espacos_alma.size():
		var espaco := _espacos_alma[i]
		espaco.visible = i < vagas
		espaco.atualizar(Elenco.retrato(Jogo.almas[i].t) if i < Jogo.almas.size() else null, i == Jogo.alma_ativa and i < Jogo.almas.size())
	if Jogo.almas.is_empty():
		_poder_nome.text = ""
		_espaco_poder.atualizar(null)
		return
	var ficha: Dictionary = Criaturas.DADOS[Jogo.almas[Jogo.alma_ativa].t]
	_poder_nome.text = Criaturas.HABILIDADES[ficha.habilidade].nome


func mostrar_chefe(chefe: Criatura) -> void:
	_chefe = chefe
	_chefe_nome.text = chefe.nome
	_chefe_titulo.text = "%s  ·  nível %d" % [chefe.dados.titulo, chefe.nivel]
	_caixa_chefe.visible = true


func dica(texto: String) -> void:
	_dica.visible = texto != ""
	if texto != "" and _dica_texto.text != texto:
		_dica_texto.text = texto
		_dica.reset_size()
		_ancorar(_dica, Control.PRESET_CENTER_BOTTOM, 205)


func avisar(titulo: String, texto: String, icone := "", cor := Estilo.OURO) -> void:
	var painel := PanelContainer.new()
	painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	painel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	painel.add_theme_stylebox_override("panel", Estilo.painel_simples(22, 15))
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 14)
	painel.add_child(linha)
	if icone != "":
		linha.add_child(Estilo.imagem(Estilo.peca("icone_" + icone), Vector2(42, 42)))
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 0)
	linha.add_child(coluna)
	coluna.add_child(Estilo.titulo(titulo, 20, cor))
	if texto != "":
		coluna.add_child(Estilo.texto(texto, 20))
	_avisos.add_child(painel)
	while _avisos.get_child_count() > 5:
		_avisos.get_child(0).free()
	painel.modulate.a = 0.0
	var t := painel.create_tween()
	t.tween_property(painel, "modulate:a", 1.0, 0.2)
	t.tween_interval(3.4)
	t.tween_property(painel, "modulate:a", 0.0, 0.5)
	t.tween_callback(painel.queue_free)


func anunciar(nome: String) -> void:
	_regiao_nome.text = nome
	_regiao.reset_size()
	_ancorar(_regiao, Control.PRESET_CENTER_TOP, 190)
	var t := create_tween()
	t.tween_property(_regiao, "modulate:a", 1.0, 0.6)
	t.tween_interval(1.9)
	t.tween_property(_regiao, "modulate:a", 0.0, 0.9)


func _posicionar_mira(jogador: Jogador) -> void:
	_mira.visible = jogador.alvo != null and not jogador.camera().is_position_behind(jogador.alvo.centro())
	if _mira.visible:
		_mira.position = jogador.camera().unproject_position(jogador.alvo.centro()) - _mira.size * 0.5


# --- Véu e diálogo ------------------------------------------------------------------------

func escurecer(alfa: float, tempo: float) -> void:
	var t := create_tween()
	t.tween_property(_veu, "color:a", alfa, tempo)
	await t.finished


## Mostra falas [quem, texto] em sequência e devolve quando a última é fechada.
func conversar(falas: Array) -> void:
	_dialogo.visible = true
	_dialogo_opcoes.visible = false
	_dialogo_seguir.visible = true
	for fala: Array in falas:
		await _falar(fala[0], fala[1])
	Audio.calar()
	_dialogo.visible = false


## Pergunta com opções. Devolve o índice escolhido.
func perguntar(quem: String, pergunta: String, opcoes: Array) -> int:
	_dialogo.visible = true
	_dialogo_seguir.visible = false
	_dialogo_nome.text = quem
	_mostrar_retrato(quem)
	_ajustar_letra()
	_dialogo_texto.text = pergunta
	_dialogo_texto.visible_ratio = 1.0
	for antigo in _dialogo_opcoes.get_children():
		antigo.free()
	var escolha := [-1]
	for i in opcoes.size():
		var botao := Estilo.botao(opcoes[i], func() -> void: escolha[0] = i)
		botao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_dialogo_opcoes.add_child(botao)
	_dialogo_opcoes.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	(_dialogo_opcoes.get_child(0) as Button).grab_focus()
	while escolha[0] < 0:
		await get_tree().process_frame
	_dialogo.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	return escolha[0]


func _ajustar_letra() -> void:
	_dialogo_texto.add_theme_font_size_override("font_size", roundi(27 * Opcoes.escala_dialogo))


func _mostrar_retrato(quem: String) -> void:
	_dialogo_figura.texture = Elenco.retrato(Elenco.RETRATOS[quem]) if Elenco.RETRATOS.has(quem) else Estilo.peca("icone_alma")


func _falar(quem: String, conteudo: String) -> void:
	_dialogo_nome.text = quem
	_mostrar_retrato(quem)
	_ajustar_letra()
	var com_som := Audio.falar(quem, conteudo)
	_dialogo_texto.text = conteudo if Opcoes.legendas or not com_som else "..."
	_dialogo_texto.visible_ratio = 0.0
	_avancar = false
	var t := create_tween()
	t.tween_property(_dialogo_texto, "visible_ratio", 1.0, conteudo.length() / LETRAS_POR_SEGUNDO)
	while t.is_running() and not _avancar:
		await get_tree().process_frame
	t.kill()
	_dialogo_texto.visible_ratio = 1.0
	_avancar = false
	while not _avancar:
		await get_tree().process_frame


func _input(evento: InputEvent) -> void:
	if _dialogo.visible and _dialogo_seguir.visible:
		if evento.is_action_pressed("interagir") or evento.is_action_pressed("atacar") or evento.is_action_pressed("esquivar"):
			_avancar = true
			get_viewport().set_input_as_handled()
		return
	if not _jogo.visible or not is_instance_valid(Jogo.jogador):
		return
	if evento.is_action_pressed("painel"):
		get_viewport().set_input_as_handled()
		if _painel_aberto:
			fechar_tela()
		elif not Jogo.bloqueado:
			_abrir_atributos()
	elif evento.is_action_pressed("mapa"):
		get_viewport().set_input_as_handled()
		if _painel_aberto:
			fechar_tela()
		elif not Jogo.bloqueado:
			_abrir_mapa()
	elif evento.is_action_pressed("pausar"):
		get_viewport().set_input_as_handled()
		if _painel_aberto:
			fechar_tela()
		elif not Jogo.bloqueado:
			_abrir_pausa()


# --- Telas -----------------------------------------------------------------------------------

func _nova_tela(largura: float, titulo: String) -> VBoxContainer:
	if is_instance_valid(_tela):
		_tela.queue_free()
	_tela = _cheio(Control.new(), _raiz)
	var sombra := _cheio(ColorRect.new(), _tela) as ColorRect
	sombra.color = Color(0.05, 0.02, 0.03, 0.55)
	var pilha := VBoxContainer.new()
	pilha.add_theme_constant_override("separation", -26)
	_tela.add_child(pilha)
	var faixa := PanelContainer.new()
	faixa.add_theme_stylebox_override("panel", Estilo.faixa(80, 21))
	faixa.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	faixa.z_index = 1
	faixa.add_child(Estilo.titulo(titulo, 30, Color("ffe6b8")))
	pilha.add_child(faixa)
	var painel := PanelContainer.new()
	painel.add_theme_stylebox_override("panel", Estilo.moldura("painel", 72, 52, 52))
	painel.custom_minimum_size.x = largura
	pilha.add_child(painel)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 14)
	painel.add_child(coluna)
	_ancorar(pilha, Control.PRESET_CENTER, 0)
	return coluna


func _lista_de_comandos(colunas: int) -> GridContainer:
	var grade := GridContainer.new()
	grade.columns = colunas
	grade.add_theme_constant_override("h_separation", 26)
	grade.add_theme_constant_override("v_separation", 7)
	for c: Array in COMANDOS:
		var linha := HBoxContainer.new()
		linha.add_theme_constant_override("separation", 10)
		var andar := "".join(["frente", "esquerda", "tras", "direita"].map(Opcoes.nome_da_tecla))
		linha.add_child(Estilo.tecla(Opcoes.nome_da_tecla(c[0]) if c[0] != "" else andar))
		linha.add_child(Estilo.texto(c[1], 20, Estilo.SUAVE))
		grade.add_child(linha)
	return grade


func _pausar_com_tela() -> void:
	_painel_aberto = true
	Jogo.bloqueado = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func fechar_tela() -> void:
	if is_instance_valid(_tela):
		_tela.queue_free()
	if _painel_aberto:
		_painel_aberto = false
		Jogo.bloqueado = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _abrir_atributos() -> void:
	_pausar_com_tela()
	var coluna := _nova_tela(1200, "Kaion")
	coluna.add_child(Painel.novo())
	coluna.add_child(Estilo.botao("Voltar", fechar_tela))


## Balcões: quem chama espera o jogador sair.
func abrir_loja(estoque: Array[Dictionary]) -> void:
	await _balcao("Loja", Painel.novo("loja", estoque))


func abrir_forja() -> void:
	await _balcao("Forja", Painel.novo("forja"))


func _balcao(titulo: String, painel: Painel) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var coluna := _nova_tela(1200, titulo)
	coluna.add_child(painel)
	var saiu := [false]
	var sair := Estilo.botao("Sair", func() -> void: saiu[0] = true)
	coluna.add_child(sair)
	sair.grab_focus()
	while not saiu[0]:
		if Input.is_action_just_pressed("pausar") or not is_instance_valid(painel):
			break
		await get_tree().process_frame
	if is_instance_valid(_tela):
		_tela.queue_free()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Nove cartões, um por estilo. Devolve o tipo escolhido.
func escolher_arma() -> String:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var coluna := _nova_tela(1240, "Escolha sua arma")
	var grade := GridContainer.new()
	grade.columns = 3
	grade.add_theme_constant_override("h_separation", 14)
	grade.add_theme_constant_override("v_separation", 14)
	coluna.add_child(grade)
	var escolha := [""]
	for tipo: String in Armas.TIPOS:
		var ficha: Dictionary = Armas.TIPOS[tipo]
		var cartao := PanelContainer.new()
		cartao.custom_minimum_size = Vector2(370, 190)
		grade.add_child(cartao)
		var dentro := VBoxContainer.new()
		cartao.add_child(dentro)
		var topo := HBoxContainer.new()
		topo.add_theme_constant_override("separation", 12)
		dentro.add_child(topo)
		topo.add_child(QuadroItem.novo({"id": -9, "lugar": "arma", "tipo": tipo, "nome": ficha.nome, "nivel": 2, "raridade": 1, "melhoria": 0, "bonus": {}}, false))
		var textos := VBoxContainer.new()
		textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		topo.add_child(textos)
		textos.add_child(Estilo.titulo(ficha.nome, 19))
		var resumo := Estilo.texto(ficha.resumo, 17, Estilo.SUAVE)
		resumo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		resumo.custom_minimum_size.x = 210
		textos.add_child(resumo)
		dentro.add_child(Estilo.botao("Escolher", func() -> void: escolha[0] = tipo))
	(grade.get_child(0).find_children("*", "Button", true, false)[1] as Button).grab_focus()
	while escolha[0] == "":
		await get_tree().process_frame
	_tela.queue_free()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	return escolha[0]


## Créditos do final, com a tela escura. Qualquer tecla de avançar encerra.
func mostrar_creditos() -> void:
	await escurecer(0.92, 1.2)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 16)
	_raiz.add_child(coluna)
	for linha: Array in [["Elo das Almas", 62, Color("ffdf9c")], ["Uma jornada de Marcos", 28, Estilo.TEXTO], ["", 12, Estilo.TEXTO],
			["Modelos: Quaternius, Poly Haven, Kenney, Kay Lousberg e The Lost Storm", 21, Estilo.SUAVE], ["Créditos completos na pasta licencas", 19, Estilo.SUAVE], ["", 12, Estilo.TEXTO],
			["Nível %d  ·  %d lugares  ·  %d baús" % [Jogo.nivel, Jogo.descobertos.size(), Jogo.baus.size()], 24, Estilo.OURO], ["Aperte %s para continuar" % Opcoes.nome_da_tecla("interagir"), 20, Estilo.SUAVE]]:
		var rotulo := Estilo.titulo(linha[0], linha[1], linha[2]) if int(linha[1]) > 40 else Estilo.texto(linha[0], linha[1], linha[2])
		rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		coluna.add_child(rotulo)
	_ancorar(coluna, Control.PRESET_CENTER, 0)
	await get_tree().create_timer(1.0).timeout
	_avancar = false
	while not _avancar and not Input.is_action_just_pressed("interagir"):
		await get_tree().process_frame
	coluna.queue_free()
	await escurecer(0.0, 1.0)


func _abrir_mapa() -> void:
	_pausar_com_tela()
	var coluna := _nova_tela(880, "Umbraval" if Regioes.reino == 0 else Reinos.FICHAS[Regioes.reino].nome)
	var mapa := Minimapa.novo(_imagem_mapa, 740, true)
	mapa.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	coluna.add_child(mapa)
	var vistos := "Lugares achados: %d de %d  ·  Baús abertos: %d" % [_neste_reino(Jogo.descobertos), Jogo.mundo.lugares.size(), _neste_reino(Jogo.baus)]
	coluna.add_child(Estilo.texto(vistos, 20, Estilo.SUAVE))
	coluna.add_child(Estilo.botao("Voltar", fechar_tela))


func _neste_reino(numeros: Array[int]) -> int:
	return numeros.filter(func(n: int) -> bool: return floori(n / 1000.0) == Regioes.reino).size()


func _abrir_pausa() -> void:
	if not _painel_aberto:
		_pausar_com_tela()
	var coluna := _nova_tela(960, "Pausa")
	coluna.add_child(_lista_de_comandos(3))
	coluna.add_child(Estilo.divisoria())
	coluna.add_child(Estilo.texto("O jogo grava ao descansar na fogueira, abrir baú e avançar na missão.", 19, Estilo.SUAVE))
	var continuar := Estilo.botao("Continuar", fechar_tela)
	coluna.add_child(continuar)
	coluna.add_child(Estilo.botao("Configurações", func() -> void: _abrir_configuracoes(_abrir_pausa)))
	coluna.add_child(Estilo.botao("Menu inicial", func() -> void:
		fechar_tela()
		voltar_ao_menu.emit()))
	continuar.grab_focus()


func _abrir_configuracoes(volta: Callable) -> void:
	var coluna := _nova_tela(980, "Configurações")
	var tela := Configuracoes.nova()
	coluna.add_child(tela)
	var voltar := Estilo.botao("Voltar", volta)
	coluna.add_child(voltar)
	voltar.grab_focus()


func abrir_menu() -> void:
	_jogo.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if is_instance_valid(_tela):
		_tela.queue_free()
	_tela = _cheio(Control.new(), _raiz)
	var painel := PanelContainer.new()
	painel.add_theme_stylebox_override("panel", Estilo.moldura("painel", 72, 56, 48))
	_tela.add_child(painel)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 14)
	coluna.custom_minimum_size.x = 520
	painel.add_child(coluna)
	var nome := Estilo.titulo("Elo das Almas", 60, Color("ffdf9c"))
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coluna.add_child(nome)
	coluna.add_child(Estilo.divisoria())
	var frase := Estilo.texto("Traído no topo. De volta ao nível zero.", 23, Estilo.SUAVE)
	frase.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coluna.add_child(frase)
	var primeiro: Button
	if Jogo.existe_gravacao():
		primeiro = Estilo.botao("Continuar", func() -> void:
			fechar_tela()
			continuar_jornada.emit())
		coluna.add_child(primeiro)
	var definitiva := [false]
	var nova := Estilo.botao("Nova jornada", func() -> void:
		fechar_tela()
		nova_jornada.emit(definitiva[0]))
	coluna.add_child(nova)
	var modo: Button
	modo = Estilo.botao("Morte definitiva: não", func() -> void:
		definitiva[0] = not definitiva[0]
		modo.text = "Morte definitiva: %s" % ("sim" if definitiva[0] else "não"))
	modo.tooltip_text = "Se Kaion morrer, a jornada é apagada"
	coluna.add_child(modo)
	var dureza: Button
	dureza = Estilo.botao("Dificuldade: %s" % Opcoes.DIFICULDADES[Opcoes.dificuldade], func() -> void:
		Opcoes.mudar("dificuldade", (Opcoes.dificuldade + 1) % Opcoes.DIFICULDADES.size())
		dureza.text = "Dificuldade: %s" % Opcoes.DIFICULDADES[Opcoes.dificuldade])
	coluna.add_child(dureza)
	coluna.add_child(Estilo.botao("Configurações", func() -> void: _abrir_configuracoes(abrir_menu)))
	coluna.add_child(Estilo.botao("Sair", func() -> void: get_tree().quit()))
	var versao := Estilo.texto("Versão %s" % ProjectSettings.get_setting("application/config/version"), 17, Estilo.SUAVE)
	versao.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coluna.add_child(versao)
	_ancorar(painel, Control.PRESET_CENTER_LEFT, 90)
	(primeiro if primeiro else nova).grab_focus()
