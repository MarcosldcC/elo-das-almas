class_name Pecas
## Peças da pasta extras, com materiais acertados. Mesma ideia de Acervo.modelo().

const CORES := {"Marble": Color("d8d0c4"), "Stone": Color("8a8480"), "bone": Color("d8ccb0"), "Bag": Color("a8865c"), "Gold": Color("ffc53d"), "Grey": Color("6a6870"), "Pink": Color("ff7ab0"),
	"DarkMetal": Color("3a3634"), "White": Color("f0e4d4"), "LightRed": Color("c84a3a")}

static var _prontos := {}


static func criar(nome: String) -> Node3D:
	var no: Node3D = (load("res://extras/pecas/%s.glb" % nome) as PackedScene).instantiate()
	for filho: Node in no.find_children("*", "MeshInstance3D", true, false):
		var malha := filho as MeshInstance3D
		for i in malha.mesh.get_surface_count():
			var original := malha.mesh.surface_get_material(i) as StandardMaterial3D
			if original == null:
				continue
			# O osso gigante vem laranja no atlas de cores do pacote.
			var novo := (Formas.material(Color("d8ccb0")) as Material) if nome == "giant_ribs" else _material(original)
			if novo:
				malha.set_surface_override_material(i, novo)
	return no


static func _material(original: StandardMaterial3D) -> Material:
	var nome := original.resource_name
	if _prontos.has(nome):
		return _prontos[nome]
	var novo: Material
	if Acervo.LUZES.has(nome) or nome == "Fire":
		novo = Acervo.luz(Acervo.LUZES.get(nome, Color("ff9430")))
	elif Acervo.SUPERFICIES.has(nome):
		var s: Array = Acervo.SUPERFICIES[nome]
		novo = Acervo.material(s[0], s[1], s[2], 0.7 if s[0] == "iron" else 0.0)
	elif nome == "void":
		novo = Formas.material(Color("08060a"))
	elif CORES.has(nome):
		novo = Formas.material(CORES[nome], 0.4 if nome == "Gold" else 0.85, 0.8 if nome in ["Gold", "DarkMetal"] else 0.0)
	else:
		return null
	_prontos[nome] = novo
	return novo
