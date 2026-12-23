class_name Corpo
extends Node3D
## Parte visual de um personagem. As subclasses decidem como cada gesto aparece.

const COR_ESPECTRAL := Color(0.35, 0.75, 1.0)

var _material_flash: StandardMaterial3D
var _espectral := false


static func criar(dados: Dictionary) -> Corpo:
	var corpo: Corpo
	match dados.corpo:
		"fera": corpo = CorpoFera.new()
		"golem": corpo = CorpoGolem.new()
		_: corpo = CorpoHumano.new()
	corpo.montar(dados)
	corpo.scale = Vector3.ONE * float(dados.get("escala", 1.0))
	return corpo


func montar(_dados: Dictionary) -> void:
	pass


func mover(_velocidade: float) -> void:
	pass


## Toca o golpe de modo que o impacto caia em "prep" segundos.
func atacar(_anim: String, _prep: float, _rec: float) -> void:
	pass


func morrer() -> void:
	pass


func levar_golpe() -> void:
	piscar(Color(1, 0.85, 0.8, 0.75), 0.13)


## Película colorida rápida sobre o corpo inteiro (dano, aviso de golpe).
func piscar(cor: Color, duracao: float) -> void:
	if _material_flash == null:
		_material_flash = _pelicula(cor)
	_material_flash.albedo_color = cor
	_aplicar(_material_flash)
	var volta := create_tween()
	volta.tween_property(_material_flash, "albedo_color:a", 0.0, duracao)
	volta.tween_callback(_restaurar)


## Aparência de alma aliada: azul translúcido e brilhante.
func tornar_espectral() -> void:
	_espectral = true
	_restaurar()


func _restaurar() -> void:
	_aplicar(null)
	if not _espectral:
		return
	var alma := ShaderMaterial.new()
	alma.shader = load("res://sombreadores/espectral.gdshader")
	alma.set_shader_parameter("cor", COR_ESPECTRAL)
	for malha: Node in find_children("*", "MeshInstance3D", true, false):
		(malha as MeshInstance3D).material_override = alma
		(malha as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _aplicar(material: Material) -> void:
	for malha: Node in find_children("*", "MeshInstance3D", true, false):
		(malha as MeshInstance3D).material_overlay = material


func _pelicula(cor: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = cor
	return material
