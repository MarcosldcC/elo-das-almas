class_name Morador
extends Node3D
## Personagem do Refúgio com quem Kaion conversa.

const GRUPO := "moradores"

var nome := ""
var titulo := ""
var corpo: Corpo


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
	if Vector2(d.x, d.z).length() < 7.0:
		corpo.rotation.y = lerp_angle(corpo.rotation.y, atan2(d.x, d.z) - rotation.y, 4.0 * delta)
