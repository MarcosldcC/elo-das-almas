extends Node
## Estado global da partida: progresso, atributos, almas, missões e gravação.

signal status_mudou
signal subiu_de_nivel(nivel: int)
signal missao_mudou
signal almas_mudaram
signal aviso(titulo: String, texto: String)

const ARQUIVO := "user://jornada_v2.json"
const PONTOS_POR_NIVEL := 3
const ATRIBUTO_INICIAL := 5
const VAGAS_BASE := 2
const VAGAS_MAX := 4
## Captura: [até quantos níveis acima do seu, chance por tentativa]. Além do último, é impossível.
const CHANCES := [[0, 0.85], [2, 0.6], [4, 0.35], [7, 0.12]]
const DANO_POR_AFIACAO := 3.0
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
var ouro := 0
var afiacao := 0
var baus: Array[int] = [] ## números dos lugares cujo baú já foi aberto
var descobertos: Array[int] = []

## Referências da cena atual, preenchidas por principal.gd.
var mundo: Mundo
var jogador: Jogador
## Verdadeiro durante diálogos, menus e cenas: ninguém anda nem ataca.
var bloqueado := true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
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
	ouro = 0
	afiacao = 0
	baus = []
	descobertos = []


# --- Atributos derivados -----------------------------------------------------

func vida_maxima() -> int:
	return 60 + int(atributos.vitalidade) * 8 + nivel * 6


func dano_base() -> float:
	return 6.0 + float(atributos.forca) * 1.6 + nivel * 1.5 + (18.0 if tem_lamina else 0.0) + afiacao * DANO_POR_AFIACAO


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


## Chance de prender uma alma deste nível em uma tentativa, de 0 a 1.
func chance_de_prender(nivel_da_alma: int) -> float:
	for faixa: Array in CHANCES:
		if nivel_da_alma - nivel <= int(faixa[0]):
			return faixa[1]
	return 0.0


func ha_vaga() -> bool:
	return almas.size() < vagas_de_alma()


## Guarda a alma. "sai" é a posição da que será libertada quando não há vaga.
func guardar_alma(tipo: String, sai := -1) -> void:
	if sai >= 0 and sai < almas.size():
		almas[sai] = tipo
		alma_ativa = sai
	else:
		almas.append(tipo)
		alma_ativa = almas.size() - 1
	almas_mudaram.emit()


func preco_de_afiar() -> int:
	return 60 + 60 * afiacao


## O cervo de Tomé acompanha Kaion depois da primeira conversa.
func tem_montaria() -> bool:
	return missao > 0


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
		"destino_aldric": destino_aldric, "ouro": ouro, "afiacao": afiacao, "baus": baus, "descobertos": descobertos,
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
	ouro = maxi(int(d.get("ouro", 0)), 0)
	afiacao = clampi(int(d.get("afiacao", 0)), 0, 99)
	for numero: Variant in d.get("baus", []):
		baus.append(int(numero))
	for numero: Variant in d.get("descobertos", []):
		descobertos.append(int(numero))
	return true


func apagar_gravacao() -> void:
	if existe_gravacao():
		DirAccess.remove_absolute(ARQUIVO)
