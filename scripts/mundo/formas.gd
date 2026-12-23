class_name Formas
## Atalhos para criar malhas e materiais simples por código.


static func material(cor: Color, rugosidade := 0.85, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = rugosidade
	m.metallic = metal
	return m


static func brilho(cor: Color, energia := 2.0) -> StandardMaterial3D:
	var m := material(cor)
	m.emission_enabled = true
	m.emission = cor
	m.emission_energy_multiplier = energia
	return m


static func malha(forma: Mesh, m: Material) -> MeshInstance3D:
	var instancia := MeshInstance3D.new()
	instancia.mesh = forma
	instancia.material_override = m
	return instancia


static func caixa(tamanho: Vector3, m: Material) -> MeshInstance3D:
	var forma := BoxMesh.new()
	forma.size = tamanho
	return malha(forma, m)


static func esfera(raio: float, m: Material, lados := 16) -> MeshInstance3D:
	var forma := SphereMesh.new()
	forma.radius = raio
	forma.height = raio * 2.0
	forma.radial_segments = lados
	forma.rings = maxi(4, lados >> 1)
	return malha(forma, m)


static func cilindro(topo: float, base: float, altura: float, m: Material, lados := 8) -> MeshInstance3D:
	var forma := CylinderMesh.new()
	forma.top_radius = topo
	forma.bottom_radius = base
	forma.height = altura
	forma.radial_segments = lados
	forma.rings = 1
	return malha(forma, m)


static func cone(raio: float, altura: float, m: Material, lados := 6) -> MeshInstance3D:
	return cilindro(0.0, raio, altura, m, lados)


static func telhado(tamanho: Vector3, m: Material) -> MeshInstance3D:
	var forma := PrismMesh.new()
	forma.size = tamanho
	return malha(forma, m)
