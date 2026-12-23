class_name Alma
extends Node3D
## Alma solta por um inimigo derrotado. Some se ninguém a prender a tempo.

const DURACAO := 14.0

var tipo := ""
var _tempo := 0.0
var _nucleo: MeshInstance3D


static func soltar(tipo_criatura: String, posicao: Vector3) -> void:
	var alma := Alma.new()
	alma.tipo = tipo_criatura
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
	_tempo += delta
	_nucleo.position.y = sin(_tempo * 2.4) * 0.14
	_nucleo.scale = Vector3.ONE * (1.0 + sin(_tempo * 6.0) * 0.1) * clampf(DURACAO - _tempo, 0.0, 1.0)
	if _tempo > DURACAO:
		queue_free()


func prender() -> void:
	if not Jogo.prender_alma(tipo):
		return
	Audio.tocar("alma")
	Efeitos.subida(Jogo.jogador, Corpo.COR_ESPECTRAL)
	Jogo.aviso.emit("Alma presa", Criaturas.DADOS[tipo].nome)
	queue_free()
