class_name Estilo
## Couro, ouro e pergaminho: peças e cores usadas em toda a interface.

const TITULO := preload("res://fontes/Cinzel-Bold.woff2")
const CORPO := preload("res://fontes/AlegreyaSans-Medium.woff2")
const FORTE := preload("res://fontes/AlegreyaSans-Bold.woff2")
const TEXTO := Color("f6e9d2")
const SUAVE := Color("c9b192")
const OURO := Color("f0c66e")
const TINTA := Color("3a2110")
const ALMA := Color("a5dcff")
const VIDA := Color("c92f3c")
const FOLEGO := Color("e0992c")
const MANA := Color("3f86d8")
const XP := Color("b58be8")
const UI := "res://texturas/ui/%s.png"


static var _pecas := {}


## Guarda a referência: textura desenhada com draw_* some se ninguém a segurar.
static func peca(nome: String) -> Texture2D:
	if not _pecas.has(nome):
		_pecas[nome] = load(UI % nome)
	return _pecas[nome]


## Os quatro primeiros poderes têm desenho; os outros usam o da alma, na cor do elemento.
static func icone_do_poder(tipo: String) -> Texture2D:
	return peca("icone_" + tipo) if ResourceLoader.exists(UI % ("icone_" + tipo)) else peca("icone_mana" if tipo in ["nevasca", "mare"] else "icone_alma")


## Moldura que estica pelo meio e mantém os cantos.
static func moldura(nome: String, corte: float, margem_x: float, margem_y := -1.0, corte_y := -1.0) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = peca(nome)
	s.set_texture_margin_all(corte)
	if corte_y >= 0.0:
		s.texture_margin_top = corte_y
		s.texture_margin_bottom = corte_y
	s.content_margin_left = margem_x
	s.content_margin_right = margem_x
	s.content_margin_top = margem_y if margem_y >= 0.0 else margem_x
	s.content_margin_bottom = margem_y if margem_y >= 0.0 else margem_x
	return s


static func painel() -> StyleBoxTexture:
	return moldura("painel", 72, 44, 38)


static func painel_simples(margem_x := 26, margem_y := 20) -> StyleBoxTexture:
	return moldura("painel_simples", 30, margem_x, margem_y)


static func faixa(margem_x := 64, margem_y := 16) -> StyleBoxTexture:
	return moldura("faixa", 76, margem_x, margem_y, 30)


static func tema() -> Theme:
	var t := Theme.new()
	t.default_font = CORPO
	t.default_font_size = 22
	t.set_color("font_color", "Label", TEXTO)
	for par: Array in [["normal", "botao"], ["hover", "botao_foco"], ["pressed", "botao_fundo"], ["disabled", "botao_fundo"], ["focus", ""]]:
		var caixa: StyleBox = StyleBoxEmpty.new() if par[1] == "" else moldura(par[1], 20, 30, 13)
		t.set_stylebox(par[0], "Button", caixa)
	for estado: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(estado, "Button", TINTA)
	t.set_color("font_disabled_color", "Button", Color(TINTA, 0.45))
	t.set_font("font", "Button", FORTE)
	t.set_font_size("font_size", "Button", 24)
	t.set_stylebox("panel", "PanelContainer", painel_simples())
	return t


static func texto(conteudo: String, tamanho := 22, cor := TEXTO, fonte: Font = null) -> Label:
	var l := Label.new()
	l.text = conteudo
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	if fonte:
		l.add_theme_font_override("font", fonte)
	l.add_theme_color_override("font_shadow_color", Color(0.07, 0.02, 0.03, 0.85))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 2)
	return l


static func titulo(conteudo: String, tamanho := 26, cor := OURO) -> Label:
	return texto(conteudo, tamanho, cor, TITULO)


static func imagem(textura: Texture2D, tamanho: Vector2) -> TextureRect:
	var i := TextureRect.new()
	i.texture = textura
	i.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	i.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	i.custom_minimum_size = tamanho
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return i


static func divisoria() -> TextureRect:
	return imagem(peca("divisoria"), Vector2(200, 26))


static func botao(conteudo: String, acao: Callable) -> Button:
	var b := Button.new()
	b.text = conteudo
	b.pressed.connect(func() -> void: Audio.tocar("clique"))
	b.pressed.connect(acao)
	b.focus_entered.connect(func() -> void: b.add_theme_stylebox_override("normal", moldura("botao_foco", 20, 30, 13)))
	b.focus_exited.connect(func() -> void: b.remove_theme_stylebox_override("normal"))
	return b


## Tecla desenhada, para as dicas de comando.
static func tecla(letra: String) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", moldura("tecla", 9, 11, 3))
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var l := texto(letra, 18, OURO, FORTE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.name = "Letra"
	p.add_child(l)
	return p


## Tecla de uma ação: acompanha a troca de controles.
static func tecla_de(acao: String) -> PanelContainer:
	var p := tecla(Opcoes.nome_da_tecla(acao))
	var trocar := func() -> void: (p.get_node("Letra") as Label).text = Opcoes.nome_da_tecla(acao)
	Opcoes.teclas_mudaram.connect(trocar)
	p.tree_exiting.connect(func() -> void: Opcoes.teclas_mudaram.disconnect(trocar))
	return p
