class_name Minimapa
extends Control
## Mapa com a vista aérea real do mundo. Redondo no canto, ou inteiro na tela de mapa.

const LADO_CANTO := 280.0
const LADO_REINO := 2700.0
const METROS_NO_CANTO := 230.0
const LADO_UMBRAVAL := 4900.0 ## metros cobertos por mapa.webp, feito por ferramentas/desenhar_mapa.tscn

var _inteiro := false
var LADO_MAPA := LADO_UMBRAVAL
var _metros := METROS_NO_CANTO
var _pintura: ShaderMaterial


static func novo(imagem: Texture2D, lado := LADO_CANTO, inteiro := false) -> Minimapa:
	var m := Minimapa.new()
	m._inteiro = inteiro
	if Regioes.reino > 0:
		m.LADO_MAPA = LADO_REINO
	m._metros = m.LADO_MAPA if inteiro else METROS_NO_CANTO
	m.custom_minimum_size = Vector2.ONE * lado
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m._montar(imagem)
	return m


func _montar(imagem: Texture2D) -> void:
	var fundo := ColorRect.new()
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fundo.show_behind_parent = true
	_pintura = ShaderMaterial.new()
	_pintura.shader = load("res://sombreadores/minimapa.gdshader")
	_pintura.set_shader_parameter("mapa", imagem)
	_pintura.set_shader_parameter("zoom", _metros / LADO_MAPA)
	_pintura.set_shader_parameter("redondo", not _inteiro)
	fundo.material = _pintura
	add_child(fundo)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if not _inteiro:
		var folga := LADO_CANTO * 0.115
		fundo.offset_left = folga
		fundo.offset_top = folga
		fundo.offset_right = -folga
		fundo.offset_bottom = -folga
		var aro := Estilo.imagem(Estilo.peca("mapa_aro"), Vector2.ZERO)
		add_child(aro)
		aro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(_delta: float) -> void:
	queue_redraw()


func _raio() -> float:
	return size.x * (0.5 if _inteiro else 0.385)


func _draw() -> void:
	if not is_instance_valid(Jogo.jogador):
		return
	var eu := Vector2(Jogo.jogador.global_position.x, Jogo.jogador.global_position.z)
	if Jogo.mundo.masmorra:
		_desenhar_masmorra(eu)
		return
	(get_child(0) as Control).visible = true
	var centro := Vector2.ZERO if _inteiro else eu
	_pintura.set_shader_parameter("centro", centro / LADO_MAPA + Vector2(0.5, 0.5))
	var escala := _raio() * 2.0 / _metros
	for ponto: Vector2 in Regioes.FOGUEIRAS:
		_marca((ponto - centro) * escala, 4.0 if _inteiro else 5.5, Color("ff9a3c"))
	for i in Jogo.mundo.lugares.size():
		var numero := Regioes.reino * 1000 + i
		if numero in Jogo.descobertos:
			var onde: Vector2 = (Jogo.mundo.lugares[i].centro - centro) * escala
			_marca(onde, 4.5, Color("8a7a66") if numero in Jogo.baus else Color("f2d79a"))
	for no: Node in get_tree().get_nodes_in_group(Combatente.GRUPO):
		var ser := no as Criatura
		if ser == null or ser.morto or (_inteiro and not ser.chefe):
			continue
		var onde := (Vector2(ser.global_position.x, ser.global_position.z) - centro) * escala
		_marca(onde, 7.0 if ser.chefe else 4.0, Estilo.ALMA if ser.aliado else Color("e8343f"))
	if _inteiro:
		for regiao: Dictionary in Regioes.LISTA:
			_nome(regiao.nome, (regiao.centro - centro) * escala)
	if Jogo.missao_atual().evento != "":
		var alvo: Vector2 = (Jogo.missao_atual().alvo - centro) * escala
		if not _inteiro:
			alvo = alvo.limit_length(_raio() - 11.0)
		_losango(alvo, 10.0, Color("2a1408"))
		_losango(alvo, 7.5, Color("ffd45e"))
	_seta(size * 0.5 + (eu - centro) * escala)


func _seta(meio: Vector2) -> void:
	var frente := Jogo.jogador.frente()
	var d := Vector2(frente.x, frente.z)
	for camada: Array in [[1.35, Color("2a1408")], [1.0, Color("fff3d8")]]:
		var k: float = camada[0]
		draw_colored_polygon(PackedVector2Array([meio + d * 12.0 * k, meio + d.rotated(2.45) * 10.0 * k, meio - d * 3.5 * k, meio + d.rotated(-2.45) * 10.0 * k]), camada[1])


## Planta das salas já vistas.
func _desenhar_masmorra(eu: Vector2) -> void:
	(get_child(0) as Control).visible = false
	var m := Jogo.mundo.masmorra
	if _inteiro:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.05, 0.08))
	else:
		draw_circle(size * 0.5, _raio(), Color(0.07, 0.05, 0.08, 0.92))
	var escala := _raio() * 2.0 / (76.0 if not _inteiro else 150.0)
	var lado := Vector2.ONE * Masmorra.C * escala
	for casa: Vector2i in m.vistas:
		var d := (Vector2(casa) * Masmorra.C - eu) * escala
		if _inteiro or d.length() < _raio() - lado.x * 0.6:
			draw_rect(Rect2(size * 0.5 + d - lado * 0.5, lado), Color("8a7a6a"))
	for ponto in m.pontos:
		if ponto.tipo in ["descer", "voltar", "fonte"] and m.vistas.has(Vector2i((Vector2(ponto.onde.x, ponto.onde.z) / Masmorra.C).round())):
			_marca((Vector2(ponto.onde.x, ponto.onde.z) - eu) * escala, 6.0, {"descer": Color("ffd45e"), "voltar": Color("9fd0ff"), "fonte": Color("ff9a3c")}[ponto.tipo])
	for no: Node in get_tree().get_nodes_in_group(Combatente.GRUPO):
		var ser := no as Criatura
		if ser and not ser.morto and (ser.aliado or ser.em_luta):
			_marca((Vector2(ser.global_position.x, ser.global_position.z) - eu) * escala, 4.0, Estilo.ALMA if ser.aliado else Color("e8343f"))
	_seta(size * 0.5)


func _marca(d: Vector2, raio: float, cor: Color) -> void:
	if not _inteiro and d.length() > _raio() - raio:
		return
	draw_circle(size * 0.5 + d, raio + 1.8, Color(0.12, 0.05, 0.03, 0.9), true, -1.0, true)
	draw_circle(size * 0.5 + d, raio, cor, true, -1.0, true)


func _losango(d: Vector2, r: float, cor: Color) -> void:
	var c := size * 0.5 + d
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]), cor)


func _nome(texto: String, d: Vector2) -> void:
	var largura := Estilo.TITULO.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x
	var onde := size * 0.5 + d + Vector2(-largura * 0.5, -14)
	draw_string_outline(Estilo.TITULO, onde, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, 9, Color(0.12, 0.04, 0.02, 0.92))
	draw_string(Estilo.TITULO, onde, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color("ffe6b0"))
