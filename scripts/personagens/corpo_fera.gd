class_name CorpoFera
extends Corpo
## Animais de quatro ou oito patas, com movimentos próprios.

const FERAS := {
	"lobo": {"pasta": "lobo", "clipes": ["Idle", "Walk", "Gallop", "Gallop_Jump", "Idle_HitReact1", "Death"],
		"parado": "Idle", "andar": "Walk", "correr": "Gallop", "golpe": "Gallop_Jump", "impacto": 0.6, "morte": "Death",
		"passo": 0.95, "galope": 7.5, "escala": 0.46},
	"cervo": {"pasta": "cervo", "clipes": ["Idle", "Gallop", "Attack_Headbutt", "Death"],
		"parado": "Idle", "andar": "Gallop", "correr": "Gallop", "golpe": "Attack_Headbutt", "impacto": 0.52, "morte": "Death",
		"passo": 5.5, "galope": 7.5, "escala": 0.5},
	"aranha": {"pasta": "aranha", "clipes": ["Spider_Idle", "Spider_Walk", "Spider_Jump", "Spider_Death"],
		"parado": "Spider_Idle", "andar": "Spider_Walk", "correr": "Spider_Walk", "golpe": "Spider_Jump", "impacto": 0.6, "morte": "Spider_Death",
		"passo": 2.0, "galope": 3.2, "escala": 0.42},
}

var _anim: AnimationPlayer
var _f := {}
var _ocupado_ate := 0
var _morto := false


func montar(dados: Dictionary) -> void:
	_f = FERAS[dados.fera]
	var modelo: Node3D = (load("res://modelos/criaturas/%s.glb" % dados.fera) as PackedScene).instantiate()
	add_child(modelo)
	modelo.scale = Vector3.ONE * float(_f.escala)
	var esqueleto: Skeleton3D = modelo.find_children("*", "Skeleton3D", true, false)[0]
	_pintar(modelo, dados.get("cores", {}))
	_anim = AnimationPlayer.new()
	modelo.add_child(_anim)
	var arquivos: Array = _f.clipes.map(func(c: String) -> String: return "%s/%s" % [_f.pasta, c])
	_anim.add_animation_library("", Animacoes.biblioteca(_f.pasta, arquivos, esqueleto, modelo))
	for nome: String in [_f.parado, _f.andar, _f.correr]:
		_anim.get_animation(nome).loop_mode = Animation.LOOP_LINEAR
	_anim.play(_f.parado)
	_anim.seek(randf())


func mover(velocidade: float) -> void:
	if _morto or Time.get_ticks_msec() < _ocupado_ate:
		return
	if velocidade < 0.3:
		_anim.play(_f.parado, 0.25)
	elif velocidade < 2.4:
		_anim.play(_f.andar, 0.2, clampf(velocidade / float(_f.passo), 0.6, 2.2))
	else:
		_anim.play(_f.correr, 0.2, clampf(velocidade / float(_f.galope), 0.6, 2.0))


func atacar(_nome: String, prep: float, rec: float) -> void:
	_ocupado_ate = Time.get_ticks_msec() + int((prep + rec * 0.6) * 1000)
	_anim.stop(true)
	_anim.play(_f.golpe, 0.1, _anim.get_animation(_f.golpe).length * float(_f.impacto) / prep)


func morrer() -> void:
	_morto = true
	_anim.play(_f.morte, 0.1)


func _pintar(modelo: Node3D, cores: Dictionary) -> void:
	for no: Node in modelo.find_children("*", "MeshInstance3D", true, false):
		var malha := no as MeshInstance3D
		for i in malha.mesh.get_surface_count():
			var original := malha.mesh.surface_get_material(i) as StandardMaterial3D
			if original == null or not cores.has(original.resource_name):
				continue
			var novo := original.duplicate() as StandardMaterial3D
			var cor: Color = cores[original.resource_name]
			novo.albedo_color = cor
			novo.roughness = 0.85
			if cor.v > 0.97 and cor.s > 0.3:
				novo.emission_enabled = true
				novo.emission = cor
				novo.emission_energy_multiplier = 2.5
			malha.set_surface_override_material(i, novo)
