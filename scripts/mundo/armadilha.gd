class_name Armadilha
extends Node3D
## Lanças que sobem do chão de tempos em tempos. O chão brilha pouco antes.

const CICLO := 3.2
const AVISO := 0.8
const RAIO := 1.7

var dano := 10.0
var atraso := 0.0
var _lancas: Node3D
var _marca: MeshInstance3D
var _tempo := 0.0
var _feriu := false


func _ready() -> void:
	_tempo = atraso
	_marca = Efeitos._disco(RAIO, Color(1.0, 0.3, 0.15, 0.08))
	_marca.position.y = 0.03
	add_child(_marca)
	_lancas = Node3D.new()
	add_child(_lancas)
	var ferro := Acervo.material("iron", 1.0, Color("8a8480"), 0.7)
	for x in 4:
		for z in 4:
			var ponta := Formas.cone(0.07, 1.3, ferro, 5)
			ponta.position = Vector3((x - 1.5) * 0.75, 0.65, (z - 1.5) * 0.75)
			ponta.visibility_range_end = 60.0
			_lancas.add_child(ponta)
	_lancas.position.y = -1.4


func _physics_process(delta: float) -> void:
	_tempo = fposmod(_tempo + delta, CICLO)
	var sobe := _tempo > CICLO - 0.9
	var avisa := _tempo > CICLO - 0.9 - AVISO and not sobe
	(_marca.material_override as StandardMaterial3D).albedo_color.a = 0.4 if avisa else 0.1
	_lancas.position.y = move_toward(_lancas.position.y, 0.0 if sobe else -1.4, delta * (14.0 if sobe else 3.0))
	if not sobe:
		_feriu = false
		return
	if _feriu:
		return
	_feriu = true
	for no: Node in get_tree().get_nodes_in_group(Combatente.GRUPO):
		var quem := no as Combatente
		if quem and not quem.morto and Vector2(quem.global_position.x - global_position.x, quem.global_position.z - global_position.z).length() < RAIO:
			quem.receber_dano(dano, global_position, false, 3.0)
