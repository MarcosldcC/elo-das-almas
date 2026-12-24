extends Node
## Estado global da partida: progresso, atributos, almas, missões e gravação.

signal status_mudou
signal subiu_de_nivel(nivel: int)
signal missao_mudou
signal almas_mudaram
signal equipamento_mudou
signal aviso(titulo: String, texto: String)

const ARQUIVO := "user://jornada_v2.json"
const PONTOS_POR_NIVEL := 3
const ATRIBUTO_INICIAL := 5
const VAGAS_BASE := 2
const VAGAS_MAX := 5
## Captura: [até quantos níveis acima do seu, chance por tentativa]. Além do último, é impossível.
const CHANCES := [[0, 0.85], [2, 0.6], [4, 0.35], [7, 0.12]]
const NIVEIS_PARA_EVOLUIR := [5, 15] ## níveis ganhos desde a captura para a segunda e a terceira forma
const NOMES_FORMAS := ["", "Desperto", "Ascenso"]
const POCOES_MAX := 4
const NOMES_ATRIBUTOS := {
	"forca": "Força", "vitalidade": "Vitalidade", "agilidade": "Agilidade", "espirito": "Espírito",
}

var nivel := 0
var xp := 0
var pontos := 0
var atributos := {}
## Almas presas: {t: tipo, n: nível, x: experiência, c: nível na captura}
var almas: Array[Dictionary] = []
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
var minerio := 0
var itens: Array[Dictionary] = []
var usando := {"arma": -1, "reserva": -1, "armadura": -1, "amuleto": -1} ## lugar -> id do item
var pontos_talento := 0
var talentos: Array[String] = []
var reino := 0
var etapas := {} ## reino -> passo da missão dele
var marcos_feitos: Array[int] = [] ## objetos já acionados na missão do reino atual
var selos: Array[int] = [] ## reinos cujo guardião caiu
var cama := {} ## último lugar onde dormiu: {reino, x, z}
var andar_abismo := 1 ## andar em que o abismo recomeça
var masmorras: Array[int] = [] ## reinos cuja dungeon foi vencida
var tutorial := 0
var tutorial_feitos := {} ## passos feitos fora de ordem
var retomar := "" ## "gravacao" ou "portal": entra direto no jogo depois de recarregar a cena
var hora := 9.0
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
	minerio = 0
	baus = []
	descobertos = []
	itens = []
	usando = {"arma": -1, "reserva": -1, "armadura": -1, "amuleto": -1}
	pontos_talento = 0
	talentos = []
	reino = 0
	etapas = {}
	marcos_feitos = []
	selos = []
	cama = {}
	andar_abismo = 1
	masmorras = []
	tutorial = 0
	hora = 9.0
	var inicial := Itens.criar("arma", "adagas", 1, 0, "Adagas gastas")
	guardar_item(inicial)
	usando.arma = inicial.id


## Troca de reino ou volta ao menu. Os testes põem aqui a própria forma de recarregar.
var ao_recarregar := Callable()


func recarregar() -> void:
	Engine.time_scale = 1.0
	if ao_recarregar.is_valid():
		ao_recarregar.call()
	else:
		get_tree().reload_current_scene()


# --- Atributos derivados -----------------------------------------------------

func vida_maxima() -> int:
	return int((60 + int(atributos.vitalidade) * 8 + nivel * 6 + bonus("vida")) * (1.15 if tem("colosso") else 1.0))


## Dano de um golpe comum, já com a arma em uso.
func dano_base() -> float:
	var arma := item_em("arma")
	var atributo: String = Armas.TIPOS[tipo_de_arma()].atributo
	var bruto := 6.0 + float(atributos[atributo]) * 1.6 + nivel * 1.5 + Itens.poder(arma)
	return bruto * (1.0 + bonus("dano") * 0.01) * (1.15 if tem("colosso") else 1.0)


## Fração do dano que passa pela armadura.
func dano_que_passa() -> float:
	return 100.0 / (100.0 + Itens.poder(item_em("armadura"))) * (0.9 if tem("pele_dura") else 1.0)


func folego_maximo() -> float:
	return 80.0 + float(atributos.agilidade) * 4.0 + bonus("folego") + (30.0 if tem("folego_longo") else 0.0)


func mana_maxima() -> float:
	return 40.0 + float(atributos.espirito) * 6.0 + bonus("mana")


func velocidade() -> float:
	var armadura := item_em("armadura")
	var passo: float = 1.0 if armadura.is_empty() else float(Itens.ARMADURAS[armadura.tipo].passo)
	return (5.4 + minf(float(atributos.agilidade) * 0.05, 1.6)) * passo * (1.08 if tem("pes_leves") else 1.0)


func chance_critico() -> float:
	return minf(0.05 + float(atributos.agilidade) * 0.006 + bonus("critico") * 0.01 + float(Armas.TIPOS[tipo_de_arma()].critico) + (0.08 if tem("olho_clinico") else 0.0), 0.7)


func vagas_de_alma() -> int:
	@warning_ignore("integer_division")
	return mini(VAGAS_BASE + int(atributos.espirito) / 10, VAGAS_MAX - 1) + (1 if tem("quinta_vaga") else 0)


func xp_para_subir() -> int:
	return 25 + 20 * nivel + int(nivel * nivel * 1.2)


# --- Talentos ----------------------------------------------------------------

func tem(talento: String) -> bool:
	return talento in talentos


func aprender(talento: String) -> bool:
	if pontos_talento <= 0 or not Talentos.pode(talento, talentos):
		return false
	pontos_talento -= 1
	talentos.append(talento)
	status_mudou.emit()
	almas_mudaram.emit()
	return true


# --- Equipamento ---------------------------------------------------------------

func item_por_id(id: int) -> Dictionary:
	for item in itens:
		if item.id == id:
			return item
	return {}


func item_em(lugar: String) -> Dictionary:
	return item_por_id(int(usando.get(lugar, -1)))


func tipo_de_arma() -> String:
	return item_em("arma").get("tipo", "adagas")


## Soma de um bônus em tudo que está vestido.
func bonus(chave: String) -> float:
	var soma := 0.0
	for lugar: String in ["arma", "armadura", "amuleto"]:
		soma += float((item_em(lugar).get("bonus", {}) as Dictionary).get(chave, 0.0))
	return soma


## Devolve false quando a bolsa está cheia.
func guardar_item(item: Dictionary) -> bool:
	if itens.size() >= Itens.LIMITE_BOLSA:
		return false
	itens.append(item)
	equipamento_mudou.emit()
	return true


func equipar(item: Dictionary, lugar := "") -> void:
	if lugar == "":
		lugar = item.lugar
	for outro: String in usando:
		if usando[outro] == item.id:
			usando[outro] = usando[lugar]
	usando[lugar] = item.id
	equipamento_mudou.emit()
	status_mudou.emit()


func em_uso(item: Dictionary) -> bool:
	return item.id in usando.values()


func trocar_de_arma() -> bool:
	if item_em("reserva").is_empty():
		return false
	var atual: int = usando.arma
	usando.arma = usando.reserva
	usando.reserva = atual
	equipamento_mudou.emit()
	return true


func vender(item: Dictionary) -> void:
	if em_uso(item):
		return
	itens.erase(item)
	ouro += Itens.venda(item)
	equipamento_mudou.emit()


func melhorar(item: Dictionary) -> bool:
	var custo := Itens.custo_de_melhorar(item)
	if item.melhoria >= Itens.MELHORIA_MAXIMA or ouro < custo[0] or minerio < custo[1] or item.lugar == "amuleto":
		return false
	ouro -= custo[0]
	minerio -= custo[1]
	item.melhoria += 1
	equipamento_mudou.emit()
	status_mudou.emit()
	return true


# --- Progresso ---------------------------------------------------------------

func ganhar_xp(nivel_inimigo: int, chefe: bool) -> int:
	var diferenca := nivel_inimigo - nivel
	var fator := 1.0 + 0.2 * diferenca if diferenca > 0 else maxf(0.2, 1.0 + 0.15 * diferenca)
	var ganho := int(nivel_inimigo * 12 * fator * (3.0 if chefe else 1.0) * (1.0 + bonus("xp") * 0.01))
	xp += ganho
	while xp >= xp_para_subir():
		xp -= xp_para_subir()
		nivel += 1
		pontos += PONTOS_POR_NIVEL
		pontos_talento += 1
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
			return minf(float(faixa[1]) + (0.1 if tem("voz_mansa") else 0.0), 0.95)
	return 0.0


func ha_vaga() -> bool:
	return almas.size() < vagas_de_alma()


## Guarda a alma. "sai" é a posição da que será libertada quando não há vaga.
func guardar_alma(tipo: String, sai := -1, nivel_dela := 0) -> void:
	var n := nivel_dela if nivel_dela > 0 else int(Criaturas.DADOS[tipo].nivel)
	var alma := {"t": tipo, "n": n, "x": 0, "c": n}
	if sai >= 0 and sai < almas.size():
		almas[sai] = alma
		alma_ativa = sai
	else:
		almas.append(alma)
		alma_ativa = almas.size() - 1
	almas_mudaram.emit()


static func forma_da_alma(alma: Dictionary) -> int:
	var ganhos := int(alma.n) - int(alma.c)
	return 2 if ganhos >= NIVEIS_PARA_EVOLUIR[1] else (1 if ganhos >= NIVEIS_PARA_EVOLUIR[0] else 0)


static func nome_da_alma(alma: Dictionary) -> String:
	return ("%s %s" % [Criaturas.DADOS[alma.t].nome, NOMES_FORMAS[forma_da_alma(alma)]]).strip_edges()


func xp_da_alma(alma: Dictionary) -> int:
	return 20 + int(alma.n) * 14


## Todas as almas presas aprendem com a luta; a ativa aprende o dobro.
func treinar_almas(nivel_inimigo: int, chefe: bool) -> void:
	var mudou := false
	for i in almas.size():
		var alma := almas[i]
		if int(alma.n) >= nivel + 3:
			continue
		alma.x += int(nivel_inimigo * 6 * (3.0 if chefe else 1.0) * (2.0 if i == alma_ativa else 1.0) * (2.0 if tem("comunhao") else 1.0))
		while alma.x >= xp_da_alma(alma) and int(alma.n) < nivel + 3:
			alma.x -= xp_da_alma(alma)
			var antes := forma_da_alma(alma)
			alma.n += 1
			mudou = true
			if forma_da_alma(alma) > antes:
				aviso.emit("Alma evoluiu", nome_da_alma(alma))
				Audio.tocar("nivel")
	if mudou:
		almas_mudaram.emit()


## O cervo de Tomé acompanha Kaion depois da primeira conversa.
func tem_montaria() -> bool:
	return missao > 0


func trocar_alma() -> void:
	if almas.size() > 1:
		alma_ativa = (alma_ativa + 1) % almas.size()
		almas_mudaram.emit()


# --- Missões -----------------------------------------------------------------

func missao_atual() -> Dictionary:
	if reino > 0:
		return Reinos.missao(reino, int(etapas.get(reino, 0)))
	return Missoes.LISTA[mini(missao, Missoes.LISTA.size() - 1)]


## Conta um acontecimento e avança a missão quando ele completa o objetivo.
func avancar_se(evento: String) -> void:
	var atual := missao_atual()
	if atual.evento != evento or evento == "":
		return
	contagem += 1
	if contagem >= int(atual.total):
		if reino > 0:
			etapas[reino] = int(etapas.get(reino, 0)) + 1
		else:
			missao += 1
		contagem = 0
		Audio.tocar("missao")
	missao_mudou.emit()


## Guardião de um reino caiu. Com os sete selos, o fundo do abismo se abre.
func ganhar_selo(qual: int) -> void:
	if qual in selos:
		return
	selos.append(qual)
	if missao == Missoes.MISSAO_SELOS and selos.size() >= Reinos.QUANTOS:
		missao += 1
		contagem = 0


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
		"versao": 3, "nivel": nivel, "xp": xp, "pontos": pontos, "atributos": atributos, "almas": almas,
		"missao": missao, "contagem": contagem, "chefes_mortos": chefes_mortos,
		"tem_lamina": tem_lamina, "fogueira": fogueira, "morte_definitiva": morte_definitiva,
		"destino_aldric": destino_aldric, "ouro": ouro, "baus": baus, "descobertos": descobertos,
		"minerio": minerio, "itens": itens, "usando": usando, "pontos_talento": pontos_talento, "talentos": talentos, "reino": reino, "etapas": etapas, "selos": selos, "marcos_feitos": marcos_feitos,
		"cama": cama, "andar_abismo": andar_abismo, "masmorras": masmorras, "tutorial": tutorial, "hora": hora,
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
	_ler_progresso(d)
	for lida: Variant in d.get("almas", []):
		var alma := _ler_alma(lida)
		if not alma.is_empty() and ha_vaga():
			almas.append(alma)
	for tipo: Variant in d.get("chefes_mortos", []):
		chefes_mortos.append(str(tipo))
	missao = clampi(int(d.get("missao", 0)), 0, Missoes.LISTA.size() - 1)
	if missao == Missoes.MISSAO_SELOS and selos.size() >= Reinos.QUANTOS:
		missao += 1
	contagem = maxi(int(d.get("contagem", 0)), 0)
	tem_lamina = bool(d.get("tem_lamina", false))
	fogueira = maxi(int(d.get("fogueira", 0)), 0)
	morte_definitiva = bool(d.get("morte_definitiva", false))
	destino_aldric = str(d.get("destino_aldric", ""))
	ouro = maxi(int(d.get("ouro", 0)), 0)
	for numero: Variant in d.get("baus", []):
		baus.append(int(numero))
	for numero: Variant in d.get("descobertos", []):
		descobertos.append(int(numero))
	return true


func _ler_progresso(d: Dictionary) -> void:
	talentos = []
	for t: Variant in d.get("talentos", []):
		if Talentos.DADOS.has(t):
			talentos.append(str(t))
	reino = clampi(int(d.get("reino", 0)), 0, Reinos.QUANTOS)
	for chave: Variant in d.get("etapas", {}):
		etapas[int(chave)] = int(d.etapas[chave])
	for qual: Variant in d.get("selos", []):
		selos.append(int(qual))
	for qual: Variant in d.get("marcos_feitos", []):
		marcos_feitos.append(int(qual))
	for qual: Variant in d.get("masmorras", []):
		masmorras.append(int(qual))
	var onde: Variant = d.get("cama", {})
	if onde is Dictionary and (onde as Dictionary).has_all(["reino", "x", "z"]):
		cama = {"reino": int(onde.reino), "x": float(onde.x), "z": float(onde.z)}
	andar_abismo = maxi(int(d.get("andar_abismo", 1)), 1)
	minerio = maxi(int(d.get("minerio", 0)), 0)
	hora = fposmod(float(d.get("hora", 9.0)), 24.0)
	if int(d.get("versao", 2)) < 3:
		_trazer_da_versao_antiga(d)
		return
	pontos_talento = maxi(int(d.get("pontos_talento", 0)), 0)
	tutorial = int(d.get("tutorial", 0))
	itens = []
	for bruto: Variant in d.get("itens", []):
		var item := Itens.validar(bruto)
		if not item.is_empty() and itens.size() < Itens.LIMITE_BOLSA:
			itens.append(item)
	var vestido: Variant = d.get("usando", {})
	if vestido is Dictionary:
		for lugar: String in usando:
			var id := int(vestido.get(lugar, -1))
			usando[lugar] = id if not item_por_id(id).is_empty() else -1
	if item_em("arma").is_empty():
		var reserva := Itens.criar("arma", "adagas", 1, 0, "Adagas gastas")
		itens.append(reserva)
		usando.arma = reserva.id


## Jornadas da 0.4 para trás: devolve em itens e pontos o que já tinha sido conquistado.
func _trazer_da_versao_antiga(d: Dictionary) -> void:
	pontos_talento = nivel
	tutorial = 99
	minerio = int(d.get("afiacao", 0)) * 2
	var arma := Itens.criar("arma", "espada", maxi(nivel, 1), 1)
	arma.melhoria = clampi(int(d.get("afiacao", 0)), 0, Itens.MELHORIA_MAXIMA)
	guardar_item(arma)
	usando.arma = arma.id
	if bool(d.get("tem_lamina", false)):
		usando.reserva = arma.id
		usando.arma = dar_lamina().id


func dar_lamina() -> Dictionary:
	var lamina := Itens.criar("arma", "espada", 14, 4, "Lâmina do Crepúsculo")
	guardar_item(lamina)
	return lamina


func _ler_alma(lida: Variant) -> Dictionary:
	if lida is String and Criaturas.DADOS.has(lida):
		var n := int(Criaturas.DADOS[lida].nivel)
		return {"t": lida, "n": n, "x": 0, "c": n}
	if lida is Dictionary and Criaturas.DADOS.has(lida.get("t")):
		var n := clampi(int(lida.get("n", 1)), 1, 999)
		return {"t": str(lida.t), "n": n, "x": maxi(int(lida.get("x", 0)), 0), "c": clampi(int(lida.get("c", n)), 1, n)}
	return {}


func apagar_gravacao() -> void:
	if existe_gravacao():
		DirAccess.remove_absolute(ARQUIVO)
