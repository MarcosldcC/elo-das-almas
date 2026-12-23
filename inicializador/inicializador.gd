extends Control
## Confere a versão publicada, baixa só o que mudou e abre o jogo.
##
## O manifesto (versao.json) lista cada peça com tamanho e sha256. Nada é instalado
## sem bater com esse resumo, e uma falha no meio mantém a versão anterior intacta.

const REPOSITORIO := "https://github.com/MarcosldcC/elo-das-almas"
const PASTA := "user://jogo/"
const MANIFESTO_LOCAL := PASTA + "versao.json"
## Só estes nomes são aceitos do manifesto.
const PECAS := ["motor", "codigo", "arte"]
const TAMANHO_MAXIMO := 1024 * 1024 * 1024
const TAMANHO_MANIFESTO := 64 * 1024
const BLOCO := 1024 * 1024

var _base := REPOSITORIO + "/releases/"
var _pedido: HTTPRequest
var _barra: ProgressBar
var _texto: Label
var _detalhe: Label
var _botoes: HBoxContainer
var _baixando := false
var _feito := 0
var _total := 0


func _ready() -> void:
	# Endereço alternativo só para testes, e só nesta própria máquina.
	for argumento in OS.get_cmdline_user_args():
		if argumento.begins_with("--endereco=http://127.0.0.1:"):
			_base = argumento.trim_prefix("--endereco=")
	_montar_tela()
	_pedido = HTTPRequest.new()
	_pedido.max_redirects = 8
	_pedido.download_chunk_size = 256 * 1024
	add_child(_pedido)
	DirAccess.make_dir_recursive_absolute(PASTA)
	_iniciar()


func _process(_delta: float) -> void:
	if _baixando:
		var agora := _feito + _pedido.get_downloaded_bytes()
		_barra.value = float(agora) / maxf(_total, 1.0)
		_detalhe.text = "%.0f de %.0f MB" % [agora / 1e6, _total / 1e6]


func _iniciar() -> void:
	_limpar_botoes()
	_barra.value = 0.0
	_texto.text = "Procurando atualização..."
	_detalhe.text = ""
	var instalado := _ler_manifesto(FileAccess.get_file_as_string(MANIFESTO_LOCAL) if FileAccess.file_exists(MANIFESTO_LOCAL) else "")
	var novo := await _buscar_manifesto()
	if novo.is_empty():
		if _completo(instalado):
			_abrir("Sem conexão com o servidor. Abrindo a versão instalada.")
		else:
			_falhar("Não consegui falar com o servidor. Confira a internet e tente de novo.")
		return
	var faltam: Array[String] = []
	for peca: String in PECAS:
		if not _tem(novo, peca):
			faltam.append(peca)
	if faltam.is_empty():
		_guardar(novo)
		_abrir("Tudo atualizado. Versão %s" % novo.versao)
		return
	var erro := await _atualizar(novo, faltam)
	if erro == "":
		_guardar(novo)
		_abrir("Atualizado para a versão %s" % novo.versao)
	else:
		_falhar(erro, _completo(instalado))


# --- Manifesto ------------------------------------------------------------------------

func _buscar_manifesto() -> Dictionary:
	_pedido.download_file = ""
	_pedido.body_size_limit = TAMANHO_MANIFESTO
	_pedido.timeout = 12.0
	if _pedido.request(_base + "latest/download/versao.json") != OK:
		return {}
	var resposta: Array = await _pedido.request_completed
	if resposta[0] != HTTPRequest.RESULT_SUCCESS or resposta[1] != 200:
		return {}
	return _ler_manifesto((resposta[3] as PackedByteArray).get_string_from_utf8())


## Devolve o manifesto só se todos os campos tiverem o formato esperado.
func _ler_manifesto(texto: String) -> Dictionary:
	var dados: Variant = JSON.parse_string(texto) if texto != "" else null
	if not dados is Dictionary:
		return {}
	var numero := RegEx.create_from_string("^\\d+\\.\\d+\\.\\d+$")
	var resumo := RegEx.create_from_string("^[0-9a-f]{64}$")
	var limpo := {"versao": str(dados.get("versao", "")), "pecas": {}}
	if numero.search(limpo.versao) == null or not dados.get("pecas") is Dictionary:
		return {}
	for peca: String in PECAS:
		var p: Variant = dados.pecas.get(peca)
		if not p is Dictionary:
			return {}
		var ficha := {"versao": str(p.get("versao", "")), "sha256": str(p.get("sha256", "")), "tamanho": int(p.get("tamanho", 0)), "baixar": int(p.get("baixar", 0))}
		if numero.search(ficha.versao) == null or resumo.search(ficha.sha256) == null or ficha.tamanho <= 0 or ficha.tamanho > TAMANHO_MAXIMO or ficha.baixar <= 0 or ficha.baixar > TAMANHO_MAXIMO:
			return {}
		limpo.pecas[peca] = ficha
	return limpo


func _guardar(manifesto: Dictionary) -> void:
	var arquivo := FileAccess.open(MANIFESTO_LOCAL, FileAccess.WRITE)
	if arquivo:
		arquivo.store_string(JSON.stringify(manifesto))


## Os nomes finais fazem a Godot achar o código sozinha ao lado do executável.
func _destino(peca: String) -> String:
	match peca:
		"motor": return PASTA + ("EloDasAlmas.exe" if OS.get_name() == "Windows" else "EloDasAlmas")
		"codigo": return PASTA + "EloDasAlmas.pck"
		_: return PASTA + "arte.pck"


func _tem(manifesto: Dictionary, peca: String) -> bool:
	var caminho := _destino(peca)
	return FileAccess.file_exists(caminho) and FileAccess.get_sha256(caminho) == manifesto.pecas[peca].sha256


func _completo(manifesto: Dictionary) -> bool:
	return not manifesto.is_empty() and PECAS.all(func(p: String) -> bool: return FileAccess.file_exists(_destino(p)))


# --- Download -------------------------------------------------------------------------

## Baixa tudo antes de trocar qualquer arquivo. Devolve "" se deu certo.
func _atualizar(manifesto: Dictionary, faltam: Array[String]) -> String:
	_total = 0
	_feito = 0
	for peca in faltam:
		_total += int(manifesto.pecas[peca].baixar)
	_texto.text = "Baixando a versão %s" % manifesto.versao
	for peca in faltam:
		var erro := await _baixar(peca, manifesto.pecas[peca])
		if erro != "":
			return erro
		_feito += int(manifesto.pecas[peca].baixar)
	_texto.text = "Instalando..."
	_detalhe.text = ""
	await get_tree().process_frame
	for peca in faltam:
		if DirAccess.rename_absolute(_destino(peca) + ".novo", _destino(peca)) != OK:
			return "Não consegui trocar os arquivos. Feche o jogo, se estiver aberto, e tente de novo."
	if OS.get_name() != "Windows":
		FileAccess.set_unix_permissions(_destino("motor"), 0x1ED) # 0755
	return ""


func _baixar(peca: String, ficha: Dictionary) -> String:
	var comprimido := _destino(peca) + ".gz"
	_pedido.download_file = comprimido
	_pedido.body_size_limit = int(ficha.baixar) + 1
	_pedido.timeout = 0.0
	if _pedido.request(_base + "download/v%s/%s.gz" % [ficha.versao, peca]) != OK:
		return "Não consegui começar o download."
	_baixando = true
	var resposta: Array = await _pedido.request_completed
	_baixando = false
	if resposta[0] != HTTPRequest.RESULT_SUCCESS or resposta[1] != 200:
		DirAccess.remove_absolute(comprimido)
		return "O download parou no meio. Confira a internet e tente de novo."
	var novo := _destino(peca) + ".novo"
	var abriu := await _descomprimir(comprimido, novo, int(ficha.tamanho))
	DirAccess.remove_absolute(comprimido)
	if not abriu or FileAccess.get_sha256(novo) != ficha.sha256:
		DirAccess.remove_absolute(novo)
		return "O arquivo baixado veio com defeito. Tente de novo."
	return ""


## Descomprime em blocos, para não ocupar a memória com o arquivo inteiro.
func _descomprimir(origem: String, destino: String, tamanho: int) -> bool:
	var entrada := FileAccess.open(origem, FileAccess.READ)
	var saida := FileAccess.open(destino, FileAccess.WRITE)
	if entrada == null or saida == null:
		return false
	var fluxo := StreamPeerGZIP.new()
	fluxo.start_decompression(false, BLOCO * 4)
	var escrito := 0
	while entrada.get_position() < entrada.get_length():
		var bloco := entrada.get_buffer(BLOCO / 4)
		var enviado := 0
		while enviado < bloco.size():
			var r := fluxo.put_partial_data(bloco.slice(enviado))
			if r[0] != OK:
				return false
			enviado += int(r[1])
			var pronto := fluxo.get_available_bytes()
			if pronto > 0:
				saida.store_buffer(fluxo.get_data(pronto)[1])
				escrito += pronto
			elif int(r[1]) == 0:
				return false
			if escrito > tamanho:
				return false
		_barra.value = float(entrada.get_position()) / entrada.get_length()
		_detalhe.text = "Preparando arquivos"
		await get_tree().process_frame
	saida.flush()
	return escrito == tamanho


# --- Abrir o jogo -----------------------------------------------------------------------

func _abrir(mensagem: String) -> void:
	_texto.text = mensagem
	_detalhe.text = "Abrindo o jogo..."
	_barra.value = 1.0
	await get_tree().create_timer(0.9).timeout
	var processo := OS.create_process(ProjectSettings.globalize_path(_destino("motor")), [])
	if processo > 0:
		get_tree().quit()
	else:
		_falhar("Não consegui abrir o jogo. O antivírus pode ter bloqueado o arquivo.")


func _falhar(mensagem: String, pode_jogar := false) -> void:
	_texto.text = mensagem
	_detalhe.text = ""
	_limpar_botoes()
	_botao("Tentar de novo", _iniciar)
	if pode_jogar:
		_botao("Jogar a versão instalada", func() -> void: _abrir("Abrindo a versão instalada."))
	_botao("Sair", func() -> void: get_tree().quit())


# --- Tela ---------------------------------------------------------------------------------

func _montar_tela() -> void:
	var painel := PanelContainer.new()
	painel.add_theme_stylebox_override("panel", _moldura("painel", 72, 56, 44))
	add_child(painel)
	painel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var coluna := VBoxContainer.new()
	coluna.alignment = BoxContainer.ALIGNMENT_CENTER
	coluna.add_theme_constant_override("separation", 14)
	painel.add_child(coluna)
	var nome := _rotulo("Elo das Almas", 52, Color("ffdf9c"))
	nome.add_theme_font_override("font", load("res://ui/Cinzel-Bold.woff2"))
	coluna.add_child(nome)
	var risco := TextureRect.new()
	risco.texture = load("res://ui/divisoria.png")
	risco.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coluna.add_child(risco)
	_texto = _rotulo("", 23, Color("f6e9d2"))
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(_texto)
	_barra = ProgressBar.new()
	_barra.max_value = 1.0
	_barra.step = 0.0001
	_barra.show_percentage = false
	_barra.custom_minimum_size.y = 34
	_barra.add_theme_stylebox_override("background", _moldura("barra", 11, 7, 7))
	var cheio := _moldura("barra_cheia", 3, 0, 0)
	cheio.modulate_color = Color(1.5, 0.95, 0.35)
	cheio.expand_margin_left = -7
	cheio.expand_margin_right = -7
	cheio.expand_margin_top = -7
	cheio.expand_margin_bottom = -7
	_barra.add_theme_stylebox_override("fill", cheio)
	coluna.add_child(_barra)
	_detalhe = _rotulo("", 18, Color("c9b192"))
	coluna.add_child(_detalhe)
	_botoes = HBoxContainer.new()
	_botoes.alignment = BoxContainer.ALIGNMENT_CENTER
	_botoes.add_theme_constant_override("separation", 14)
	coluna.add_child(_botoes)


func _rotulo(conteudo: String, tamanho: int, cor: Color) -> Label:
	var l := Label.new()
	l.text = conteudo
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", load("res://ui/AlegreyaSans-Medium.woff2"))
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	return l


func _moldura(nome: String, corte: float, margem_x: float, margem_y: float) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = load("res://ui/%s.png" % nome)
	s.set_texture_margin_all(corte)
	s.content_margin_left = margem_x
	s.content_margin_right = margem_x
	s.content_margin_top = margem_y
	s.content_margin_bottom = margem_y
	return s


func _botao(conteudo: String, acao: Callable) -> void:
	var b := Button.new()
	b.text = conteudo
	b.add_theme_font_override("font", load("res://ui/AlegreyaSans-Bold.woff2"))
	b.add_theme_font_size_override("font_size", 20)
	for estado: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(estado, Color("3a2110"))
	b.add_theme_stylebox_override("normal", _moldura("botao", 20, 26, 12))
	b.add_theme_stylebox_override("hover", _moldura("botao_foco", 20, 26, 12))
	b.add_theme_stylebox_override("pressed", _moldura("botao", 20, 26, 12))
	b.pressed.connect(acao)
	_botoes.add_child(b)


func _limpar_botoes() -> void:
	for b in _botoes.get_children():
		b.queue_free()
