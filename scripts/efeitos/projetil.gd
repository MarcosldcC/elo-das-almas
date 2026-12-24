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
var _flecha := false
var _atravessa := false
var _critico := 0.0
var _ritmo := VELOCIDADE
var _feridos: Array[Combatente] = []
var ao_ferir := Callable() ## chamado com (rival, dano)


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


## Tiro do jogador: segue a mira, não o alvo.
static func atirar(dono: Combatente, direcao: Vector3, dano: float, cor: Color, flecha: bool, atravessa: bool, alvo: Combatente = null) -> Projetil:
	var orbe := Projetil.new()
	orbe._dono = dono
	orbe._alvo = alvo
	orbe._dano = dano
	orbe._cor = cor
	orbe._flecha = flecha
	orbe._atravessa = atravessa
	orbe._ritmo = 34.0 if flecha else 20.0
	orbe._direcao = direcao.normalized()
	Jogo.mundo.add_child(orbe)
	orbe.global_position = dono.global_position + Vector3.UP * 1.35 + dono.frente() * 0.7
	Audio.tocar("corte" if flecha else "magia", -6.0)
	return orbe


func _ready() -> void:
	if _flecha:
		var haste := Formas.cilindro(0.018, 0.018, 0.85, Formas.material(Color("8a6a44")), 5)
		haste.rotation.x = PI * 0.5
		add_child(haste)
		var ponta := Formas.cone(0.05, 0.16, Formas.brilho(_cor, 1.5), 5)
		ponta.rotation.x = -PI * 0.5
		ponta.position.z = -0.48
		add_child(ponta)
		var rastro := Efeitos._particulas(_cor, 14, 0.25)
		rastro.gravity = Vector3.ZERO
		add_child(rastro)
		rastro.emitting = true
		return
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
		_direcao = _direcao.lerp(ideal, (CURVA if _ritmo == VELOCIDADE else 5.0) * delta).normalized()
	if _flecha:
		look_at(global_position + _direcao, Vector3.UP if absf(_direcao.y) < 0.95 else Vector3.RIGHT)
	global_position += _direcao * _ritmo * delta
	for rival in _dono.rivais():
		if rival in _feridos:
			continue
		if rival.centro().distance_to(global_position) < rival.raio * 1.3 + 0.55:
			var critico := randf() < _critico
			rival.receber_dano(_dano * (1.8 if critico else 1.0), global_position - _direcao, critico)
			if ao_ferir.is_valid():
				ao_ferir.call(rival, _dano)
			if _atravessa:
				_feridos.append(rival)
				continue
			_estourar()
			return
	if global_position.y < Jogo.mundo.altura(Vector2(global_position.x, global_position.z)):
		_estourar()


func _estourar() -> void:
	Efeitos.faisca(global_position, _cor)
	queue_free()
