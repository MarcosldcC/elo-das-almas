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
	"dragao": {"modelo": "res://extras/criaturas/dragao.glb", "pasta": "res://extras/animacoes", "clipes": ["Dragon_Flying", "Dragon_Attack", "Dragon_Death"],
		"parado": "Dragon_Flying", "andar": "Dragon_Flying", "correr": "Dragon_Flying", "golpe": "Dragon_Attack", "impacto": 0.5, "morte": "Dragon_Death",
		"passo": 4.0, "galope": 6.0, "escala": 0.55},
}

var _anim: AnimationPlayer
var _f := {}
var _ocupado_ate := 0
var _morto := false


func montar(dados: Dictionary) -> void:
	_f = FERAS[dados.fera]
	var modelo: Node3D = (load(_f.get("modelo", "res://modelos/criaturas/%s.glb" % dados.fera)) as PackedScene).instantiate()
	add_child(modelo)
	modelo.scale = Vector3.ONE * float(_f.escala)
	var esqueleto: Skeleton3D = modelo.find_children("*", "Skeleton3D", true, false)[0]
	_pintar(modelo, dados.get("cores", {}))
	if dados.fera == "dragao":
		_armar_dragao(esqueleto, dados.cores)
	_anim = AnimationPlayer.new()
	modelo.add_child(_anim)
	var arquivos: Array = _f.clipes.map(func(c: String) -> String: return "%s/%s" % [_f.pasta, c] + (".glb" if String(_f.pasta).begins_with("res://") else ""))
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


## Chifres e crista: tiram o ar de filhote do modelo.
func _armar_dragao(esqueleto: Skeleton3D, cores: Dictionary) -> void:
	var cabeca := -1
	for i in esqueleto.get_bone_count():
		if "head" in esqueleto.get_bone_name(i).to_lower():
			cabeca = i
			break
	if cabeca < 0:
		return
	var suporte := BoneAttachment3D.new()
	esqueleto.add_child(suporte)
	suporte.bone_name = esqueleto.get_bone_name(cabeca)
	var osso := Formas.material((cores.Belly as Color).lerp(Color("e8dcc0"), 0.5), 0.5)
	var brasa := Formas.material((cores.Main as Color).darkened(0.35), 0.7)
	# O osso tem eixos e escala próprios (centésimos): as peças são postas no espaço do modelo.
	var repouso := esqueleto.get_bone_global_rest(cabeca)
	var no: Node = esqueleto
	while no != get_child(0):
		repouso = (no as Node3D).transform * repouso
		no = no.get_parent()
	var volta := repouso.affine_inverse()
	var origem := repouso.origin
	for s: float in [-1.0, 1.0]:
		var antes := origem + Vector3(s * 0.3, 0.52, -0.12)
		for i in 5:
			var rumo := Vector3(s * (0.24 - i * 0.07), 0.2 + i * 0.07, -0.32 + i * 0.03)
			var gomo := Formas.cilindro(0.17 - i * 0.034, 0.2 - i * 0.034, rumo.length() * 1.1, osso, 7)
			suporte.add_child(gomo)
			gomo.transform = volta * Transform3D(Basis(Quaternion(Vector3.UP, rumo.normalized())), antes + rumo * 0.5)
			antes += rumo
	for i in 4:
		var espinho := Formas.cone(0.16 - i * 0.02, 0.75 - i * 0.1, brasa, 5)
		suporte.add_child(espinho)
		espinho.transform = volta * Transform3D(Basis(Vector3.RIGHT, -0.7 - i * 0.25), origem + Vector3(0, 0.78 - i * 0.24, -0.25 - i * 0.2))
