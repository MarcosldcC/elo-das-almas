class_name Clima
extends Node3D
## Tempo de Umbraval: limpo, nublado, neblina, chuva, tempestade com raios e cinzas.

const DURACAO := Vector2(110.0, 210.0)
const TRANSICAO := 14.0
const TAXA := 22050
## nuvem = quanto o céu fecha; sol = luz direta; nevoa = densidade; gotas = quanto chove; vento = força do ruído.
const TEMPOS := {
	"limpo": {"nome": "", "nuvem": 0.0, "sol": 1.0, "nevoa": 0.0009, "gotas": 0.0, "cinza": 0.0, "tom": Color("b9bccb")},
	"nublado": {"nome": "Nuvens fecham o céu", "nuvem": 0.75, "sol": 0.55, "nevoa": 0.0016, "gotas": 0.0, "cinza": 0.0, "tom": Color("a9abb6")},
	"neblina": {"nome": "Neblina: os inimigos enxergam menos", "nuvem": 0.6, "sol": 0.45, "nevoa": 0.012, "gotas": 0.0, "cinza": 0.0, "tom": Color("b6b2ae")},
	"chuva": {"nome": "Chuva: criaturas de fogo enfraquecem", "nuvem": 0.9, "sol": 0.35, "nevoa": 0.0036, "gotas": 0.6, "cinza": 0.0, "tom": Color("8d929f")},
	"tempestade": {"nome": "Tempestade: saia de onde o raio vai cair", "nuvem": 1.0, "sol": 0.18, "nevoa": 0.005, "gotas": 1.0, "cinza": 0.0, "tom": Color("6f7484")},
	"cinzas": {"nome": "Chuva de cinzas", "nuvem": 0.85, "sol": 0.4, "nevoa": 0.006, "gotas": 0.0, "cinza": 1.0, "tom": Color("8a6f66")},
}
## O que pode acontecer perto de cada região, na ordem de Regioes.LISTA.
const COSTUMES := [
	["limpo", "limpo", "nublado", "chuva"], ["limpo", "nublado", "chuva", "neblina", "tempestade"], ["neblina", "chuva", "nublado", "limpo", "tempestade"],
	["neblina", "nublado", "tempestade", "chuva"], ["cinzas", "cinzas", "nublado"], ["tempestade", "nublado", "limpo", "chuva"],
]
const DANO_RAIO := 0.22 ## fração da vida máxima
const RAIO_DO_RAIO := 3.4

var atual := "limpo"
var _ambiente: Environment
var _sol: DirectionalLight3D
var _ceu: ShaderMaterial
var _energia_sol := 1.0
var _estado := {}
var _de := {}
var _passou := TRANSICAO
var _falta := 70.0
var _proximo_raio := 6.0
var _clarao := 0.0
var _chuva: GPUParticles3D
var _cinzas: GPUParticles3D
var _som_chuva: AudioStreamPlayer
var _som_trovao: AudioStreamPlayer


static func novo(ambiente: Environment, sol: DirectionalLight3D) -> Clima:
	var clima := Clima.new()
	clima._ambiente = ambiente
	clima._sol = sol
	clima._energia_sol = sol.light_energy
	clima._ceu = ambiente.sky.sky_material
	return clima


func _ready() -> void:
	_estado = (TEMPOS.limpo as Dictionary).duplicate()
	_chuva = _precipitacao(2600, 0.75, Vector2(0.018, 0.62), Color(0.72, 0.78, 0.9, 0.34), Vector3(1.6, -26.0, 0.6), 14.0)
	_cinzas = _precipitacao(700, 7.0, Vector2(0.05, 0.05), Color(0.36, 0.32, 0.31, 0.85), Vector3(0.6, -1.5, 0.3), 9.0)
	_som_chuva = _tocador(_gerar_chuva(), true)
	_som_trovao = _tocador(_gerar_trovao(), false)
	_pintar()


func chovendo() -> bool:
	return float(_estado.gotas) > 0.3


## Multiplica o alcance da visão dos inimigos.
func visibilidade() -> float:
	return 0.6 if atual == "neblina" else (0.8 if atual == "tempestade" else 1.0)


func mudar(tempo: String) -> void:
	if tempo == atual:
		return
	atual = tempo
	_de = _estado.duplicate()
	_passou = 0.0
	_falta = randf_range(DURACAO.x, DURACAO.y)
	if TEMPOS[tempo].nome != "" and is_instance_valid(Jogo.jogador) and not Jogo.bloqueado:
		var partes := String(TEMPOS[tempo].nome).split(": ")
		Jogo.aviso.emit(partes[0], partes[1].left(1).to_upper() + partes[1].substr(1) if partes.size() > 1 else "")


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera:
		global_position = camera.global_position + Vector3.UP * 7.0 - camera.global_basis.z * Vector3(5, 0, 5)
	_falta -= delta
	if _falta <= 0.0:
		_falta = randf_range(DURACAO.x, DURACAO.y)
		var onde := Vector2(global_position.x, global_position.z)
		var costume: Array = COSTUMES[Regioes.indice_mais_proximo(onde)]
		mudar(costume.pick_random())
	if _passou < TRANSICAO:
		_passou += delta
		var k := smoothstep(0.0, TRANSICAO, _passou)
		for chave: String in ["nuvem", "sol", "nevoa", "gotas", "cinza"]:
			_estado[chave] = lerpf(_de[chave], TEMPOS[atual][chave], k)
		_estado.tom = (_de.tom as Color).lerp(TEMPOS[atual].tom, k)
		_pintar()
	if atual == "tempestade":
		_proximo_raio -= delta
		if _proximo_raio <= 0.0:
			_proximo_raio = randf_range(5.0, 13.0)
			_relampejar()
	if _clarao > 0.0:
		_clarao = maxf(_clarao - delta * 3.2, 0.0)
		_ceu.set_shader_parameter("clarao", _clarao)
		_ambiente.ambient_light_energy = _luz_ambiente() + _clarao * 1.6


func _luz_ambiente() -> float:
	return lerpf(1.15, 0.85, _estado.nuvem)


func _pintar() -> void:
	_sol.light_energy = _energia_sol * float(_estado.sol)
	_ambiente.fog_density = _estado.nevoa
	_ambiente.fog_light_color = _estado.tom
	_ambiente.fog_sky_affect = clampf(float(_estado.nevoa) * 45.0, 0.05, 0.75)
	_ambiente.ambient_light_energy = _luz_ambiente()
	_ceu.set_shader_parameter("fechado", _estado.nuvem)
	for par: Array in [[_chuva, _estado.gotas], [_cinzas, _estado.cinza]]:
		var p: GPUParticles3D = par[0]
		p.amount_ratio = maxf(par[1], 0.01)
		p.visible = par[1] > 0.02
		p.emitting = p.visible
	_som_chuva.volume_db = linear_to_db(maxf(float(_estado.gotas) * 0.5, 0.0001))
	if float(_estado.gotas) > 0.02 and not _som_chuva.playing:
		_som_chuva.play()
	elif float(_estado.gotas) <= 0.02 and _som_chuva.playing:
		_som_chuva.stop()


# --- Raios ----------------------------------------------------------------------------

## Clarão no céu; um em cada três cai perto do jogador, com aviso no chão.
func _relampejar() -> void:
	if randf() < 0.34 and is_instance_valid(Jogo.jogador) and not Jogo.bloqueado and not Jogo.jogador.morto:
		var eu := Jogo.jogador.global_position
		var p := Vector2(eu.x, eu.z) + Vector2.from_angle(randf() * TAU) * randf_range(0.0, 9.0)
		var alvo := Jogo.mundo.no_chao(p)
		alvo.y = maxf(alvo.y, Terreno.NIVEL_AGUA)
		Efeitos.aviso_circular(alvo, RAIO_DO_RAIO, 1.3)
		await get_tree().create_timer(1.3).timeout
		_cair(alvo)
	_clarao = randf_range(0.6, 1.0)
	await get_tree().create_timer(randf_range(0.1, 1.4)).timeout
	_som_trovao.pitch_scale = randf_range(0.75, 1.15)
	_som_trovao.play()


func _cair(alvo: Vector3) -> void:
	_clarao = 1.0
	var material := Efeitos._material_luz(Color(0.8, 0.88, 1.0, 0.95))
	var de := alvo + Vector3(randf_range(-9, 9), 46.0, randf_range(-9, 9))
	for i in 9:
		var ate := de.lerp(alvo, 1.0 / (9 - i)) + (Vector3(randf_range(-1.6, 1.6), 0, randf_range(-1.6, 1.6)) if i < 8 else Vector3.ZERO)
		var trecho := Formas.cilindro(0.09, 0.09, de.distance_to(ate), material, 5)
		Jogo.mundo.add_child(trecho)
		trecho.global_position = (de + ate) * 0.5
		trecho.quaternion = Quaternion(Vector3.UP, (ate - de).normalized())
		var some := trecho.create_tween()
		some.tween_interval(0.16)
		some.tween_callback(trecho.queue_free)
		de = ate
	Efeitos.impacto(alvo, RAIO_DO_RAIO, Color("cfe0ff"))
	for no: Node in get_tree().get_nodes_in_group(Combatente.GRUPO):
		var quem := no as Combatente
		if quem and not quem.morto and quem.global_position.distance_to(alvo) < RAIO_DO_RAIO + quem.raio:
			quem.receber_dano(minf(quem.vida_maxima * DANO_RAIO, 400.0), alvo)


# --- Peças ----------------------------------------------------------------------------------

func _precipitacao(quantas: int, vida: float, tamanho: Vector2, cor: Color, queda: Vector3, area: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = quantas
	p.lifetime = vida
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-20, -30, -20), Vector3(40, 40, 40))
	var regra := ParticleProcessMaterial.new()
	regra.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	regra.emission_box_extents = Vector3(area, 1.5, area)
	regra.direction = queda.normalized()
	regra.spread = 2.0
	regra.initial_velocity_min = queda.length() * 0.9
	regra.initial_velocity_max = queda.length() * 1.1
	regra.gravity = Vector3.ZERO
	p.process_material = regra
	var folha := QuadMesh.new()
	folha.size = tamanho
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = cor
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y if tamanho.y > tamanho.x * 2.0 else BaseMaterial3D.BILLBOARD_ENABLED
	folha.material = m
	p.draw_pass_1 = folha
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = false
	add_child(p)
	return p


func _tocador(som: AudioStreamWAV, repete: bool) -> AudioStreamPlayer:
	if repete:
		som.loop_mode = AudioStreamWAV.LOOP_FORWARD
		@warning_ignore("integer_division")
		som.loop_end = som.data.size() / 2
	var t := AudioStreamPlayer.new()
	t.stream = som
	t.bus = "Efeitos"
	add_child(t)
	return t


func _onda(amostras: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(amostras.size() * 2)
	for i in amostras.size():
		bytes.encode_s16(i * 2, int(clampf(amostras[i], -1.0, 1.0) * 32000.0))
	var som := AudioStreamWAV.new()
	som.format = AudioStreamWAV.FORMAT_16_BITS
	som.mix_rate = TAXA
	som.data = bytes
	return som


func _gerar_chuva() -> AudioStreamWAV:
	var n := TAXA * 2
	var emenda := 2000
	var bruto := PackedFloat32Array()
	var grave := 0.0
	for i in n + emenda:
		var r := randf_range(-1.0, 1.0)
		grave = lerpf(grave, r, 0.18)
		bruto.append(grave * 0.9 + r * 0.16)
	# O fim se mistura com o começo para o laço não estalar.
	for i in emenda:
		bruto[i] = lerpf(bruto[n + i], bruto[i], float(i) / emenda)
	bruto.resize(n)
	return _onda(bruto)


func _gerar_trovao() -> AudioStreamWAV:
	var bruto := PackedFloat32Array()
	var a := 0.0
	var b := 0.0
	for i in int(TAXA * 3.2):
		var t := float(i) / TAXA
		a = lerpf(a, randf_range(-1.0, 1.0), 0.045)
		b = lerpf(b, a, 0.2)
		var forma := minf(t * 30.0, 1.0) * exp(-t * 1.5) * (0.7 + 0.3 * sin(t * 17.0 + sin(t * 5.0) * 3.0))
		bruto.append(b * 7.0 * forma)
	return _onda(bruto)
