extends Node
## Estado global da partida: progresso, atributos, almas, missões e gravação.

signal status_mudou
signal subiu_de_nivel(nivel: int)
signal missao_mudou
signal almas_mudaram
signal aviso(titulo: String, texto: String)

const ARQUIVO := "user://jornada_v2.json"
const OPCOES := "user://opcoes.cfg"
const QUALIDADES := ["alta", "média", "baixa"]
const PONTOS_POR_NIVEL := 3
const ATRIBUTO_INICIAL := 5
const VAGAS_BASE := 2
const VAGAS_MAX := 4
const LIMITE_ELO := 6 ## quantos níveis acima do seu uma alma ainda pode ser presa
const POCOES_MAX := 4
const NOMES_ATRIBUTOS := {
	"forca": "Força", "vitalidade": "Vitalidade", "agilidade": "Agilidade", "espirito": "Espírito",
}

var nivel := 0
var xp := 0
var pontos := 0
var atributos := {}
var almas: Array[String] = []
var alma_ativa := 0
var missao := 0
var contagem := 0
var chefes_mortos: Array[String] = []
var tem_lamina := false
var pocoes := POCOES_MAX
var fogueira := 0
var morte_definitiva := false
var destino_aldric := ""

## 0 = alta, 1 = média, 2 = baixa. Vale para a máquina, não para a jornada.
var qualidade := 0

## Referências da cena atual, preenchidas por principal.gd.
var mundo: Mundo
var jogador: Jogador
## Verdadeiro durante diálogos, menus e cenas: ninguém anda nem ataca.
var bloqueado := true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_registrar_controles()
	var opcoes := ConfigFile.new()
	if opcoes.load(OPCOES) == OK:
		qualidade = clampi(int(opcoes.get_value("video", "qualidade", 0)), 0, QUALIDADES.size() - 1)
	reiniciar()


func reiniciar() -> void:
	nivel = 0
	xp = 0
	pontos = 0
	atributos = {}
	for chave: String in NOMES_ATRIBUTOS:
		atributos[chave] = ATRIBUTO_INICIAL
	almas = []
	alma_ativa = 0
	missao = 0
	contagem = 0
	chefes_mortos = []
	tem_lamina = false
	pocoes = POCOES_MAX
	fogueira = 0
	morte_definitiva = false
	destino_aldric = ""


func trocar_qualidade() -> void:
	qualidade = (qualidade + 1) % QUALIDADES.size()
	var opcoes := ConfigFile.new()
	opcoes.set_value("video", "qualidade", qualidade)
	opcoes.save(OPCOES)
	if is_instance_valid(mundo):
		mundo.aplicar_qualidade()


# --- Atributos derivados -----------------------------------------------------

func vida_maxima() -> int:
	return 60 + int(atributos.vitalidade) * 8 + nivel * 6


func dano_base() -> float:
	return 6.0 + float(atributos.forca) * 1.6 + nivel * 1.5 + (18.0 if tem_lamina else 0.0)


func folego_maximo() -> float:
	return 80.0 + float(atributos.agilidade) * 4.0


func mana_maxima() -> float:
	return 40.0 + float(atributos.espirito) * 6.0


func velocidade() -> float:
	return 5.4 + minf(float(atributos.agilidade) * 0.05, 1.6)


func chance_critico() -> float:
	return minf(0.05 + float(atributos.agilidade) * 0.008, 0.45)


func vagas_de_alma() -> int:
	@warning_ignore("integer_division")
	return mini(VAGAS_BASE + int(atributos.espirito) / 10, VAGAS_MAX)


func xp_para_subir() -> int:
	return 25 + 20 * nivel


# --- Progresso ---------------------------------------------------------------

func ganhar_xp(nivel_inimigo: int, chefe: bool) -> int:
	var diferenca := nivel_inimigo - nivel
	var fator := 1.0 + 0.2 * diferenca if diferenca > 0 else maxf(0.2, 1.0 + 0.15 * diferenca)
	var ganho := int(nivel_inimigo * 12 * fator * (3.0 if chefe else 1.0))
	xp += ganho
	while xp >= xp_para_subir():
		xp -= xp_para_subir()
		nivel += 1
		pontos += PONTOS_POR_NIVEL
		subiu_de_nivel.emit(nivel)
	status_mudou.emit()
	return ganho


func gastar_ponto(atributo: String) -> void:
	if pontos <= 0 or not atributos.has(atributo):
		return
	pontos -= 1
	atributos[atributo] += 1
	status_mudou.emit()
	almas_mudaram.emit()


## Tenta prender a alma. Se não houver vaga, a mais antiga é libertada.
func prender_alma(tipo: String) -> bool:
	if int(Criaturas.DADOS[tipo].nivel) > nivel + LIMITE_ELO:
		aviso.emit("A alma resistiu", "Ela está mais de %d níveis acima de você" % LIMITE_ELO)
		return false
	if almas.size() >= vagas_de_alma():
		almas.pop_front()
	almas.append(tipo)
	alma_ativa = almas.size() - 1
	almas_mudaram.emit()
	avancar_se("alma")
	return true


func trocar_alma() -> void:
	if almas.size() > 1:
		alma_ativa = (alma_ativa + 1) % almas.size()
		almas_mudaram.emit()


# --- Missões -----------------------------------------------------------------

func missao_atual() -> Dictionary:
	return Missoes.LISTA[mini(missao, Missoes.LISTA.size() - 1)]


## Conta um acontecimento e avança a missão quando ele completa o objetivo.
func avancar_se(evento: String) -> void:
	var atual := missao_atual()
	if atual.evento != evento:
		return
	contagem += 1
	if contagem >= int(atual.total):
		missao += 1
		contagem = 0
		Audio.tocar("missao")
	missao_mudou.emit()


# --- Gravação ----------------------------------------------------------------

func existe_gravacao() -> bool:
	return FileAccess.file_exists(ARQUIVO)


func gravar() -> void:
	var arquivo := FileAccess.open(ARQUIVO, FileAccess.WRITE)
	if arquivo == null:
		push_warning("Não foi possível gravar: %s" % error_string(FileAccess.get_open_error()))
		aviso.emit("Falha ao gravar", "Verifique o espaço em disco")
		return
	arquivo.store_string(JSON.stringify({
		"nivel": nivel, "xp": xp, "pontos": pontos, "atributos": atributos, "almas": almas,
		"missao": missao, "contagem": contagem, "chefes_mortos": chefes_mortos,
		"tem_lamina": tem_lamina, "fogueira": fogueira, "morte_definitiva": morte_definitiva,
		"destino_aldric": destino_aldric,
	}))


func carregar() -> bool:
	if not existe_gravacao():
		return false
	var dados: Variant = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO))
	if not dados is Dictionary:
		return false
	var d: Dictionary = dados
	reiniciar()
	nivel = clampi(int(d.get("nivel", 0)), 0, 999)
	xp = maxi(int(d.get("xp", 0)), 0)
	pontos = maxi(int(d.get("pontos", 0)), 0)
	var lidos: Variant = d.get("atributos")
	if lidos is Dictionary:
		for chave: String in atributos:
			atributos[chave] = maxi(int(lidos.get(chave, ATRIBUTO_INICIAL)), 1)
	for tipo: Variant in d.get("almas", []):
		if Criaturas.DADOS.has(tipo) and almas.size() < vagas_de_alma():
			almas.append(str(tipo))
	for tipo: Variant in d.get("chefes_mortos", []):
		chefes_mortos.append(str(tipo))
	missao = clampi(int(d.get("missao", 0)), 0, Missoes.LISTA.size() - 1)
	contagem = maxi(int(d.get("contagem", 0)), 0)
	tem_lamina = bool(d.get("tem_lamina", false))
	fogueira = clampi(int(d.get("fogueira", 0)), 0, Regioes.FOGUEIRAS.size() - 1)
	morte_definitiva = bool(d.get("morte_definitiva", false))
	destino_aldric = str(d.get("destino_aldric", ""))
	return true


func apagar_gravacao() -> void:
	if existe_gravacao():
		DirAccess.remove_absolute(ARQUIVO)


# --- Controles ---------------------------------------------------------------

func _registrar_controles() -> void:
	var teclas := {
		"frente": KEY_W, "tras": KEY_S, "esquerda": KEY_A, "direita": KEY_D,
		"correr": KEY_SHIFT, "esquivar": KEY_SPACE, "interagir": KEY_E, "habilidade": KEY_Q,
		"trocar_alma": KEY_R, "pocao": KEY_F, "travar": KEY_T, "painel": KEY_TAB, "mapa": KEY_M, "pausar": KEY_ESCAPE,
	}
	var botoes := {
		"esquivar": JOY_BUTTON_B, "interagir": JOY_BUTTON_A, "habilidade": JOY_BUTTON_Y,
		"trocar_alma": JOY_BUTTON_DPAD_RIGHT, "pocao": JOY_BUTTON_X, "travar": JOY_BUTTON_RIGHT_STICK,
		"painel": JOY_BUTTON_BACK, "pausar": JOY_BUTTON_START, "mapa": JOY_BUTTON_DPAD_UP, "correr": JOY_BUTTON_LEFT_STICK,
		"atacar": JOY_BUTTON_RIGHT_SHOULDER, "ataque_pesado": JOY_BUTTON_LEFT_SHOULDER,
	}
	var eixos := {
		"frente": [JOY_AXIS_LEFT_Y, -1.0], "tras": [JOY_AXIS_LEFT_Y, 1.0],
		"esquerda": [JOY_AXIS_LEFT_X, -1.0], "direita": [JOY_AXIS_LEFT_X, 1.0],
		"olhar_cima": [JOY_AXIS_RIGHT_Y, -1.0], "olhar_baixo": [JOY_AXIS_RIGHT_Y, 1.0],
		"olhar_esquerda": [JOY_AXIS_RIGHT_X, -1.0], "olhar_direita": [JOY_AXIS_RIGHT_X, 1.0],
	}
	for acao: String in teclas:
		var evento := InputEventKey.new()
		evento.physical_keycode = teclas[acao]
		_ligar(acao, evento)
	for acao: String in {"atacar": 0, "ataque_pesado": 0}:
		var evento := InputEventMouseButton.new()
		evento.button_index = MOUSE_BUTTON_LEFT if acao == "atacar" else MOUSE_BUTTON_RIGHT
		_ligar(acao, evento)
	for acao: String in botoes:
		var evento := InputEventJoypadButton.new()
		evento.button_index = botoes[acao]
		_ligar(acao, evento)
	for acao: String in eixos:
		var evento := InputEventJoypadMotion.new()
		evento.axis = eixos[acao][0]
		evento.axis_value = eixos[acao][1]
		_ligar(acao, evento)


func _ligar(acao: String, evento: InputEvent) -> void:
	if not InputMap.has_action(acao):
		InputMap.add_action(acao, 0.25)
	InputMap.action_add_event(acao, evento)
