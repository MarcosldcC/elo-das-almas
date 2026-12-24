class_name ArmasFeitas
## Armas que não existem prontas: lança, karambit, corrente e arco. Ficam ao longo do eixo Y,
## como as outras, com o punho na origem.


static func criar(nome: String) -> Node3D:
	match nome:
		"lanca": return _lanca()
		"karambit": return _karambit()
		"corrente": return Corrente.new()
		_: return _arco()


static func aco() -> StandardMaterial3D:
	return Formas.material(Color("b8bcc6"), 0.28, 0.85)


static func couro() -> StandardMaterial3D:
	return Formas.material(Color("4a2c1e"), 0.9)


static func _lanca() -> Node3D:
	var raiz := Node3D.new()
	var haste := Formas.cilindro(0.02, 0.024, 2.3, Formas.material(Color("5c3c26"), 0.8), 8)
	haste.position.y = 0.45
	raiz.add_child(haste)
	raiz.add_child(_lamina([Vector2(0, 0.42), Vector2(0.062, 0.12), Vector2(0.03, 0.0), Vector2(-0.03, 0.0), Vector2(-0.062, 0.12)], 0.022, Vector3(0, 1.6, 0)))
	var anel := Formas.cilindro(0.034, 0.034, 0.12, Formas.material(Color("b98a4a"), 0.35, 0.8), 8)
	anel.position.y = 1.56
	raiz.add_child(anel)
	var fita := Formas.caixa(Vector3(0.05, 0.26, 0.012), Formas.material(Color("a02a30")))
	fita.position = Vector3(0.04, 1.42, 0)
	fita.rotation.z = 0.25
	raiz.add_child(fita)
	return raiz


## Lâmina em gancho, com anel para o dedo.
static func _karambit() -> Node3D:
	var raiz := Node3D.new()
	var fora: Array[Vector2] = []
	var dentro: Array[Vector2] = []
	for i in 9:
		var f := i / 8.0
		var angulo := lerpf(0.0, 1.9, f)
		var largo := 0.055 * (1.0 - f)
		var centro := Vector2(0.17 - cos(angulo) * 0.17, sin(angulo) * 0.24)
		var normal := Vector2(-cos(angulo), sin(angulo))
		fora.append(centro + normal * largo * 0.6)
		dentro.push_front(centro - normal * largo * 0.6)
	raiz.add_child(_lamina(fora + dentro, 0.016, Vector3(0, 0.07, 0)))
	var punho := Formas.cilindro(0.02, 0.024, 0.15, couro(), 8)
	raiz.add_child(punho)
	var aro := TorusMesh.new()
	aro.inner_radius = 0.018
	aro.outer_radius = 0.032
	var anel := Formas.malha(aro, aco())
	anel.position.y = -0.1
	anel.rotation.x = PI * 0.5
	raiz.add_child(anel)
	return raiz


static func _arco() -> Node3D:
	var raiz := Node3D.new()
	var madeira := Formas.material(Color("6a4026"), 0.6)
	var pontos: Array[Vector3] = []
	for i in 13:
		var f := i / 6.0 - 1.0
		pontos.append(Vector3(0, f * 0.72, -0.24 * f * f + 0.04 + (0.07 if absf(f) > 0.95 else 0.0)))
	for i in 12:
		_vara(raiz, pontos[i], pontos[i + 1], 0.019 - absf(i - 5.5) * 0.0016, madeira)
	_vara(raiz, pontos[0], pontos[12], 0.004, Formas.material(Color("e8e0d0")))
	var punho := Formas.cilindro(0.03, 0.03, 0.16, couro(), 8)
	punho.position.z = 0.04
	raiz.add_child(punho)
	return raiz


static func _vara(raiz: Node3D, a: Vector3, b: Vector3, grosso: float, material: Material) -> void:
	var vara := Formas.cilindro(grosso, grosso, a.distance_to(b) * 1.06, material, 6)
	vara.position = (a + b) * 0.5
	vara.quaternion = Quaternion(Vector3.UP, (b - a).normalized())
	raiz.add_child(vara)


## Chapa com fio: contorno em 2D, engrossado no meio.
static func _lamina(contorno: Array, grosso: float, onde: Vector3) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pontos := PackedVector2Array(contorno)
	var indices := Geometry2D.triangulate_polygon(pontos)
	for lado: float in [1.0, -1.0]:
		for i in range(0, indices.size(), 3):
			for k: int in ([0, 1, 2] if lado > 0 else [0, 2, 1]):
				var p := pontos[indices[i + k]]
				st.set_normal(Vector3(0, 0, lado))
				st.add_vertex(Vector3(p.x, p.y, lado * grosso * 0.5))
	for i in pontos.size():
		var a := pontos[i]
		var b := pontos[(i + 1) % pontos.size()]
		var fora := Vector3((b - a).y, -(b - a).x, 0).normalized()
		for v: Vector3 in [Vector3(a.x, a.y, 0.5), Vector3(b.x, b.y, 0.5), Vector3(b.x, b.y, -0.5), Vector3(a.x, a.y, 0.5), Vector3(b.x, b.y, -0.5), Vector3(a.x, a.y, -0.5)]:
			st.set_normal(fora)
			st.add_vertex(Vector3(v.x, v.y, v.z * grosso))
	var material := aco()
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var no := Formas.malha(st.commit(), material)
	no.position = onde
	return no
