class_name QuadroItem
extends Button
## Um item na grade: figura desenhada por código, cor da raridade e nível.

const LADO := 80.0

var item := {}
var _marcado := false


static func novo(ficha: Dictionary, marcado: bool) -> QuadroItem:
	var q := QuadroItem.new()
	q.item = ficha
	q._marcado = marcado
	q.custom_minimum_size = Vector2.ONE * LADO
	q.tooltip_text = "%s\n%s" % [ficha.nome, Itens.descrever(ficha)]
	for estado: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		q.add_theme_stylebox_override(estado, StyleBoxEmpty.new())
	q.pressed.connect(func() -> void: Audio.tocar("clique"))
	q.focus_entered.connect(q.queue_redraw)
	q.focus_exited.connect(q.queue_redraw)
	return q


func _draw() -> void:
	var cor: Color = Itens.RARIDADES[item.raridade].cor
	draw_texture_rect(Estilo.peca("espaco_ativo" if _marcado or has_focus() or is_hovered() else "espaco"), Rect2(Vector2.ZERO, size), false)
	draw_rect(Rect2(Vector2(13, 13), size - Vector2(26, 26)), Color(cor, 0.2))
	figura(self, item, size * 0.5, size.x * 0.3, cor)
	draw_string_outline(Estilo.FORTE, Vector2(size.x - 34, size.y - 11), str(item.nivel), HORIZONTAL_ALIGNMENT_RIGHT, 24, 16, 5, Color(0.1, 0.03, 0.03, 0.9))
	draw_string(Estilo.FORTE, Vector2(size.x - 34, size.y - 11), str(item.nivel), HORIZONTAL_ALIGNMENT_RIGHT, 24, 16, Estilo.TEXTO)
	if Jogo.em_uso(item):
		draw_circle(Vector2(18, 18), 6.0, Color("2a1408"))
		draw_circle(Vector2(18, 18), 4.2, Estilo.OURO)


## Silhueta de cada tipo de equipamento, em volta de c, com raio r.
static func figura(tela: CanvasItem, ficha: Dictionary, c: Vector2, r: float, cor: Color) -> void:
	var claro := cor.lightened(0.35)
	var escuro := Color("3a2418")
	var traco := func(a: Vector2, b: Vector2, largo: float, tinta: Color) -> void: tela.draw_line(c + a * r, c + b * r, tinta, largo * r, true)
	match ficha.tipo:
		"espada":
			traco.call(Vector2(-0.7, 0.7), Vector2(0.85, -0.85), 0.2, claro)
			traco.call(Vector2(-0.65, 0.1), Vector2(-0.1, 0.65), 0.18, cor)
			tela.draw_circle(c + Vector2(0.45, 0.45) * r, 0.42 * r, escuro)
			tela.draw_arc(c + Vector2(0.45, 0.45) * r, 0.42 * r, 0, TAU, 20, cor, 0.12 * r, true)
		"pesada":
			traco.call(Vector2(-0.55, 0.55), Vector2(0.95, -0.95), 0.36, claro)
			traco.call(Vector2(-0.8, 0.05), Vector2(-0.05, 0.8), 0.2, cor)
			traco.call(Vector2(-1.0, 1.0), Vector2(-0.5, 0.5), 0.16, escuro.lightened(0.3))
		"machado":
			traco.call(Vector2(-0.8, 0.9), Vector2(0.5, -0.7), 0.15, escuro.lightened(0.35))
			tela.draw_colored_polygon(PackedVector2Array([c + Vector2(0.1, -0.5) * r, c + Vector2(0.5, -1.0) * r, c + Vector2(1.0, -0.4) * r, c + Vector2(0.85, 0.25) * r, c + Vector2(0.35, -0.15) * r]), claro)
		"adagas":
			for s: float in [-1.0, 1.0]:
				traco.call(Vector2(-0.6 * s, 0.6), Vector2(0.6 * s, -0.75), 0.15, claro)
				traco.call(Vector2(-0.65 * s, 0.25), Vector2(-0.2 * s, 0.6), 0.14, cor)
		"lanca":
			traco.call(Vector2(-0.95, 0.95), Vector2(0.6, -0.6), 0.11, escuro.lightened(0.4))
			tela.draw_colored_polygon(PackedVector2Array([c + Vector2(1.0, -1.0) * r, c + Vector2(0.72, -0.28) * r, c + Vector2(0.45, -0.45) * r, c + Vector2(0.28, -0.72) * r]), claro)
		"karambit":
			tela.draw_arc(c + Vector2(0.25, 0.25) * r, 0.85 * r, PI * 0.95, PI * 1.75, 18, claro, 0.2 * r, true)
			tela.draw_arc(c + Vector2(-0.6, 0.65) * r, 0.24 * r, 0, TAU, 16, cor, 0.13 * r, true)
		"corrente":
			for i in 6:
				tela.draw_arc(c + Vector2(-0.6 + i * 0.24, 0.45 - sin(i * 1.0) * 0.45) * r, 0.16 * r, 0, TAU, 12, cor, 0.08 * r, true)
			traco.call(Vector2(-0.7, 0.5), Vector2(-0.95, 0.95), 0.2, claro)
			traco.call(Vector2(0.7, 0.55), Vector2(1.0, 0.0), 0.2, claro)
		"cajado":
			traco.call(Vector2(-0.8, 0.95), Vector2(0.35, -0.4), 0.13, escuro.lightened(0.4))
			tela.draw_circle(c + Vector2(0.5, -0.58) * r, 0.34 * r, claro)
			tela.draw_arc(c + Vector2(0.5, -0.58) * r, 0.46 * r, 0, TAU, 18, cor, 0.09 * r, true)
		"arco":
			tela.draw_arc(c + Vector2(-0.45, 0.45) * r, 1.05 * r, -PI * 0.5, 0.0, 22, cor, 0.15 * r, true)
			traco.call(Vector2(-0.45, -0.6), Vector2(0.6, 0.45), 0.05, claro)
			traco.call(Vector2(-0.6, 0.6), Vector2(0.75, -0.75), 0.08, claro)
		"couro", "malha", "placas", "manto":
			var baixo := 1.0 if ficha.tipo == "manto" else 0.75
			tela.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.9, -0.55) * r, c + Vector2(-0.35, -0.9) * r, c + Vector2(0.0, -0.6) * r, c + Vector2(0.35, -0.9) * r, c + Vector2(0.9, -0.55) * r,
				c + Vector2(0.62, -0.05) * r, c + Vector2(0.62, baixo) * r, c + Vector2(-0.62, baixo) * r, c + Vector2(-0.62, -0.05) * r]), cor.darkened(0.25))
			if ficha.tipo == "placas":
				for y: float in [-0.25, 0.1, 0.45]:
					traco.call(Vector2(-0.5, y), Vector2(0.5, y), 0.08, claro)
			elif ficha.tipo == "malha":
				for i in 12:
					tela.draw_circle(c + Vector2(-0.4 + (i % 4) * 0.27, -0.25 + (i >> 2) * 0.3) * r, 0.07 * r, claro)
			else:
				traco.call(Vector2(0, -0.55), Vector2(0, baixo), 0.07, claro)
		_:
			tela.draw_arc(c + Vector2(0, -0.35) * r, 0.62 * r, PI * 0.85, PI * 2.15, 18, cor.darkened(0.2), 0.08 * r, true)
			tela.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -0.1) * r, c + Vector2(0.42, 0.35) * r, c + Vector2(0, 0.95) * r, c + Vector2(-0.42, 0.35) * r]), claro)


func _notification(o_que: int) -> void:
	if o_que == NOTIFICATION_MOUSE_ENTER or o_que == NOTIFICATION_MOUSE_EXIT:
		queue_redraw()
