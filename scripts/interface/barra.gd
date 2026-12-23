class_name Barra
extends Control
## Barra emoldurada com ícone, brilho e rastro do que foi perdido.

const VELOCIDADE_RASTRO := 0.55

var valor := 1.0
var rotulo := ""
var _cor := Color.WHITE
var _icone: Texture2D
var _moldura: StyleBoxTexture
var _recheio: Texture2D
var _rastro := 1.0
var _fonte_tamanho := 18


static func nova(cor: Color, tamanho: Vector2, icone := "", fina := false) -> Barra:
	var b := Barra.new()
	b.custom_minimum_size = tamanho
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b._cor = cor
	b._moldura = Estilo.moldura("barra_fina" if fina else "barra", 11, 0)
	b._recheio = Estilo.peca("barra_fina_cheia" if fina else "barra_cheia")
	b._icone = Estilo.peca("icone_" + icone) if icone != "" else null
	b._fonte_tamanho = 15 if fina else 19
	return b


func _process(delta: float) -> void:
	_rastro = maxf(valor, _rastro - VELOCIDADE_RASTRO * delta)
	queue_redraw()


func _draw() -> void:
	var recuo := size.y * 0.55 if _icone else 0.0
	var caixa := Rect2(recuo, 0, size.x - recuo, size.y)
	draw_style_box(_moldura, caixa)
	var dentro := caixa.grow(-7)
	if _icone:
		dentro.position.x += size.y * 0.42
		dentro.size.x -= size.y * 0.42
	draw_rect(Rect2(dentro.position, Vector2(dentro.size.x * clampf(_rastro, 0, 1), dentro.size.y)), Color(1, 0.88, 0.7, 0.5))
	draw_texture_rect(_recheio, Rect2(dentro.position, Vector2(dentro.size.x * clampf(valor, 0, 1), dentro.size.y)), false, _cor * 1.25)
	if _icone:
		var lado := size.y * 1.42
		draw_texture_rect(_icone, Rect2(-2, (size.y - lado) * 0.5, lado, lado), false)
	if rotulo != "":
		var largura := Estilo.FORTE.get_string_size(rotulo, HORIZONTAL_ALIGNMENT_LEFT, -1, _fonte_tamanho).x
		var onde := Vector2(dentro.end.x - largura - 8, size.y * 0.5 + _fonte_tamanho * 0.34)
		draw_string_outline(Estilo.FORTE, onde, rotulo, HORIZONTAL_ALIGNMENT_LEFT, -1, _fonte_tamanho, 5, Color(0.1, 0.02, 0.03, 0.85))
		draw_string(Estilo.FORTE, onde, rotulo, HORIZONTAL_ALIGNMENT_LEFT, -1, _fonte_tamanho, Estilo.TEXTO)
