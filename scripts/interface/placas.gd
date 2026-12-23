class_name Placas
extends Control
## Nome, nível e vida das criaturas, desenhados na tela sobre a cabeça delas.
##
## Longe: nada. Perto: só o nome. Em luta: nome, nível e barra.

const ALCANCE_NOME := 13.0
const ALCANCE_LUTA := 26.0
const LARGURA := 132.0

var _moldura := Estilo.moldura("barra_fina", 11, 0)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if not is_instance_valid(Jogo.jogador):
		return
	var camera := Jogo.jogador.camera()
	var seres: Array[Criatura] = []
	for no: Node in get_tree().get_nodes_in_group(Combatente.GRUPO):
		var ser := no as Criatura
		if ser and not ser.morto and not ser.chefe:
			seres.append(ser)
	# Os mais próximos são desenhados por último, por cima.
	seres.sort_custom(func(a: Criatura, b: Criatura) -> bool: return _longe(a, camera) > _longe(b, camera))
	for no: Node in get_tree().get_nodes_in_group(Morador.GRUPO):
		_placa_morador(no as Morador, camera)
	for ser in seres:
		_placa(ser, camera)


func _placa_morador(quem: Morador, camera: Camera3D) -> void:
	var topo := quem.global_position + Vector3.UP * (2.12 * quem.corpo.scale.y)
	var longe := topo.distance_to(camera.global_position)
	if longe > ALCANCE_NOME + 4.0 or camera.is_position_behind(topo):
		return
	var alfa := clampf((ALCANCE_NOME + 4.0 - longe) / 3.0, 0.0, 1.0)
	draw_set_transform(camera.unproject_position(topo), 0.0, Vector2.ONE * clampf(1.25 - longe * 0.028, 0.72, 1.05))
	_centro(quem.nome, Vector2(0, -14), 23, Color("ffe2ad"), alfa, Estilo.TITULO)
	_centro(quem.titulo, Vector2(0, 6), 17, Estilo.SUAVE, alfa, Estilo.CORPO)
	draw_set_transform(Vector2.ZERO)


func _longe(ser: Criatura, camera: Camera3D) -> float:
	return ser.global_position.distance_squared_to(camera.global_position)


func _placa(ser: Criatura, camera: Camera3D) -> void:
	var topo := ser.global_position + Vector3.UP * ser.altura_placa()
	var longe := topo.distance_to(camera.global_position)
	var ferido := ser.vida < ser.vida_maxima - 0.5
	var lutando := (ser.em_luta or ferido) and not ser.aliado
	if ser.aliado and not ferido:
		return
	var alcance := ALCANCE_LUTA if lutando else ALCANCE_NOME
	if longe > alcance or camera.is_position_behind(topo):
		return
	var alfa := clampf((alcance - longe) / 3.0, 0.0, 1.0)
	var k := clampf(1.25 - longe * 0.028, 0.72, 1.05)
	draw_set_transform(camera.unproject_position(topo), 0.0, Vector2.ONE * k)
	var cor := _perigo(ser)
	var y := 0.0
	if lutando or (ser.aliado and ferido):
		var caixa := Rect2(-LARGURA * 0.5 + 10, -22, LARGURA, 20)
		draw_style_box(_moldura, caixa)
		var dentro := caixa.grow(-6)
		dentro.position.x += 8
		dentro.size.x -= 8
		var vida := clampf(ser.vida / ser.vida_maxima, 0.0, 1.0)
		draw_texture_rect(Estilo.peca("barra_fina_cheia"), Rect2(dentro.position, Vector2(dentro.size.x * vida, dentro.size.y)), false, (Estilo.MANA if ser.aliado else Estilo.VIDA) * 1.3)
		if ser.aliado:
			draw_set_transform(Vector2.ZERO)
			return
		draw_texture_rect(Estilo.peca("losango"), Rect2(-LARGURA * 0.5 - 14, -34, 44, 44), false)
		_centro(str(ser.nivel), Vector2(-LARGURA * 0.5 + 8, -6), 17, Estilo.TEXTO, alfa, Estilo.FORTE)
		y = -30.0
	_centro(ser.nome, Vector2(6 if lutando else 0, y - 4), 20, cor, alfa, Estilo.TITULO)
	if not lutando and not ser.aliado:
		_centro("%s  ·  nível %d" % [ser.dados.familia, ser.nivel], Vector2(0, y + 15), 16, Estilo.SUAVE, alfa, Estilo.CORPO)
	draw_set_transform(Vector2.ZERO)


## Dourado para o seu nível, vermelho para quem é bem mais forte, cinza para os fracos.
func _perigo(ser: Criatura) -> Color:
	var d := ser.nivel - Jogo.nivel
	if d >= 4:
		return Color("ff7a6a")
	return Color("cfc4b4") if d <= -4 else Color("ffdf9c")


func _centro(o_que: String, onde: Vector2, tamanho: int, cor: Color, alfa: float, fonte: Font) -> void:
	onde.x -= fonte.get_string_size(o_que, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x * 0.5
	draw_string_outline(fonte, onde, o_que, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, 7, Color(0.1, 0.03, 0.03, 0.85 * alfa))
	draw_string(fonte, onde, o_que, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, Color(cor, alfa))
