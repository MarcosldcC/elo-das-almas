class_name Projetil
extends Node3D
## Orbe que persegue levemente o alvo e fere quem encostar.

const VELOCIDADE := 11.0
const DURACAO := 3.0
const CURVA := 1.6

var _dono: Combatente
var _alvo: Combatente
var _dano := 0.0
var _direcao := Vector3.FORWARD
var _tempo := 0.0
var _cor := Color.WHITE


static func lancar(dono: Combatente, alvo: Combatente, dano: float, cor: Color, desvio := 0.0) -> void:
	var orbe := Projetil.new()
	orbe._dono = dono
	orbe._alvo = alvo
	orbe._dano = dano
	orbe._cor = cor
	Jogo.mundo.add_child(orbe)
	orbe.global_position = dono.centro() + dono.frente() * (dono.raio + 0.4)
	orbe._direcao = (alvo.centro() - orbe.global_position).normalized().rotated(Vector3.UP, desvio)
	Audio.tocar("magia", -6.0)


func _ready() -> void:
	add_child(Formas.esfera(0.24, Formas.brilho(_cor, 4.0), 10))
	var luz := OmniLight3D.new()
	luz.light_color = _cor
	luz.light_energy = 2.0
	luz.omni_range = 5.0
	add_child(luz)


func _physics_process(delta: float) -> void:
	_tempo += delta
	if _tempo > DURACAO or not is_instance_valid(_dono):
		queue_free()
		return
	if is_instance_valid(_alvo) and not _alvo.morto:
		var ideal := (_alvo.centro() - global_position).normalized()
		_direcao = _direcao.lerp(ideal, CURVA * delta).normalized()
	global_position += _direcao * VELOCIDADE * delta
	for rival in _dono.rivais():
		if rival.centro().distance_to(global_position) < rival.raio + 0.55:
			rival.receber_dano(_dano, global_position - _direcao)
			_estourar()
			return
	if global_position.y < Jogo.mundo.altura(Vector2(global_position.x, global_position.z)):
		_estourar()


func _estourar() -> void:
	Efeitos.faisca(global_position, _cor)
	queue_free()
