class_name Alma
extends Node3D
## Alma solta por um inimigo derrotado. Some se ninguém a prender a tempo.

const DURACAO := 20.0
const TENTATIVAS := 3

var tipo := ""
var nivel := 1
var tentativas := TENTATIVAS
var parada := false ## não some enquanto o jogador decide
var _tempo := 0.0
var _nucleo: MeshInstance3D


static func soltar(tipo_criatura: String, nivel_dela: int, posicao: Vector3) -> void:
	var alma := Alma.new()
	alma.tipo = tipo_criatura
	alma.nivel = nivel_dela
	Jogo.mundo.add_child(alma)
	alma.global_position = posicao
	alma.add_to_group("almas")


func _ready() -> void:
	_nucleo = Formas.esfera(0.26, Formas.brilho(Corpo.COR_ESPECTRAL, 4.0), 14)
	add_child(_nucleo)
	var luz := OmniLight3D.new()
	luz.light_color = Corpo.COR_ESPECTRAL
	luz.light_energy = 2.5
	luz.omni_range = 6.0
	add_child(luz)
	var p := Efeitos._particulas(Corpo.COR_ESPECTRAL, 18, 1.2)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.4
	p.gravity = Vector3(0, 1.4, 0)
	add_child(p)
	p.emitting = true


func _process(delta: float) -> void:
	if not parada:
		_tempo += delta
	_nucleo.position.y = sin(_tempo * 2.4) * 0.14
	_nucleo.scale = Vector3.ONE * (1.0 + sin(_tempo * 6.0) * 0.1) * clampf(DURACAO - _tempo, 0.0, 1.0)
	if _tempo > DURACAO:
		queue_free()


## Uma tentativa de captura. Devolve true se a alma cedeu; na última falha ela foge.
func tentar() -> bool:
	tentativas -= 1
	if randf() < Jogo.chance_de_prender(nivel):
		return true
	Audio.tocar("gosma")
	Efeitos.faisca(global_position, Color("ff8a7a"), 20)
	# Resistir a deixa agitada: ela dura mais um pouco para a próxima tentativa.
	_tempo = maxf(_tempo - 4.0, 0.0)
	if tentativas <= 0:
		fugir()
	return false


func fugir() -> void:
	remove_from_group("almas")
	parada = true
	var some := create_tween()
	some.tween_property(self, "position:y", position.y + 7.0, 0.7).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	some.tween_callback(queue_free)
