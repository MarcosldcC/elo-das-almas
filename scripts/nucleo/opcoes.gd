extends Node
## Preferências da máquina: vídeo, som, texto, controles e dificuldade. Vale na hora e fica gravado.

signal mudou
signal teclas_mudaram

const ARQUIVO := "user://opcoes.cfg"
const FORMATO := 2 ## sobe quando a sugestão automática de qualidade precisa ser refeita
const QUALIDADES := ["alta", "média", "baixa"]
const JANELAS := ["tela cheia", "janela"]
const TAMANHOS := [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440)]
const LIMITES := [30, 60, 75, 120, 144, 0]
const NITIDEZ := [0.0, 1.0, 0.85, 0.75, 0.6, 0.5] ## 0 = automática
const NITIDEZ_MINIMA := 0.5
const DIFICULDADES := ["fácil", "normal", "difícil"]
const DANO_INIMIGO := [0.6, 1.0, 1.45]
const VIDA_INIMIGO := [0.8, 1.0, 1.3]
const ACOES := [["frente", "Andar para a frente"], ["tras", "Andar para trás"], ["esquerda", "Andar para a esquerda"], ["direita", "Andar para a direita"],
	["correr", "Correr"], ["esquivar", "Esquivar"], ["atacar", "Golpe"], ["ataque_pesado", "Golpe pesado"], ["interagir", "Interagir"], ["habilidade", "Poder da alma"],
	["trocar_alma", "Trocar alma"], ["pocao", "Poção"], ["travar", "Travar mira"], ["bloquear", "Bloquear e aparar"], ["tecnica", "Técnica da arma"], ["trocar_arma", "Trocar de arma"],
	["trilha", "Mostrar o caminho"], ["montar", "Montar"], ["painel", "Atributos"], ["mapa", "Mapa"]]
const PADRAO := {
	"frente": KEY_W, "tras": KEY_S, "esquerda": KEY_A, "direita": KEY_D, "correr": KEY_SHIFT, "esquivar": KEY_SPACE, "interagir": KEY_E,
	"habilidade": KEY_Q, "trocar_alma": KEY_R, "pocao": KEY_F, "travar": KEY_T, "montar": KEY_H, "bloquear": KEY_C, "tecnica": KEY_V, "trocar_arma": KEY_X, "trilha": KEY_G, "painel": KEY_TAB, "mapa": KEY_M, "pausar": KEY_ESCAPE,
	"atacar": -MOUSE_BUTTON_LEFT, "ataque_pesado": -MOUSE_BUTTON_RIGHT,
}
const BOTOES := {
	"esquivar": JOY_BUTTON_B, "interagir": JOY_BUTTON_A, "habilidade": JOY_BUTTON_Y, "trocar_alma": JOY_BUTTON_DPAD_RIGHT, "pocao": JOY_BUTTON_X,
	"travar": JOY_BUTTON_RIGHT_STICK, "painel": JOY_BUTTON_BACK, "pausar": JOY_BUTTON_START, "mapa": JOY_BUTTON_DPAD_UP, "correr": JOY_BUTTON_LEFT_STICK,
	"atacar": JOY_BUTTON_RIGHT_SHOULDER, "ataque_pesado": JOY_BUTTON_LEFT_SHOULDER, "montar": JOY_BUTTON_DPAD_DOWN, "trocar_arma": JOY_BUTTON_DPAD_LEFT,
}
const EIXOS := {
	"frente": [JOY_AXIS_LEFT_Y, -1.0], "tras": [JOY_AXIS_LEFT_Y, 1.0], "esquerda": [JOY_AXIS_LEFT_X, -1.0], "direita": [JOY_AXIS_LEFT_X, 1.0],
	"bloquear": [JOY_AXIS_TRIGGER_LEFT, 1.0], "tecnica": [JOY_AXIS_TRIGGER_RIGHT, 1.0],
	"olhar_cima": [JOY_AXIS_RIGHT_Y, -1.0], "olhar_baixo": [JOY_AXIS_RIGHT_Y, 1.0], "olhar_esquerda": [JOY_AXIS_RIGHT_X, -1.0], "olhar_direita": [JOY_AXIS_RIGHT_X, 1.0],
}
const NOMES_CURTOS := {"Space": "Espaço", "Escape": "Esc", "Left": "Seta esq.", "Right": "Seta dir.", "Up": "Seta cima", "Down": "Seta baixo", "Enter": "Enter", "CapsLock": "Caps", "Caps Lock": "Caps"}

## 0 = alta, 1 = média, 2 = baixa.
var qualidade := 1
var janela := 0
var tamanho := 2
var vsync := true
var limite_fps := 60
var nitidez := 0 ## posição em NITIDEZ
var campo_visao := 68.0
var mostrar_fps := false
var sensibilidade := 1.0
var inverter_y := false
var volume_geral := 1.0
var volume_musica := 0.8
var volume_efeitos := 1.0
var volume_vozes := 1.0
var voz_do_computador := true
var legendas := true
var tutorial_ligado := true
var escala_interface := 1.0
var escala_dialogo := 1.0
var dificuldade := 1
## ação -> tecla; número negativo é botão do mouse.
var teclas := {}

var _escala_3d := 1.0
var _medir := 0.0
var _alta_seguida := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for canal: String in ["Musica", "Efeitos", "Vozes"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, canal)
	_ler()
	_registrar_controles()
	aplicar()


func _process(delta: float) -> void:
	_medir += delta
	if _medir > 1.0:
		_medir = 0.0
		if NITIDEZ[nitidez] == 0.0:
			_regular_nitidez()


# --- Leitura e gravação -----------------------------------------------------------

func _campos() -> Array[String]:
	return ["qualidade", "janela", "tamanho", "vsync", "limite_fps", "nitidez", "campo_visao", "mostrar_fps", "sensibilidade", "inverter_y",
		"volume_geral", "volume_musica", "volume_efeitos", "volume_vozes", "voz_do_computador", "legendas", "tutorial_ligado", "escala_interface", "escala_dialogo", "dificuldade"]


func _ler() -> void:
	teclas = PADRAO.duplicate()
	var arquivo := ConfigFile.new()
	if arquivo.load(ARQUIVO) != OK or int(arquivo.get_value("geral", "formato", 0)) != FORMATO:
		qualidade = _sugerir_qualidade()
		return
	for campo in _campos():
		var lido: Variant = arquivo.get_value("geral", campo, get(campo))
		if typeof(lido) == typeof(get(campo)):
			set(campo, lido)
	qualidade = clampi(qualidade, 0, QUALIDADES.size() - 1)
	janela = clampi(janela, 0, JANELAS.size() - 1)
	tamanho = clampi(tamanho, 0, TAMANHOS.size() - 1)
	nitidez = clampi(nitidez, 0, NITIDEZ.size() - 1)
	dificuldade = clampi(dificuldade, 0, DIFICULDADES.size() - 1)
	limite_fps = limite_fps if limite_fps in LIMITES else 60
	campo_visao = clampf(campo_visao, 55.0, 100.0)
	sensibilidade = clampf(sensibilidade, 0.2, 3.0)
	escala_interface = clampf(escala_interface, 0.8, 1.2)
	escala_dialogo = clampf(escala_dialogo, 0.8, 1.5)
	for acao: String in PADRAO:
		var lida: Variant = arquivo.get_value("teclas", acao, PADRAO[acao])
		if lida is int and acao != "pausar":
			teclas[acao] = lida


func gravar() -> void:
	var arquivo := ConfigFile.new()
	arquivo.set_value("geral", "formato", FORMATO)
	for campo in _campos():
		arquivo.set_value("geral", campo, get(campo))
	for acao: String in teclas:
		arquivo.set_value("teclas", acao, teclas[acao])
	if arquivo.save(ARQUIVO) != OK:
		push_warning("Não foi possível gravar as opções")


func mudar(campo: String, valor: Variant) -> void:
	set(campo, valor)
	aplicar()
	gravar()


## Primeira abertura: placa forte começa na alta, integrada na baixa, o resto na média.
func _sugerir_qualidade() -> int:
	if RenderingServer.get_video_adapter_type() == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU:
		return 2
	var forte := RegEx.create_from_string("(RTX\\s*[2-9]0[6-9]0|RTX\\s*[3-9]0[5-9]0|RX\\s*[6-9][6-9]\\d0|RX\\s*90\\d0)")
	return 0 if forte.search(RenderingServer.get_video_adapter_name()) else 1


# --- Aplicação ------------------------------------------------------------------------

func aplicar() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(volume_geral))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Musica"), linear_to_db(volume_musica))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Efeitos"), linear_to_db(volume_efeitos))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Vozes"), linear_to_db(volume_vozes))
	Engine.max_fps = limite_fps
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
		_aplicar_janela()
	var tela := get_tree().root
	tela.content_scale_factor = escala_interface
	RenderingServer.viewport_set_measure_render_time(tela.get_viewport_rid(), true)
	if NITIDEZ[nitidez] > 0.0:
		_usar_escala(NITIDEZ[nitidez])
	else:
		_usar_escala([1.0, 0.9, 0.7][qualidade])
	tela.msaa_3d = [Viewport.MSAA_4X, Viewport.MSAA_2X, Viewport.MSAA_DISABLED][qualidade]
	tela.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if qualidade == 2 else Viewport.SCREEN_SPACE_AA_DISABLED
	RenderingServer.directional_shadow_atlas_set_size([4096, 2048, 2048][qualidade], true)
	RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_HARD][qualidade])
	mudou.emit()


func _aplicar_janela() -> void:
	if janela == 0:
		if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	var area := DisplayServer.screen_get_usable_rect()
	var pedido: Vector2i = TAMANHOS[tamanho].min(area.size)
	if DisplayServer.window_get_size() != pedido:
		DisplayServer.window_set_size(pedido)
		DisplayServer.window_set_position(area.position + (area.size - pedido) / 2)


## Resolução 3D automática: cede nitidez quando a placa não dá conta e devolve quando sobra.
func _regular_nitidez() -> void:
	if not is_instance_valid(Jogo.jogador) or DisplayServer.get_name() == "headless":
		return
	var gasto := RenderingServer.viewport_get_measured_render_time_gpu(get_tree().root.get_viewport_rid())
	var meta := 1000.0 / (limite_fps if limite_fps > 0 else 60)
	if gasto <= 0.0:
		return
	if gasto > meta * 0.92:
		_alta_seguida = 0
		_usar_escala(maxf(_escala_3d - (0.1 if gasto > meta * 1.2 else 0.05), NITIDEZ_MINIMA))
	elif gasto < meta * 0.68 and _escala_3d < 1.0:
		_alta_seguida += 1
		if _alta_seguida >= 4:
			_alta_seguida = 0
			_usar_escala(minf(_escala_3d + 0.05, 1.0))
	else:
		_alta_seguida = 0


func _usar_escala(escala: float) -> void:
	_escala_3d = escala
	var tela := get_tree().root
	tela.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if escala < 0.99 else Viewport.SCALING_3D_MODE_BILINEAR
	tela.scaling_3d_scale = escala


func escala_3d() -> float:
	return _escala_3d


# --- Controles --------------------------------------------------------------------------

func _registrar_controles() -> void:
	for acao: String in PADRAO.keys() + EIXOS.keys():
		if not InputMap.has_action(acao):
			InputMap.add_action(acao, 0.25)
	for acao: String in BOTOES:
		var evento := InputEventJoypadButton.new()
		evento.button_index = BOTOES[acao]
		InputMap.action_add_event(acao, evento)
	for acao: String in EIXOS:
		var evento := InputEventJoypadMotion.new()
		evento.axis = EIXOS[acao][0]
		evento.axis_value = EIXOS[acao][1]
		InputMap.action_add_event(acao, evento)
	for acao: String in teclas:
		_ligar(acao)


func _ligar(acao: String) -> void:
	for evento in InputMap.action_get_events(acao):
		if evento is InputEventKey or evento is InputEventMouseButton:
			InputMap.action_erase_event(acao, evento)
	var codigo: int = teclas[acao]
	if codigo > 0:
		var tecla := InputEventKey.new()
		tecla.physical_keycode = codigo as Key
		InputMap.action_add_event(acao, tecla)
	elif codigo < 0:
		var botao := InputEventMouseButton.new()
		botao.button_index = -codigo as MouseButton
		InputMap.action_add_event(acao, botao)


## Troca a tecla de uma ação. Se outra ação já a usava, as duas trocam entre si.
func trocar_tecla(acao: String, codigo: int) -> void:
	if codigo == KEY_ESCAPE or codigo == 0:
		return
	for outra: String in teclas:
		if outra != acao and teclas[outra] == codigo:
			teclas[outra] = teclas[acao]
			_ligar(outra)
	teclas[acao] = codigo
	_ligar(acao)
	gravar()
	teclas_mudaram.emit()


func teclas_de_fabrica() -> void:
	teclas = PADRAO.duplicate()
	for acao: String in teclas:
		_ligar(acao)
	gravar()
	teclas_mudaram.emit()


## Nome curto da tecla de uma ação, para as dicas na tela.
func nome_da_tecla(acao: String) -> String:
	var codigo: int = teclas.get(acao, 0)
	if codigo < 0:
		return {MOUSE_BUTTON_LEFT: "Clique", MOUSE_BUTTON_RIGHT: "Clique dir.", MOUSE_BUTTON_MIDDLE: "Roda"}.get(-codigo, "Mouse %d" % -codigo)
	var texto := OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(codigo as Key) if DisplayServer.get_name() != "headless" else codigo as Key)
	return NOMES_CURTOS.get(texto, texto)
