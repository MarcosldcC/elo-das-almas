class_name Corrente
extends Node3D
## Corrente com uma lâmina em cada ponta. Parada, pende enrolada; no golpe, estica e varre em arco.

const ELOS := 16
const FOLGA := 0.13

var _elos: Array[Node3D] = []
var _pontas: Array[Node3D] = []
var _solta := 0.0 ## 0 enrolada, 1 esticada
var _angulo := 0.0
var _giro := 0.0
var _alcance := 4.4


func _ready() -> void:
	var ferro := Formas.material(Color("8a8c96"), 0.35, 0.85)
	var aro := TorusMesh.new()
	aro.inner_radius = 0.022
	aro.outer_radius = 0.045
	aro.rings = 8
	aro.ring_segments = 5
	for i in ELOS:
		var elo := Formas.malha(aro, ferro)
		elo.top_level = true
		add_child(elo)
		_elos.append(elo)
	for i in 2:
		var ponta := ArmasFeitas._lamina([Vector2(0, 0.38), Vector2(0.07, 0.1), Vector2(0.025, 0.0), Vector2(-0.025, 0.0), Vector2(-0.05, 0.14)], 0.02, Vector3.ZERO)
		ponta.top_level = true
		add_child(ponta)
		_pontas.append(ponta)


## Varre do ângulo inicial ao final em volta de quem segura.
func varrer(guinada: float, abertura: float, alcance: float, tempo: float) -> void:
	_alcance = alcance
	_angulo = guinada - abertura
	var t := create_tween()
	t.tween_property(self, "_solta", 1.0, tempo * 0.4)
	t.parallel().tween_property(self, "_angulo", guinada + abertura, tempo)
	t.tween_property(self, "_solta", 0.0, 0.2)


func _process(delta: float) -> void:
	_giro += delta
	var mao := global_position
	var direcao := Vector3(sin(_angulo), 0.0, cos(_angulo))
	var antes := mao
	for i in ELOS:
		var f := float(i + 1) / ELOS
		# Enrolada: duas voltas frouxas penduradas da mão.
		var solto := mao + Vector3(sin(f * TAU * 1.5) * 0.12, -f * 0.55, cos(f * TAU * 1.5) * 0.12)
		var preso := mao + direcao * _alcance * f + Vector3.UP * sin(f * PI) * 0.15
		var onde := solto.lerp(preso, _solta)
		_elos[i].global_position = onde
		_orientar(_elos[i], onde - antes, i * PI * 0.5)
		antes = onde
	_pontas[0].global_position = antes
	_orientar(_pontas[0], antes - _elos[ELOS - 2].global_position, 0.0)
	# A segunda lâmina fica na outra ponta, junto da mão.
	_pontas[1].global_position = mao + Vector3.DOWN * 0.04
	_orientar(_pontas[1], -(antes - mao) + Vector3.UP * 0.01, 0.0)


func _orientar(no: Node3D, rumo: Vector3, giro: float) -> void:
	if rumo.length_squared() < 0.00001:
		return
	var base := Basis(Quaternion(Vector3.UP, rumo.normalized())) if rumo.normalized().y > -0.999 else Basis(Vector3.RIGHT, PI)
	no.global_basis = base * Basis(Vector3.UP, giro)
	no.visible = is_visible_in_tree()
