class_name Construtor
## Junta muitas caixas em poucas malhas: uma por material. Uma casa inteira vira três desenhos.

var _por_material := {}
var _corpo := StaticBody3D.new()


func caixa(material: Material, tamanho: Vector3, onde: Vector3, giro := Vector3.ZERO, solida := true) -> void:
	var forma := BoxMesh.new()
	forma.size = tamanho
	juntar(material, forma, Transform3D(Basis.from_euler(giro), onde))
	if solida:
		parede(tamanho, onde, giro)


func juntar(material: Material, malha: Mesh, onde: Transform3D) -> void:
	if not _por_material.has(material):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_por_material[material] = st
	(_por_material[material] as SurfaceTool).append_from(malha, 0, onde)


## Só colisão, sem desenho.
func parede(tamanho: Vector3, onde: Vector3, giro := Vector3.ZERO) -> void:
	var forma := BoxShape3D.new()
	forma.size = tamanho
	var dono := _corpo.create_shape_owner(_corpo)
	_corpo.shape_owner_set_transform(dono, Transform3D(Basis.from_euler(giro), onde))
	_corpo.shape_owner_add_shape(dono, forma)


func terminar(pai: Node3D, alcance := 0.0, sombra := true) -> void:
	for material: Material in _por_material:
		var no := Formas.malha((_por_material[material] as SurfaceTool).commit(), material)
		no.visibility_range_end = alcance
		if not sombra:
			no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pai.add_child(no)
	pai.add_child(_corpo)
