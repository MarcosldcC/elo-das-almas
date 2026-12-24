class_name Morador
extends Node3D
## Personagem do Refúgio com quem Kaion conversa.

const GRUPO := "moradores"

var nome := ""
var titulo := ""
var corpo: Corpo
var papel := ""
var rota: Array[Vector2] = []
var _passo := 0
var _parada := 0.0


static func novo(nome_morador: String, titulo: String, dados: Dictionary) -> Morador:
	var morador := Morador.new()
	morador.nome = nome_morador
	morador.corpo = Corpo.criar(dados)
	morador.add_child(morador.corpo)
	morador.titulo = titulo
	morador.add_to_group(GRUPO)
	return morador


func _process(delta: float) -> void:
	if not is_instance_valid(Jogo.jogador):
		return
	var d := Jogo.jogador.global_position - global_position
	var perto := Vector2(d.x, d.z).length()
	if perto > 90.0:
		return
	if perto < 4.5 or (rota.is_empty() and perto < 7.0):
		corpo.rotation.y = lerp_angle(corpo.rotation.y, atan2(d.x, d.z) - rotation.y, 4.0 * delta)
		corpo.mover(0.0)
	elif not rota.is_empty():
		_passear(delta)


## Dá voltas na praça, parando de vez em quando.
func _passear(delta: float) -> void:
	if _parada > 0.0:
		_parada -= delta
		corpo.mover(0.0)
		return
	var eu := Vector2(global_position.x, global_position.z)
	var alvo := rota[_passo]
	if eu.distance_to(alvo) < 0.4:
		_passo = (_passo + 1) % rota.size()
		_parada = randf_range(1.5, 7.0)
		return
	var novo := eu.move_toward(alvo, 1.4 * delta)
	global_position = Vector3(novo.x, Terreno.altura(novo), novo.y)
	corpo.rotation.y = lerp_angle(corpo.rotation.y, atan2(alvo.x - eu.x, alvo.y - eu.y), 5.0 * delta)
	corpo.mover(1.4)
