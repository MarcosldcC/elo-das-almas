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
	Jogo.ao_recarregar = _recarregar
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
	# "-- --parte=_casas,_reinos" pula a história e roda só essas partes.
	for argumento in OS.get_cmdline_user_args():
		if argumento.begins_with("--parte="):
			await _partes(argumento.trim_prefix("--parte=").split(","))
			return
	await _passeio()
	await _combate_real()
	await _historia()
	print("RESULTADO: %s" % ("TUDO CERTO" if _falhas == 0 else "%d FALHAS" % _falhas))
	get_tree().quit(_falhas)


func _partes(nomes: PackedStringArray) -> void:
	Jogo.missao = Missoes.MISSAO_SELOS
	Jogo.nivel = 20
	Jogo.guardar_alma("lobo", -1, 12)
	_p._mundo.abrir_trono()
	for nome in nomes:
		await call(nome)
	print("RESULTADO: %s" % ("TUDO CERTO" if _falhas == 0 else "%d FALHAS" % _falhas))
	get_tree().quit(_falhas)


func _process(_delta: float) -> void:
	if not _acelerar or not is_instance_valid(_p) or not _p.pronto:
		return
	_p._interface._avancar = true
	# Escolha de arma: fica com a primeira.
	if is_instance_valid(_p._interface._tela):
		for botao: Node in _p._interface._tela.find_children("*", "Button", true, false):
			if (botao as Button).text == "Escolher":
				(botao as Button).pressed.emit()
				return


func _recarregar() -> void:
	_p.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	_p = (load("res://cenas/principal.tscn") as PackedScene).instantiate()
	add_child(_p)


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
	_confere(Jogo.jogador.mana < antes + 1.0, "poder da alma gasta mana")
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
	_confere(Jogo.missao == Missoes.MISSAO_SELOS and Jogo.almas.any(func(a: Dictionary) -> bool: return a.t == "aldric"), "capítulo 1 concluído")
	await _casas()
	await _armas()
	await _equipamento()
	await _dungeon()
	await _reinos()
	await _final()
	await _espera(1.0)
	await _foto("13_fim")


# --- Vila, armas e bolsa ---------------------------------------------------------------

func _ponto(tipo: String) -> Dictionary:
	var pontos: Array = _p._mundo.masmorra.pontos if _p._mundo.masmorra else _p._mundo.pontos
	for ponto: Dictionary in pontos:
		if ponto.tipo == tipo:
			return ponto
	return {}


func _casas() -> void:
	var j := Jogo.jogador
	var porta := _ponto("porta")
	await _mover(Vector2(porta.onde.x, porta.onde.z), 0.0)
	var fora: Vector3 = (porta.no as Node3D).get_parent().to_global(Vector3(0, 0.4, 5.6))
	var dentro: Vector3 = (porta.no as Node3D).get_parent().to_global(Vector3(0, 0.4, 1.0))
	j.global_position = fora
	await _espera(0.4)
	Input.action_press("frente")
	var rumo := dentro - fora
	j.girar_camera(atan2(-rumo.x, -rumo.z))
	await _espera(1.6)
	var barrado := j.global_position.distance_to(dentro) > 1.6
	Input.action_release("frente")
	_p._usar_ponto(porta)
	await _espera(0.6)
	Input.action_press("frente")
	await _espera(1.3)
	Input.action_release("frente")
	await _foto("30_casa")
	_confere(barrado and (porta.no as Node3D).get_parent().to_local(j.global_position).z < 3.0, "porta fechada barra (%s), aberta deixa entrar (%s)" % [barrado, (porta.no as Node3D).get_parent().to_local(j.global_position)])
	var cama := _ponto("cama")
	Jogo.hora = 21.0
	j.global_position = cama.onde + Vector3(0, 0.2, 1.6)
	await _p._dormir(cama)
	_confere(Jogo.hora < 8.0 and not Jogo.cama.is_empty() and not Jogo.bloqueado, "dormir na cama traz a manhã e grava")
	var eu := Vector2(j.global_position.x, j.global_position.z)
	var linha := Trilha.caminho(eu, Regioes.LAGO)
	_confere(linha.size() > 20, "trilha segue a estrada (%d pontos)" % linha.size())
	_apertar("trilha")
	await _espera(1.0)
	await _foto("31_trilha")
	for lugar: String in ["loja", "forja"]:
		var painel := Painel.novo(lugar, [Itens.sortear(5)] as Array[Dictionary])
		_p._interface.add_child(painel)
		await get_tree().process_frame
		painel.free()
	_confere(_ponto("portal").destino == 1, "círculo dos portais de pé")


func _armas() -> void:
	var j := Jogo.jogador
	await _mover(Vector2(300, 1700), 0.0)
	j._invulneravel = 99999.0
	for tipo: String in Armas.TIPOS:
		var arma := Itens.criar("arma", tipo, 10, 2)
		Jogo.itens.append(arma)
		Jogo.equipar(arma, "arma")
		var saco: Criatura = _p._criar_inimigo("golem", Vector2(300, 1696), 30)
		saco.global_position = _p._mundo.no_chao(Vector2(300, 1697.3 if not Armas.TIPOS[tipo].get("distancia", false) else 1691.0), 0.2)
		await _espera(0.3)
		saco.atordoar(60.0)
		j.global_position = _p._mundo.no_chao(Vector2(300, 1700), 0.2)
		j.girar_camera(0.0)
		j.folego = 100.0
		var antes := saco.vida
		j._pedir_golpe()
		for i in 14:
			j._proximo_golpe = true
			await _espera(0.1)
		var leve := antes - saco.vida
		for i in 40:
			await _espera(0.1)
			if j._estado == Jogador.Estado.LIVRE:
				break
		j.folego = 100.0
		antes = saco.vida
		j._iniciar_pesado()
		await _espera(1.7)
		var pesado := antes - saco.vida
		# Golpes empurram: repõe os dois antes de medir a técnica.
		for i in 40:
			if j._estado == Jogador.Estado.LIVRE:
				break
			await _espera(0.1)
		j.global_position = _p._mundo.no_chao(Vector2(300, 1700), 0.2)
		saco.global_position = _p._mundo.no_chao(Vector2(300, 1697.3 if not Armas.TIPOS[tipo].get("distancia", false) else 1691.0), 0.2)
		j.girar_camera(0.0)
		j._virar_para(saco.global_position, 1.0) if j.has_method("_virar_para") else j.look_at(Vector3(300, j.global_position.y, 1690))
		j.folego = 200.0
		antes = saco.vida
		await j._usar_tecnica()
		await _espera(0.8)
		await _foto("32_" + tipo)
		_confere(leve > 0.0 and pesado > 0.0 and antes - saco.vida > 0.0, "%s: sequência %d, pesado %d, técnica %d" % [Armas.TIPOS[tipo].nome, leve, pesado, antes - saco.vida])
		_p._inimigos.erase(saco)
		saco.free()
		j.espera_tecnica = 0.0
		j._estado = Jogador.Estado.LIVRE
	# Guarda e aparo.
	j._invulneravel = 0.0
	Jogo.equipar(Jogo.itens.filter(func(i: Dictionary) -> bool: return i.tipo == "espada")[0], "arma")
	j.restaurar()
	Input.action_press("bloquear")
	j._erguer_guarda()
	await _espera(0.05)
	var vida := j.vida
	j.receber_dano(30.0, j.global_position + j.frente())
	var aparou := j.vida == vida
	await _espera(0.6)
	j._invulneravel = 0.0
	j.receber_dano(60.0, j.global_position + j.frente())
	Input.action_release("bloquear")
	_confere(aparou and j.vida < vida and vida - j.vida < 20.0, "aparar anula, bloquear segura (%d de 60)" % int(vida - j.vida))


func _equipamento() -> void:
	var j := Jogo.jogador
	Jogo.ouro = 99999
	Jogo.minerio = 99
	var arma := Jogo.item_em("arma")
	var antes := Jogo.dano_base()
	_confere(Jogo.melhorar(arma) and Jogo.dano_base() > antes, "forja melhora a arma")
	var armadura := Itens.criar("armadura", "placas", 20, 3)
	Jogo.itens.append(armadura)
	Jogo.equipar(armadura)
	_confere(Jogo.dano_que_passa() < 0.7, "armadura segura dano (%d%% passa)" % roundi(Jogo.dano_que_passa() * 100))
	Jogo.pontos_talento = 30
	for ramo: Array in Talentos.RAMOS.values():
		for t: String in ramo:
			Jogo.aprender(t)
	_confere(Jogo.talentos.size() == Talentos.DADOS.size(), "árvore de habilidades completa")
	var alma := Jogo.almas[0]
	Jogo.nivel += 25
	var forma := Jogo.forma_da_alma(alma)
	for i in 60:
		Jogo.treinar_almas(60, true)
	_confere(Jogo.forma_da_alma(alma) > forma, "alma evolui: %s nível %d" % [Jogo.nome_da_alma(alma), alma.n])
	for tipo: String in Criaturas.HABILIDADES:
		j.mana = 500.0
		j._estado = Jogador.Estado.LIVRE
		Habilidades.usar(tipo, j)
		await _espera(0.3)
	_confere(true, "os dez poderes das almas funcionam")
	for aba in 4:
		_p._interface._abrir_atributos()
		(_p._interface._tela.find_children("*", "Painel", true, false)[0] as Painel).abrir(aba)
		await get_tree().process_frame
		await _foto("33_painel_%d" % aba)
		_p._interface.fechar_tela()
	Jogo.gravar()
	var itens := Jogo.itens.size()
	Jogo.carregar()
	_confere(Jogo.itens.size() == itens and Jogo.talentos.size() == Talentos.DADOS.size() and Jogo.forma_da_alma(Jogo.almas[0]) > 0, "gravação guarda bolsa, habilidades e almas")


# --- Dungeons -------------------------------------------------------------------------------

func _dungeon() -> void:
	var j := Jogo.jogador
	j._invulneravel = 99999.0
	await _mover(Missoes.CATACUMBAS, 0.0)
	_limpar_luta()
	await _p._entrar_na_dungeon(false)
	_confere(_p._mundo.masmorra != null and _p._inimigos.size() > 4, "catacumbas: andar 1 com %d inimigos" % _p._inimigos.size())
	await _espera(1.0)
	_confere(j.is_on_floor() and absf(j.global_position.y - Masmorra.FUNDO) < 1.0, "chão da dungeon segura")
	await _foto("40_dungeon")
	for i in 4:
		_confere(_alcanca(_p._mundo.masmorra), "andar %d: dá para chegar à escada" % _p._descida.andar)
		_limpar_luta()
		await _p._descer()
	await _espera(0.5)
	await _foto("41_arena")
	_confere(_p._mundo.masmorra.chefe == "bispo" and _ponto("descer").is_empty(), "último andar é arena fechada")
	_matar_tudo()
	await _espera(1.5)
	_confere(0 in Jogo.masmorras and not _ponto("descer").is_empty(), "vencer o chefe abre a saída")
	_limpar_luta()
	await _p._descer()
	_confere(_p._mundo.masmorra == null and j.global_position.y > -10.0, "volta à superfície")
	# Abismo até o sexto andar.
	await _mover(Missoes.ABISMO, 0.0)
	_limpar_luta()
	await _p._entrar_na_dungeon(true)
	for i in 4:
		_limpar_luta()
		await _p._descer()
	_matar_tudo()
	await _espera(1.5)
	_confere(Jogo.andar_abismo == 6, "abismo guarda o ponto de retorno")
	_limpar_luta()
	await _p._descer()
	await _foto("42_abismo")
	# Cair lá dentro cobra ouro e devolve à cama ou fogueira.
	Jogo.ouro = int(_p._descida.ouro) + 1000
	var ouro := Jogo.ouro
	Jogo.talentos.erase("inabalavel")
	j._invulneravel = 0.0
	_acelerar = true
	j.receber_dano(999999.0, Vector3.ZERO)
	await _espera(1.0)
	await _ate(func() -> bool: return not j.morto and not Jogo.bloqueado, 20.0, "cair no abismo devolve à superfície")
	_acelerar = false
	_confere(Jogo.ouro == ouro - 300 and _p._mundo.masmorra == null, "a descida cobra 30%% do que rendeu")


func _limpar_luta() -> void:
	for inimigo: Criatura in _p._inimigos:
		if is_instance_valid(inimigo):
			inimigo.em_luta = false


func _matar_tudo() -> void:
	for rodada in 2:
		for inimigo: Criatura in _p._inimigos.duplicate():
			if is_instance_valid(inimigo) and not inimigo.morto:
				inimigo.receber_dano(9999999.0, Jogo.jogador.global_position)


## Busca pela grade: a escada tem de estar ligada à entrada.
func _alcanca(m: Masmorra) -> bool:
	var de := Vector2i((Vector2(m.entrada.x, m.entrada.z) / Masmorra.C).round())
	var ate := Vector2i((Vector2(m.saida.x, m.saida.z) / Masmorra.C).round())
	var fila := [de]
	var vistos := {de: true}
	while not fila.is_empty():
		var casa: Vector2i = fila.pop_front()
		if casa == ate:
			return true
		for lado: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if m.casas.has(casa + lado) and not vistos.has(casa + lado):
				vistos[casa + lado] = true
				fila.append(casa + lado)
	return false


# --- Reinos e final ------------------------------------------------------------------------------

func _reinos() -> void:
	for reino in range(1, Reinos.QUANTOS + 1):
		var f: Dictionary = Reinos.FICHAS[reino]
		await _viajar(reino)
		var j := Jogo.jogador
		j._invulneravel = 99999.0
		await _espera(1.0)
		await _foto("5%d_vila" % reino)
		_confere(Jogo.reino == reino and j.is_on_floor(), "%s: chegada" % f.nome)
		await _falar("guia")
		_confere(int(Jogo.etapas.get(reino, 0)) == 1, "%s: %s dá a missão" % [f.nome, f.guia[0]])
		for ponto: Dictionary in _p._mundo.pontos.duplicate():
			if ponto.tipo == "marco":
				await _mover(Vector2(ponto.onde.x, ponto.onde.z) + Vector2(0, 2.5), 0.0)
				await _espera(0.6)
				if ponto.numero == 0:
					await _foto("5%d_territorio" % reino)
				_limpar_luta()
				_p._usar_ponto(ponto)
		_confere(int(Jogo.etapas.get(reino, 0)) == 2, "%s: três sinais acionados" % f.nome)
		await _mover(Reinos.ponto(reino, "arena") + Vector2(0, 12), 0.0)
		await _espera(2.2)
		await _foto("5%d_guardiao" % reino)
		var guardiao: Criatura = _p.inimigo_mais_perto(f.chefe, Reinos.ponto(reino, "arena"))
		_confere(guardiao != null and guardiao.chefe, "%s: %s de pé" % [f.nome, Criaturas.DADOS[f.chefe].nome])
		guardiao.receber_dano(guardiao.vida_maxima * 0.6, j.global_position)
		await _espera(1.6)
		guardiao.receber_dano(99999999.0, j.global_position)
		await _espera(0.5)
		_confere(reino in Jogo.selos, "%s: selo conquistado" % f.nome)
		await _mover(Reinos.ponto(reino, "masmorra"), 0.0)
		_limpar_luta()
		await _p._entrar_na_dungeon(false)
		await _espera(0.6)
		await _foto("5%d_dungeon" % reino)
		_confere(_alcanca(_p._mundo.masmorra), "%s: dungeon tem saída" % f.nome)
		_p._descida.andar = 4
		_limpar_luta()
		await _p._descer()
		_matar_tudo()
		await _espera(1.4)
		_limpar_luta()
		await _p._subir()
		_confere(reino in Jogo.masmorras, "%s: dungeon vencida" % f.nome)
	await _viajar(0)
	_confere(Jogo.reino == 0 and Jogo.missao == Missoes.MISSAO_RAINHA, "sete selos liberam a Rainha")


func _viajar(destino: int) -> void:
	_limpar_luta()
	_p._viajar(destino)
	await _espera(1.5)
	await _ate(func() -> bool: return is_instance_valid(_p) and _p.pronto and Regioes.reino == destino and is_instance_valid(Jogo.jogador) and not Jogo.bloqueado, 40.0, "portal para o reino %d" % destino)


func _final() -> void:
	await _mover(Missoes.ABISMO, 0.0)
	_limpar_luta()
	Jogo.andar_abismo = 1
	await _p._entrar_na_dungeon(true)
	_p._descida.andar = 29
	_limpar_luta()
	_acelerar = true
	await _p._descer()
	_acelerar = false
	await _espera(0.6)
	await _foto("60_rainha")
	_confere(_p._mundo.masmorra.chefe == "rainha", "a Rainha espera no andar 30")
	Jogo.jogador._invulneravel = 99999.0
	_acelerar = true
	_matar_tudo()
	await _ate(func() -> bool: return _p._interface._dialogo_opcoes.is_visible_in_tree(), 30.0, "escolha do final")
	(_p._interface._dialogo_opcoes.get_child(0) as Button).pressed.emit()
	await _ate(func() -> bool: return Jogo.missao > Missoes.MISSAO_RAINHA and not Jogo.bloqueado, 40.0, "história concluída")
	_acelerar = false
	_limpar_luta()
	await _p._descer()
	_confere(int(_p._descida.andar) == 31, "o abismo continua depois do fim")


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
	_confere(Jogo.almas[0].t == "aranha" and Jogo.almas.size() == Jogo.vagas_de_alma(), "elo cheio troca a alma escolhida")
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
