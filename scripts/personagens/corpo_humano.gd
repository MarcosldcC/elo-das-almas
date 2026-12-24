class_name CorpoHumano
extends Corpo
## Pessoas e esqueletos: corpo base + peças de roupa + armas nas mãos.

const BASES := "res://modelos/base/%s.glb"
const ROUPAS := "res://modelos/roupas/%s.glb"
const ARMAS := "res://modelos/armas/%s.glb"
const MOVIMENTOS := ["Death01", "Death_Collapse", "Hit_Chest", "Idle_Loop", "Idle_FoldArms_Loop", "Idle_Talking_Loop",
	"Interact", "Consume", "Jog_Fwd_Loop", "Sprint_Loop", "Walk_Loop", "Roll", "Spell_Simple_Shoot", "Sword_Idle",
	"Sword_Combo_A", "Sword_Combo_B", "Sword_Combo_C", "Sword_Slam", "Sword_Lunge", "Sword_Sweep", "Sword_Attack",
	"Spin_Whirlwind_Loop", "Leap", "Chop", "Zombie_Walk_Loop", "Zombie_Idle_Loop", "Throw"]
## Movimentos da pasta extras, somados na mesma biblioteca.
const EXTRAS := ["Claw_Lunge", "Shield_Bash", "Shield_Block", "Shield_Idle_Loop", "Punch_Cross", "Punch_Jab", "Sword_Block", "Sword_Dash", "Spin_Twohand_Loop",
	"Spin_Low_Loop", "Sword_Slam_Charged", "Zombie_Scratch", "Victory_Cheer", "High_Wave", "Crouch_Idle_Loop"]
## Ponto do impacto em cada golpe, em fração da duração.
const IMPACTO := {
	"Sword_Combo_A": 0.18, "Sword_Combo_B": 0.16, "Sword_Combo_C": 0.345, "Sword_Slam": 0.245, "Sword_Lunge": 0.3,
	"Sword_Sweep": 0.64, "Sword_Attack": 0.3, "Spell_Simple_Shoot": 0.35, "Chop": 0.8, "Spin_Whirlwind": 0.5,
	"Leap": 0.6, "Throw": 0.28, "Claw_Lunge": 0.35, "Shield_Bash": 0.35, "Punch_Cross": 0.3, "Punch_Jab": 0.3, "Sword_Dash": 0.4, "Spin_Twohand": 0.5,
	"Spin_Low": 0.5, "Sword_Slam_Charged": 0.5, "Zombie_Scratch": 0.4, "Atirar": 0.6,
}
## Velocidade do chão (m/s) em que cada passada não escorrega.
const PASSADA := {"Walk": 1.5, "Jog_Fwd": 5.6, "Sprint": 8.4, "Zombie_Walk": 1.3}

var _anim: AnimationPlayer
var _esqueleto: Skeleton3D
var _parado := "Idle"
var _andar := "Walk"
var _correr := "Jog_Fwd"
var _morte := "Death01"
var _ocupado_ate := 0
var _morto := false
var _suportes: Array[BoneAttachment3D] = []


func montar(dados: Dictionary) -> void:
	var base: String = dados.base
	var modelo: Node3D = (load(BASES % base) as PackedScene).instantiate()
	add_child(modelo)
	_parado = dados.get("parado", _parado)
	_andar = dados.get("andar", _andar)
	_correr = dados.get("correr", _correr)
	_morte = dados.get("morte", _morte)
	_esqueleto = modelo.find_children("*", "Skeleton3D", true, false)[0]
	for roupa: String in dados.get("roupas", {}):
		_vestir(roupa, dados.roupas[roupa], dados)
	for mao: String in ["r", "l"]:
		for arma: String in dados.get("mao_" + mao, []):
			_empunhar(mao, arma)
	_anim = AnimationPlayer.new()
	modelo.add_child(_anim)
	var ossatura := "esqueleto" if base == "skeleton" else base
	var arquivos: Array = ["humanoid", "combat"] if base == "skeleton" else MOVIMENTOS.map(func(m: String) -> String: return "universal/" + m) + EXTRAS.map(func(m: String) -> String: return "res://extras/animacoes/%s.glb" % m)
	_anim.add_animation_library("", Animacoes.biblioteca(ossatura, arquivos, _esqueleto, modelo))
	Poses.acrescentar(_anim.get_animation_library(""), _esqueleto, modelo)
	_anim.play(_parado)
	_anim.seek(randf() * 1.5)


func mover(velocidade: float) -> void:
	if _morto or Time.get_ticks_msec() < _ocupado_ate:
		return
	if velocidade < 0.3:
		_anim.play(_parado, 0.25)
		return
	var anim := _andar if velocidade < 2.6 else (_correr if velocidade < 7.4 else "Sprint")
	_anim.play(anim, 0.2, clampf(velocidade / float(PASSADA[anim]), 0.7, 1.8))


## Dentro d'água: braçadas quando avança, pedaladas quando para.
func nadar(velocidade: float) -> void:
	if _morto or not _anim.has_animation("Nadar"):
		return
	if velocidade > 0.4:
		_anim.play("Nadar", 0.3, clampf(velocidade / 3.4, 0.7, 1.5))
	else:
		_anim.play("Boiar", 0.4)


func cavalgar(velocidade: float) -> void:
	if not _morto:
		_anim.play("Cavalgar", 0.2, clampf(velocidade / 9.0, 0.15, 1.6))


func atacar(anim: String, prep: float, rec: float) -> void:
	var fracao: float = IMPACTO.get(anim, 0.4)
	gesto(anim, _anim.get_animation(anim).length * fracao / prep, prep + rec * 0.75)


## Toca um gesto único e segura o andar por "trava" segundos.
func gesto(anim: String, ritmo := 1.0, trava := 0.5) -> void:
	if _morto or not _anim.has_animation(anim):
		return
	_ocupado_ate = Time.get_ticks_msec() + int(trava * 1000 / maxf(Engine.time_scale, 0.1))
	if _anim.current_animation == anim:
		_anim.stop(true)
	_anim.play(anim, 0.09, ritmo)


func morrer() -> void:
	gesto(_morte, 1.0, 1.0)
	_morto = true


func reviver() -> void:
	_morto = false
	_ocupado_ate = 0
	_anim.play(_parado)


## Troca o que está nas mãos. Uma lista vazia deixa a mão livre.
func empunhar(direita: String, esquerda: String) -> void:
	for suporte in _suportes:
		suporte.queue_free()
	_suportes.clear()
	for par: Array in [["r", direita], ["l", esquerda]]:
		if par[1] != "":
			_empunhar(par[0], par[1])


func mostrar_armas(visiveis: bool) -> void:
	for suporte in _suportes:
		suporte.visible = visiveis


func trocar_tecido(tecido: String) -> void:
	for malha: Node in _esqueleto.find_children("*", "MeshInstance3D", true, false):
		var peca := malha as MeshInstance3D
		for i in peca.mesh.get_surface_count():
			var original := peca.mesh.surface_get_material(i)
			if original and original.resource_name == "MI_Ranger":
				var novo := peca.get_surface_override_material(i) as StandardMaterial3D
				if novo:
					novo.albedo_texture = load("res://texturas/roupas/%s.png" % tecido)


## Segura uma pose enquanto durar: guarda erguida, mira.
func manter(anim: String) -> void:
	if not _morto and _anim.has_animation(anim) and Time.get_ticks_msec() >= _ocupado_ate:
		_anim.play(anim, 0.12)


## Copia as peças pedidas do arquivo de roupa para o esqueleto deste corpo.
func _vestir(arquivo: String, pecas: Array, dados: Dictionary) -> void:
	var fonte: Node = (load(ROUPAS % arquivo) as PackedScene).instantiate()
	for malha: Node in fonte.find_children("*", "MeshInstance3D", true, false):
		if not pecas.is_empty() and not String(malha.name) in pecas:
			continue
		var peca := MeshInstance3D.new()
		peca.name = malha.name
		peca.mesh = (malha as MeshInstance3D).mesh
		peca.skin = _casar_ossos((malha as MeshInstance3D).skin)
		_esqueleto.add_child(peca)
		peca.skeleton = NodePath("..")
		_tingir(peca, arquivo, dados)
	fonte.free()


## O importador renomeia um osso quando ele tem o mesmo nome de uma malha ("Head").
func _casar_ossos(pele: Skin) -> Skin:
	var ajustada := pele
	for i in pele.get_bind_count():
		var osso := pele.get_bind_name(i)
		if osso == "" or _esqueleto.find_bone(osso) >= 0:
			continue
		for b in _esqueleto.get_bone_count():
			if String(_esqueleto.get_bone_name(b)).trim_suffix("_2").trim_suffix("2").to_lower() == String(osso).to_lower():
				if ajustada == pele:
					ajustada = pele.duplicate() as Skin
				ajustada.set_bind_name(i, _esqueleto.get_bone_name(b))
	return ajustada


func _tingir(peca: MeshInstance3D, arquivo: String, dados: Dictionary) -> void:
	for i in peca.mesh.get_surface_count():
		var original := peca.mesh.surface_get_material(i) as StandardMaterial3D
		if original == null:
			continue
		var nome := original.resource_name
		var novo := original.duplicate() as StandardMaterial3D
		if nome == "MI_Ranger" and dados.has("tecido"):
			novo.albedo_texture = load("res://texturas/roupas/%s.png" % dados.tecido)
			novo.albedo_color = dados.get("tinta", Color.WHITE)
		elif nome == "MI_Peasant":
			novo.vertex_color_use_as_albedo = false
			novo.albedo_color = Color("e8d3b4")
		elif nome.begins_with("MI_Hair"):
			novo.albedo_color = dados.get("cabelo", Color("3a2a22"))
		elif arquivo.ends_with("headgear"):
			novo.albedo_color = dados.get("metal", Color("d9a441"))
			novo.metallic = 0.9
			novo.roughness = 0.3
		else:
			continue
		peca.set_surface_override_material(i, novo)


func _empunhar(mao: String, arma: String) -> void:
	var osso := "hand_" + mao
	if _esqueleto.find_bone(osso) < 0:
		osso = "DEF-hand." + mao.to_upper()
	var suporte := BoneAttachment3D.new()
	_esqueleto.add_child(suporte)
	suporte.bone_name = osso
	var lado := 1.0 if mao == "r" else -1.0
	# Nomes com * são armas feitas por código.
	var item: Node3D = ArmasFeitas.criar(arma.trim_prefix("*")) if arma.begins_with("*") else (load(ARMAS % arma) as PackedScene).instantiate()
	item.name = arma.trim_prefix("*") + "_" + mao
	item.transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(80.5), lado * PI * 0.5, 0), EULER_ORDER_XYZ), Vector3(-0.031 * lado, 0.104, -0.004))
	suporte.add_child(item)
	_suportes.append(suporte)
