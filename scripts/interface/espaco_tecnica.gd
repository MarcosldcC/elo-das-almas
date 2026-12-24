class_name EspacoTecnica
extends Control
## Arma em uso, com a técnica escurecida enquanto recarrega e a reserva em miniatura.

const LADO := 84.0


func _init() -> void:
	custom_minimum_size = Vector2.ONE * LADO
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	draw_texture_rect(Estilo.peca("espaco"), Rect2(Vector2.ZERO, size), false)
	var arma := Jogo.item_em("arma")
	if arma.is_empty() or not is_instance_valid(Jogo.jogador):
		return
	QuadroItem.figura(self, arma, size * 0.5, size.x * 0.28, Itens.RARIDADES[arma.raridade].cor)
	var falta := Jogo.jogador.espera_tecnica
	if falta > 0.0:
		var fracao := clampf(falta / float(Armas.TIPOS[arma.tipo].tecnica.espera), 0.0, 1.0)
		draw_rect(Rect2(12, 12 + (size.y - 24) * (1.0 - fracao), size.x - 24, (size.y - 24) * fracao), Color(0.05, 0.02, 0.03, 0.72))
		_letra(str(ceili(falta)), size * 0.5 + Vector2(0, 9), 26, Estilo.TEXTO)
	var reserva := Jogo.item_em("reserva")
	if not reserva.is_empty():
		draw_circle(Vector2(size.x - 14, 14), 15.0, Color(0.16, 0.06, 0.07, 0.95))
		QuadroItem.figura(self, reserva, Vector2(size.x - 14, 14), 9.0, Itens.RARIDADES[reserva.raridade].cor)
	_letra(Opcoes.nome_da_tecla("tecnica"), Vector2(size.x * 0.5, size.y + 3), 17, Estilo.OURO)


func _letra(texto: String, onde: Vector2, tamanho: int, cor: Color) -> void:
	onde.x -= Estilo.FORTE.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x * 0.5
	draw_string_outline(Estilo.FORTE, onde, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, 7, Color(0.1, 0.03, 0.03, 0.9))
	draw_string(Estilo.FORTE, onde, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, cor)
