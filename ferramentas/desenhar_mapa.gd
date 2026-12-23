extends SceneTree
## Pinta o mapa do reino a partir das fórmulas do relevo.
## Uso: godot --headless --path . -s ferramentas/desenhar_mapa.gd
## Rode de novo sempre que mudar Regioes ou Terreno.

const LADO := 2048
const DESTINO := "res://sombreadores/imagens/mapa.webp"

var _metros := 4900.0 / LADO
var _linhas := []


func _init() -> void:
	Terreno.preparar()
	for lugar in Lugares.escolher():
		Terreno.aplainar(lugar.centro, lugar.raio)
	_linhas.resize(LADO)
	var tarefa := WorkerThreadPool.add_group_task(_pintar, LADO)
	WorkerThreadPool.wait_for_group_task_completion(tarefa)
	var dados := PackedByteArray()
	for linha: PackedByteArray in _linhas:
		dados.append_array(linha)
	Image.create_from_data(LADO, LADO, false, Image.FORMAT_RGB8, dados).save_webp(DESTINO, true, 0.86)
	print("mapa pronto")
	quit()


func _pintar(y: int) -> void:
	var linha := PackedByteArray()
	var r := Regioes.ruido()
	var antes := Terreno.altura(_ponto(-1, y))
	for x in LADO:
		var p := _ponto(x, y)
		var h := Terreno.altura(p)
		var cor := Color("7d5a36").lerp(Color("8f6b40"), r.get_noise_2dv(p * 0.2) + 0.5)
		var mata := smoothstep(-0.1, 0.25, r.get_noise_2dv(p * 0.55 + Vector2(40, 7)))
		var copa := smoothstep(-0.1, 0.25, r.get_noise_2dv(p * 9.0))
		var folha := Color("a85a28").lerp(Color("c78a3a"), r.get_noise_2dv(p * 0.3) + 0.5)
		var especie := r.get_noise_2dv(p * 0.3 + Vector2(200, 0)) - (0.2 if p.distance_to(Regioes.LAGO) < 520.0 else 0.0)
		folha = folha.lerp(Color("5a4030"), smoothstep(0.12, 0.28, especie)).lerp(Color("d8a940"), smoothstep(-0.12, -0.28, especie))
		folha = folha.lerp(Color("5a4030"), 1.0 - smoothstep(560.0, 680.0, p.distance_to(Regioes.TRONO)))
		var tinta := Terreno.superficie(p)
		cor = cor.lerp(folha.darkened(0.35 * (1.0 - copa)), mata * 0.8)
		cor = cor.lerp(Color("8b8078"), Terreno.terra_morta(p) * 0.75)
		cor = cor.lerp(Color("332b2a"), tinta.g)
		cor = cor.lerp(Color("6a6059"), smoothstep(55.0, 90.0, h))
		cor = cor.lerp(Color("dfe2ea"), smoothstep(110.0, 160.0, h))
		var luz := clampf(1.0 + (h - antes) / _metros * 0.55, 0.6, 1.35)
		cor = Color(cor.r * luz, cor.g * luz, cor.b * luz)
		if h < Terreno.NIVEL_AGUA:
			cor = Color("4f6f8f").lerp(Color("24405f"), clampf(-h / 5.0, 0, 1))
		elif Terreno.na_lava(p, 1.0):
			cor = Color("ff7a2a")
		var estrada := Terreno.distancia_da_estrada(p)
		if h > -0.2 or _na_ponte(p):
			cor = cor.lerp(Color("e8cf9a"), 1.0 - smoothstep(4.0, 7.0, estrada))
		antes = h
		linha.append_array([int(clampf(cor.r, 0, 1) * 255), int(clampf(cor.g, 0, 1) * 255), int(clampf(cor.b, 0, 1) * 255)])
	_linhas[y] = linha


func _na_ponte(p: Vector2) -> bool:
	return Regioes.PONTES.any(func(ponte: Array) -> bool: return p.distance_to(ponte[0]) < 32.0)


func _ponto(x: int, y: int) -> Vector2:
	return (Vector2(x, y) + Vector2(0.5, 0.5) - Vector2.ONE * LADO * 0.5) * _metros
