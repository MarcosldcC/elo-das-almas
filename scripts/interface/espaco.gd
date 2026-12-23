class_name Espaco
extends Control
## Quadro de inventário: uma alma, um poder ou uma poção.

const LADO := 84.0

var figura: Texture2D
var ativo := false
var apagado := false
var tecla := ""
var quantia := ""


func _init() -> void:
	custom_minimum_size = Vector2.ONE * LADO
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func atualizar(nova_figura: Texture2D, eh_ativo := false, eh_apagado := false, nova_quantia := "") -> void:
	figura = nova_figura
	ativo = eh_ativo
	apagado = eh_apagado
	quantia = nova_quantia
	queue_redraw()


func _draw() -> void:
	draw_texture_rect(Estilo.peca("espaco_ativo" if ativo else "espaco"), Rect2(Vector2.ZERO, size), false)
	if figura:
		var retrato := figura.get_width() > 100
		var area := Rect2(Vector2.ZERO, size).grow(-13 if retrato else -17)
		draw_texture_rect(figura, area, false, Color(0.45, 0.42, 0.45, 0.75) if apagado else Color.WHITE)
	if quantia != "":
		_escrever(quantia, Vector2(size.x - 16, size.y - 14), 20, true)
	if tecla != "":
		var placa := Rect2(size.x * 0.5 - 17, size.y - 11, 34, 26)
		draw_texture_rect(Estilo.peca("tecla"), placa, false)
		_escrever(tecla, placa.get_center() + Vector2(0, 5), 16, false)


func _escrever(o_que: String, onde: Vector2, tamanho: int, direita: bool) -> void:
	var largura := Estilo.FORTE.get_string_size(o_que, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x
	onde.x -= largura if direita else largura * 0.5
	draw_string_outline(Estilo.FORTE, onde, o_que, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, 6, Color(0.1, 0.03, 0.02, 0.9))
	draw_string(Estilo.FORTE, onde, o_que, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, Estilo.TEXTO if direita else Estilo.OURO)
