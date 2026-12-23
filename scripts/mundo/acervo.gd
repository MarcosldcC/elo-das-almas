class_name Acervo
## Entrega modelos prontos com o material certo e reaproveita o que já carregou.

const NATUREZA := "res://modelos/natureza/%s.gltf"
const TEXTURAS := "res://texturas/mundo/%s_%s.jpg"
## Nome do material no arquivo -> textura, tamanho em metros, cor.
const SUPERFICIES := {
	"stone": ["castle_wall", 2.6, Color("d9d4cc")], "foot": ["castle_wall", 2.0, Color("c8c0b6")], "cap": ["castle_wall", 2.0, Color("cfc6bb")],
	"monument": ["castle_wall", 2.4, Color("bdb4aa")], "plaster": ["plaster", 2.5, Color("e3d2b8")], "wood": ["planks", 1.6, Color("a8825c")],
	"roof": ["slates", 2.0, Color("9c7466")], "iron": ["iron", 1.0, Color("6a6460")], "bark": ["bark", 1.2, Color("a39080")],
	"dead_tree_trunk": ["bark", 1.4, Color("b09c88")], "painted_wooden_chair_01": ["planks", 1.0, Color("a8825c")], "rock_moss_set_01": ["lichen_rock", 2.0, Color("b5a596")],
	"earth": ["dirt", 2.5, Color("a08a76")], "cloth": ["burlap", 0.8, Color("a83a3a")], "gold": ["iron", 1.0, Color("e0b25a")],
	"reed": ["burlap", 0.5, Color("c9a765")], "wax": ["plaster", 1.0, Color("f0e2c4")], "skin": ["castle_wall", 2.0, Color("9a9088")],
	"verdigris": ["slates", 2.0, Color("7a4a3f")], "bronze": ["iron", 1.0, Color("b98a4a")],
}
const LUZES := {"glow": Color("ffc46b"), "flame": Color("ffa03c"), "brazier_flame": Color("ff9430"), "brazier_coals": Color("ff5a1f"),
	"ember": Color("ff5a1f"), "glyph": Color("8fdcff"), "crystal": Color("9fd8ff"), "veil": Color("8fdcff")}

static var _materiais := {}
static var _malhas := {}


## Material fotografado, projetado pelos três eixos: não depende das coordenadas do modelo.
static func material(textura: String, metros := 2.0, cor := Color.WHITE, metal := 0.0) -> StandardMaterial3D:
	var chave := "%s|%s|%s" % [textura, metros, cor.to_html()]
	if _materiais.has(chave):
		return _materiais[chave]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(TEXTURAS % [textura, "color"])
	m.albedo_color = cor
	m.normal_enabled = true
	m.normal_texture = load(TEXTURAS % [textura, "normal"])
	m.normal_scale = 1.1
	m.roughness = 0.45 if metal > 0.0 else 0.9
	m.metallic = metal
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / metros
	_materiais[chave] = m
	return m


## Modelo de construção ou objeto, já com as superfícies vestidas.
static func modelo(caminho: String) -> Node3D:
	var no: Node3D = (load("res://modelos/%s.glb" % caminho) as PackedScene).instantiate()
	for filho: Node in no.find_children("*", "MeshInstance3D", true, false):
		var malha := filho as MeshInstance3D
		for i in malha.mesh.get_surface_count():
			var original := malha.mesh.surface_get_material(i) as StandardMaterial3D
			if original == null:
				continue
			var nome := original.resource_name
			if LUZES.has(nome):
				malha.set_surface_override_material(i, luz(LUZES[nome]))
			elif SUPERFICIES.has(nome) and original.albedo_texture == null:
				var s: Array = SUPERFICIES[nome]
				malha.set_surface_override_material(i, material(s[0], s[1], s[2], 0.7 if s[0] == "iron" else 0.0))
	return no


static func luz(cor: Color) -> StandardMaterial3D:
	var chave := "luz" + cor.to_html()
	if not _materiais.has(chave):
		_materiais[chave] = Formas.brilho(cor, 3.0)
	return _materiais[chave]


static func malha_natural(nome: String) -> Mesh:
	if not _malhas.has(nome):
		var cena: Node = (load(NATUREZA % nome) as PackedScene).instantiate()
		_malhas[nome] = (cena.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
		cena.free()
	return _malhas[nome]
