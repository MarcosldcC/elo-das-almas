class_name Painel
extends VBoxContainer
## Atributos, bolsa, habilidades e almas; também serve de balcão da loja e da forja.

signal fechou

const ABAS := ["Atributos", "Bolsa", "Habilidades", "Almas"]
const TAMANHO := Vector2(1120, 600)
const EFEITOS := {
	"forca": ["espada", "Espada, montante e machado"], "vitalidade": ["vida", "Vida máxima"],
	"agilidade": ["folego", "Armas leves, fôlego, passo e crítico"], "espirito": ["alma", "Cajado, mana, poder e vagas de alma"],
}

var modo := "painel" ## painel, loja ou forja
var estoque: Array[Dictionary] = []
var _aba := 0
var _botoes: Array[Button] = []
var _conteudo: VBoxContainer
var _escolhido := {}
var _da_loja := false


static func novo(modo_pedido := "painel", estoque_da_loja: Array[Dictionary] = []) -> Painel:
	var p := Painel.new()
	p.modo = modo_pedido
	p.estoque = estoque_da_loja
	return p


func _ready() -> void:
	add_theme_constant_override("separation", 12)
	if modo == "painel":
		var topo := HBoxContainer.new()
		topo.alignment = BoxContainer.ALIGNMENT_CENTER
		topo.add_theme_constant_override("separation", 10)
		add_child(topo)
		for i in ABAS.size():
			var botao := Estilo.botao(ABAS[i], abrir.bind(i))
			topo.add_child(botao)
			_botoes.append(botao)
	var rolagem := ScrollContainer.new()
	rolagem.custom_minimum_size = TAMANHO
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rolagem.follow_focus = true
	add_child(rolagem)
	_conteudo = VBoxContainer.new()
	_conteudo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_conteudo.add_theme_constant_override("separation", 10)
	rolagem.add_child(_conteudo)
	abrir(0 if modo == "painel" else 1)


func abrir(aba: int) -> void:
	_aba = aba
	for i in _botoes.size():
		_botoes[i].disabled = i == aba
	for antigo in _conteudo.get_children():
		_conteudo.remove_child(antigo)
		antigo.queue_free()
	match aba:
		0: _atributos()
		1: _bolsa()
		2: _habilidades()
		3: _almas()


func _colunas() -> Array[VBoxContainer]:
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 34)
	_conteudo.add_child(linha)
	var duas: Array[VBoxContainer] = []
	for i in 2:
		var c := VBoxContainer.new()
		c.add_theme_constant_override("separation", 9)
		linha.add_child(c)
		duas.append(c)
	return duas


func _par(pai: Node, nome: String, valor: String, cor := Estilo.TEXTO) -> void:
	var linha := HBoxContainer.new()
	var rotulo := Estilo.texto(nome, 20, Estilo.SUAVE)
	rotulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linha.add_child(rotulo)
	linha.add_child(Estilo.texto(valor, 20, cor, Estilo.FORTE))
	pai.add_child(linha)


# --- Atributos -------------------------------------------------------------------

func _atributos() -> void:
	var c := _colunas()
	c[0].custom_minimum_size.x = 330
	var retrato := Estilo.imagem(Elenco.retrato("kaion"), Vector2(190, 190))
	c[0].add_child(retrato)
	var arma := Jogo.item_em("arma")
	for par: Array in [["Nível", str(Jogo.nivel)], ["Experiência", "%d / %d" % [Jogo.xp, Jogo.xp_para_subir()]], ["Dano", str(int(Jogo.dano_base() * float(Armas.TIPOS[Jogo.tipo_de_arma()].dano)))], ["Vida", str(Jogo.vida_maxima())],
			["Dano recebido", "%d%%" % roundi(Jogo.dano_que_passa() * 100)], ["Crítico", "%d%%" % roundi(Jogo.chance_critico() * 100)], ["Ouro", str(Jogo.ouro)], ["Minério", str(Jogo.minerio)], ["Selos", "%d / %d" % [Jogo.selos.size(), Reinos.QUANTOS]]]:
		_par(c[0], par[0], par[1])
	c[0].add_child(Estilo.texto(arma.get("nome", ""), 19, Itens.RARIDADES[arma.get("raridade", 0)].cor))
	c[1].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c[1].add_child(Estilo.titulo("%d pontos para usar" % Jogo.pontos if Jogo.pontos > 0 else "Suba de nível para ganhar pontos", 21, Estilo.OURO if Jogo.pontos > 0 else Estilo.SUAVE))
	for chave: String in Jogo.NOMES_ATRIBUTOS:
		var linha := HBoxContainer.new()
		linha.add_theme_constant_override("separation", 16)
		c[1].add_child(linha)
		linha.add_child(Estilo.imagem(Estilo.peca("icone_" + EFEITOS[chave][0]), Vector2(52, 52)))
		var textos := VBoxContainer.new()
		textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		textos.add_theme_constant_override("separation", -3)
		textos.add_child(Estilo.texto(Jogo.NOMES_ATRIBUTOS[chave], 24, Estilo.TEXTO, Estilo.FORTE))
		textos.add_child(Estilo.texto(EFEITOS[chave][1], 18, Estilo.SUAVE))
		linha.add_child(textos)
		linha.add_child(Estilo.titulo(str(Jogo.atributos[chave]), 30))
		var mais := Estilo.botao("+", func() -> void:
			Jogo.gastar_ponto(chave)
			abrir(0))
		mais.disabled = Jogo.pontos <= 0
		linha.add_child(mais)
	c[1].add_child(Estilo.divisoria())
	c[1].add_child(Estilo.titulo(Armas.TIPOS[Jogo.tipo_de_arma()].nome, 21))
	c[1].add_child(_paragrafo(Armas.TIPOS[Jogo.tipo_de_arma()].resumo))
	var tecnica: Dictionary = Armas.TIPOS[Jogo.tipo_de_arma()].tecnica
	c[1].add_child(_paragrafo("Técnica (%s): %s. %s." % [Opcoes.nome_da_tecla("tecnica"), tecnica.nome, tecnica.texto]))


func _paragrafo(texto: String) -> Label:
	var l := Estilo.texto(texto, 19, Estilo.SUAVE)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 380
	return l


# --- Bolsa, loja e forja -----------------------------------------------------------------

func _bolsa() -> void:
	var c := _colunas()
	c[0].custom_minimum_size.x = 640
	c[1].custom_minimum_size.x = 400
	c[1].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if modo == "loja":
		c[0].add_child(Estilo.titulo("À venda", 22))
		c[0].add_child(_grade(estoque, true))
		var pocao := Estilo.botao("Frasco cheio: %d de ouro" % _preco_da_pocao(), func() -> void:
			if Jogo.ouro >= _preco_da_pocao() and Jogo.pocoes < Jogo.POCOES_MAX:
				Jogo.ouro -= _preco_da_pocao()
				Jogo.pocoes += 1
				abrir(1))
		pocao.disabled = Jogo.ouro < _preco_da_pocao() or Jogo.pocoes >= Jogo.POCOES_MAX
		c[0].add_child(pocao)
	c[0].add_child(Estilo.titulo("Sua bolsa  %d / %d" % [Jogo.itens.size(), Itens.LIMITE_BOLSA], 22))
	var ordenados := Jogo.itens.duplicate()
	ordenados.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if Jogo.em_uso(a) != Jogo.em_uso(b):
			return Jogo.em_uso(a)
		return Itens.preco(a) > Itens.preco(b))
	c[0].add_child(_grade(ordenados, false))
	c[1].add_child(Estilo.titulo("%d de ouro  ·  %d de minério" % [Jogo.ouro, Jogo.minerio], 20))
	if _escolhido.is_empty() or (not _da_loja and Jogo.item_por_id(_escolhido.id).is_empty()) or (_da_loja and not _escolhido in estoque):
		_escolhido = Jogo.item_em("arma")
		_da_loja = false
	_detalhar(c[1])
	if modo == "forja":
		_fabricar(c[1])


func _preco_da_pocao() -> int:
	return 20 + Jogo.nivel * 4


func _grade(lista: Array, da_loja: bool) -> GridContainer:
	var grade := GridContainer.new()
	grade.columns = 7
	grade.add_theme_constant_override("h_separation", 8)
	grade.add_theme_constant_override("v_separation", 8)
	for item: Dictionary in lista:
		var quadro := QuadroItem.novo(item, not _escolhido.is_empty() and item.id == _escolhido.id)
		quadro.pressed.connect(func() -> void:
			_escolhido = item
			_da_loja = da_loja
			abrir(1))
		grade.add_child(quadro)
	return grade


func _detalhar(pai: VBoxContainer) -> void:
	var item := _escolhido
	if item.is_empty():
		return
	var ficha: Dictionary = Itens.RARIDADES[item.raridade]
	var nome := Estilo.titulo(item.nome + (" +%d" % item.melhoria if int(item.melhoria) > 0 else ""), 23, ficha.cor)
	nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nome.custom_minimum_size.x = 380
	pai.add_child(nome)
	pai.add_child(Estilo.texto("%s %s  ·  nível %d" % [Itens.LUGARES[item.lugar], ficha.nome, item.nivel], 19, Estilo.SUAVE))
	pai.add_child(_paragrafo(Itens.descrever(item)))
	if item.lugar == "arma":
		pai.add_child(_paragrafo(Armas.TIPOS[item.tipo].resumo))
	var atual := Jogo.item_em(item.lugar)
	if not atual.is_empty() and atual.id != item.id and item.lugar != "amuleto":
		var d := roundi(Itens.poder(item) - Itens.poder(atual))
		pai.add_child(Estilo.texto("%+d em relação ao que você usa" % d, 20, Estilo.OURO if d >= 0 else Color("ff8a7a"), Estilo.FORTE))
	if _da_loja:
		var preco := Itens.preco(item)
		var comprar := Estilo.botao("Comprar por %d" % preco, func() -> void:
			if Jogo.ouro >= preco and Jogo.guardar_item(item):
				Jogo.ouro -= preco
				estoque.erase(item)
				_da_loja = false
				abrir(1))
		comprar.disabled = Jogo.ouro < preco or Jogo.itens.size() >= Itens.LIMITE_BOLSA
		pai.add_child(comprar)
		return
	if Jogo.usando[item.lugar] != item.id:
		pai.add_child(Estilo.botao("Equipar", func() -> void:
			Jogo.equipar(item)
			abrir(1)))
	if item.lugar == "arma" and Jogo.usando.reserva != item.id and Jogo.usando.arma != item.id:
		pai.add_child(Estilo.botao("Levar como reserva", func() -> void:
			Jogo.equipar(item, "reserva")
			abrir(1)))
	if modo == "loja" and not Jogo.em_uso(item):
		pai.add_child(Estilo.botao("Vender por %d" % Itens.venda(item), func() -> void:
			Jogo.vender(item)
			abrir(1)))
	if modo == "forja" and item.lugar != "amuleto":
		var custo := Itens.custo_de_melhorar(item)
		var melhorar := Estilo.botao("Melhorar: %d de ouro, %d de minério" % custo, func() -> void:
			if Jogo.melhorar(item):
				Audio.tocar("golpe")
				abrir(1))
		melhorar.disabled = Jogo.ouro < custo[0] or Jogo.minerio < custo[1] or int(item.melhoria) >= Itens.MELHORIA_MAXIMA
		pai.add_child(melhorar)
	if modo == "painel" and not Jogo.em_uso(item):
		pai.add_child(Estilo.botao("Jogar fora", func() -> void:
			Jogo.itens.erase(item)
			abrir(1)))


## Forjar uma arma nova do tipo que quiser, no seu nível.
func _fabricar(pai: VBoxContainer) -> void:
	var minerio := 6
	var ouro := 60 + Jogo.nivel * 14
	pai.add_child(Estilo.divisoria())
	pai.add_child(Estilo.titulo("Forjar arma nova", 21))
	pai.add_child(Estilo.texto("%d de ouro e %d de minério. Sai incomum ou melhor." % [ouro, minerio], 18, Estilo.SUAVE))
	var grade := GridContainer.new()
	grade.columns = 2
	grade.add_theme_constant_override("h_separation", 8)
	grade.add_theme_constant_override("v_separation", 6)
	pai.add_child(grade)
	for tipo: String in Armas.TIPOS:
		var botao := Estilo.botao(Armas.TIPOS[tipo].nome, func() -> void:
			if Jogo.ouro < ouro or Jogo.minerio < minerio:
				return
			var item := Itens.criar("arma", tipo, maxi(Jogo.nivel, 1), 1 if randf() < 0.6 else (2 if randf() < 0.75 else 3))
			if Jogo.guardar_item(item):
				Jogo.ouro -= ouro
				Jogo.minerio -= minerio
				_escolhido = item
				_da_loja = false
				Audio.tocar("nivel")
				abrir(1))
		botao.disabled = Jogo.ouro < ouro or Jogo.minerio < minerio or Jogo.itens.size() >= Itens.LIMITE_BOLSA
		botao.add_theme_font_size_override("font_size", 18)
		grade.add_child(botao)


# --- Habilidades --------------------------------------------------------------------------------

func _habilidades() -> void:
	_conteudo.add_child(Estilo.titulo("%d pontos de habilidade" % Jogo.pontos_talento, 22, Estilo.OURO if Jogo.pontos_talento > 0 else Estilo.SUAVE))
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 18)
	_conteudo.add_child(linha)
	for ramo: String in Talentos.RAMOS:
		var coluna := VBoxContainer.new()
		coluna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		coluna.add_theme_constant_override("separation", 7)
		linha.add_child(coluna)
		var nome := Estilo.titulo(ramo, 25, Color("ffe2ad"))
		nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		coluna.add_child(nome)
		for chave: String in Talentos.RAMOS[ramo]:
			coluna.add_child(_talento(chave))


func _talento(chave: String) -> PanelContainer:
	var tem := Jogo.tem(chave)
	var pode := Talentos.pode(chave, Jogo.talentos)
	var caixa := PanelContainer.new()
	caixa.custom_minimum_size = Vector2(350, 76)
	caixa.modulate = Color.WHITE if tem or pode else Color(1, 1, 1, 0.45)
	var linha := HBoxContainer.new()
	caixa.add_child(linha)
	var textos := VBoxContainer.new()
	textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textos.add_theme_constant_override("separation", -2)
	textos.add_child(Estilo.texto(Talentos.DADOS[chave][0], 20, Estilo.OURO if tem else Estilo.TEXTO, Estilo.FORTE))
	var efeito := Estilo.texto(Talentos.DADOS[chave][1], 17, Estilo.SUAVE)
	efeito.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	efeito.custom_minimum_size.x = 220
	textos.add_child(efeito)
	linha.add_child(textos)
	if pode:
		var botao := Estilo.botao("+", func() -> void:
			if Jogo.aprender(chave):
				Audio.tocar("nivel")
				abrir(2))
		botao.disabled = Jogo.pontos_talento <= 0
		botao.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		linha.add_child(botao)
	return caixa


# --- Almas -------------------------------------------------------------------------------------------

func _almas() -> void:
	_conteudo.add_child(Estilo.titulo("Almas presas  %d / %d" % [Jogo.almas.size(), Jogo.vagas_de_alma()], 22, Estilo.ALMA))
	if Jogo.almas.is_empty():
		_conteudo.add_child(Estilo.texto("Derrote um inimigo e chegue perto da alma para prendê-la.", 20, Estilo.SUAVE))
	for i in Jogo.almas.size():
		var alma := Jogo.almas[i]
		var ficha: Dictionary = Criaturas.DADOS[alma.t]
		var poder: Dictionary = Criaturas.HABILIDADES[ficha.habilidade]
		var linha := HBoxContainer.new()
		linha.add_theme_constant_override("separation", 18)
		_conteudo.add_child(linha)
		var espaco := Espaco.new()
		espaco.custom_minimum_size = Vector2(96, 96)
		espaco.atualizar(Elenco.retrato(alma.t), i == Jogo.alma_ativa)
		linha.add_child(espaco)
		var textos := VBoxContainer.new()
		textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		textos.add_theme_constant_override("separation", -1)
		linha.add_child(textos)
		textos.add_child(Estilo.texto("%s  ·  nível %d" % [Jogo.nome_da_alma(alma), alma.n], 23, Estilo.TEXTO, Estilo.FORTE))
		textos.add_child(Estilo.texto("%s: %s" % [poder.nome, poder.texto], 19, Estilo.SUAVE))
		var forma := Jogo.forma_da_alma(alma)
		var falta := "Forma final" if forma >= 2 else "Evolui no nível %d" % (int(alma.c) + int(Jogo.NIVEIS_PARA_EVOLUIR[forma]))
		textos.add_child(Estilo.texto("Experiência %d / %d  ·  %s" % [alma.x, Jogo.xp_da_alma(alma), falta], 18, Estilo.ALMA))
		var botoes := VBoxContainer.new()
		linha.add_child(botoes)
		if i != Jogo.alma_ativa:
			botoes.add_child(Estilo.botao("Tornar ativa", func() -> void:
				Jogo.alma_ativa = i
				Jogo.almas_mudaram.emit()
				abrir(3)))
		botoes.add_child(Estilo.botao("Libertar", func() -> void:
			Jogo.almas.remove_at(i)
			Jogo.alma_ativa = clampi(Jogo.alma_ativa, 0, maxi(Jogo.almas.size() - 1, 0))
			Jogo.almas_mudaram.emit()
			abrir(3)))
