class_name Trilha
extends Node3D
## Fio de luzes que segue pelas estradas até o objetivo e se apaga sozinho.

const LUZES := 46
const PASSO := 3.4
const DURACAO := 11.0

static var _mapa: AStar2D
static var _mapa_do_reino := -1


static func mostrar(de: Vector2, ate: Vector2) -> void:
	var antiga := Jogo.mundo.get_node_or_null("Trilha")
	if antiga:
		antiga.free()
	var trilha := Trilha.new()
	trilha.name = "Trilha"
	Jogo.mundo.add_child(trilha)
	trilha._acender(caminho(de, ate))
	Audio.tocar("alma", -8.0)


## Pontos do trajeto: até a estrada, por ela, e dela ao destino.
static func caminho(de: Vector2, ate: Vector2) -> PackedVector2Array:
	_montar()
	var linha := PackedVector2Array([de])
	var a := _mapa.get_closest_point(de)
	var b := _mapa.get_closest_point(ate)
	var pela_estrada := _mapa.get_point_path(a, b)
	var direto := de.distance_to(ate)
	if direto > 60.0 and pela_estrada.size() > 1:
		# Não volta para trás só para começar no ponto mais próximo.
		var i := 0
		while i + 1 < pela_estrada.size() and de.distance_to(pela_estrada[i + 1]) < pela_estrada[i].distance_to(pela_estrada[i + 1]):
			i += 1
		linha.append_array(pela_estrada.slice(i))
	linha.append(ate)
	return linha


static func _montar() -> void:
	if _mapa_do_reino == Regioes.reino and _mapa:
		return
	_mapa_do_reino = Regioes.reino
	_mapa = AStar2D.new()
	for estrada: Array in Regioes.estradas():
		var antes := -1
		for p: Vector2 in estrada:
			var perto := _mapa.get_closest_point(p) if _mapa.get_point_count() > 0 else -1
			var id := perto if perto >= 0 and _mapa.get_point_position(perto).distance_to(p) < 6.0 else _mapa.get_available_point_id()
			if not _mapa.has_point(id):
				_mapa.add_point(id, p)
			if antes >= 0 and antes != id:
				_mapa.connect_points(antes, id)
			antes = id


func _acender(linha: PackedVector2Array) -> void:
	var material := Efeitos._material_fagulha(Color("bfe4ff"))
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var forma := QuadMesh.new()
	forma.size = Vector2.ONE * 0.6
	forma.material = material
	var trecho := 0
	var p := linha[0]
	for i in LUZES:
		var falta := PASSO
		while trecho + 1 < linha.size() and p.distance_to(linha[trecho + 1]) < falta:
			falta -= p.distance_to(linha[trecho + 1])
			trecho += 1
			p = linha[trecho]
		if trecho + 1 >= linha.size():
			return
		p = p.move_toward(linha[trecho + 1], falta)
		var luz := MeshInstance3D.new()
		luz.mesh = forma
		luz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(luz)
		luz.position = Vector3(p.x, maxf(Terreno.altura(p), 0.0) + 0.9, p.y)
		luz.scale = Vector3.ONE * 0.01
		var t := luz.create_tween()
		t.tween_interval(i * 0.05)
		t.tween_property(luz, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(luz, "position:y", luz.position.y + 0.35, 1.0).set_trans(Tween.TRANS_SINE)
		t.tween_interval(DURACAO - 3.0)
		t.tween_property(luz, "scale", Vector3.ONE * 0.01, 0.6)
	var fim := create_tween()
	fim.tween_interval(DURACAO + 2.5)
	fim.tween_callback(queue_free)
