class_name Poses
## Movimentos criados por conta: nadar, boiar e cavalgar. As bibliotecas usadas não os têm.
##
## Cada giro é dado em relação ao corpo (x = lado, y = cima, z = frente) e convertido
## para o osso a partir da pose de repouso.

const LADOS := {"l": 1.0, "r": -1.0}


static func acrescentar(livro: AnimationLibrary, esqueleto: Skeleton3D, raiz: Node) -> void:
	if livro.has_animation("Nadar") or esqueleto.find_bone("upperarm_l") < 0:
		return
	livro.add_animation("Nadar", _criar(esqueleto, raiz, 1.1, _nadar))
	livro.add_animation("Boiar", _criar(esqueleto, raiz, 2.0, _boiar))
	livro.add_animation("Cavalgar", _criar(esqueleto, raiz, 0.6, _cavalgar))
	var tiro := _criar(esqueleto, raiz, 0.7, _atirar)
	tiro.loop_mode = Animation.LOOP_NONE
	livro.add_animation("Atirar", tiro)
	livro.add_animation("Dormir", _criar(esqueleto, raiz, 4.0, _dormir))


## "pose" recebe a fração do ciclo e devolve osso -> giro no espaço do corpo.
static func _criar(esqueleto: Skeleton3D, raiz: Node, duracao: float, pose: Callable) -> Animation:
	var a := Animation.new()
	a.length = duracao
	a.loop_mode = Animation.LOOP_LINEAR
	var trilhas := {}
	for quadro in 13:
		var giros: Dictionary = pose.call(quadro / 12.0)
		var globais := {}
		for osso in esqueleto.get_bone_count():
			var nome := esqueleto.get_bone_name(osso)
			var pai := esqueleto.get_bone_parent(osso)
			var repouso := esqueleto.get_bone_rest(osso).basis.get_rotation_quaternion()
			var do_pai: Quaternion = globais.get(pai, Quaternion.IDENTITY)
			var parado := esqueleto.get_bone_global_rest(osso).basis.get_rotation_quaternion()
			globais[osso] = ((giros[nome] as Quaternion) * parado).normalized() if giros.has(nome) else (do_pai * repouso).normalized()
			if not trilhas.has(osso):
				trilhas[osso] = a.add_track(Animation.TYPE_ROTATION_3D)
				a.track_set_path(trilhas[osso], NodePath("%s:%s" % [raiz.get_path_to(esqueleto), nome]))
			a.rotation_track_insert_key(trilhas[osso], duracao * quadro / 12.0, (do_pai.inverse() * globais[osso]).normalized())
	return a


static func _x(graus: float) -> Quaternion:
	return Quaternion(Vector3.RIGHT, deg_to_rad(graus))


static func _z(graus: float) -> Quaternion:
	return Quaternion(Vector3.BACK, deg_to_rad(graus))


## Braço solto ao lado do corpo: em repouso ele fica aberto, a 90 graus.
static func _braco(lado: float, abrir := 8.0) -> Quaternion:
	return _z(-lado * (90.0 - abrir))


static func _nadar(t: float) -> Dictionary:
	var g := {}
	for lado: String in LADOS:
		var s: float = LADOS[lado]
		var fase := t + (0.0 if s > 0 else 0.5)
		var volta := _x(360.0 * fase)
		g["upperarm_" + lado] = volta * _braco(s, 12.0)
		# O cotovelo dobra quando o braço sai da água.
		g["lowerarm_" + lado] = volta * _x(-35.0 - 35.0 * sin(TAU * fase)) * _braco(s, 6.0)
		var chute := sin(TAU * t * 2.0) * s
		g["thigh_" + lado] = _x(18.0 * chute)
		g["calf_" + lado] = _x(14.0 + 14.0 * chute)
		g["foot_" + lado] = _x(45.0 + 10.0 * chute)
	g["neck_01"] = _x(-32.0)
	g["Head_2"] = _x(-55.0)
	return g


static func _boiar(t: float) -> Dictionary:
	var g := {}
	for lado: String in LADOS:
		var s: float = LADOS[lado]
		var onda := sin(TAU * t)
		g["upperarm_" + lado] = Quaternion(Vector3.UP, deg_to_rad(s * (-20.0 + 28.0 * onda))) * _braco(s, 62.0)
		g["lowerarm_" + lado] = Quaternion(Vector3.UP, deg_to_rad(s * (-45.0 + 34.0 * onda))) * _braco(s, 70.0)
		var pedal := sin(TAU * t + (0.0 if s > 0 else PI))
		g["thigh_" + lado] = _x(-28.0 + 24.0 * pedal)
		g["calf_" + lado] = _x(28.0 + 20.0 * pedal)
	return g


static func _cavalgar(t: float) -> Dictionary:
	var g := {}
	var trote := sin(TAU * t)
	for lado: String in LADOS:
		var s: float = LADOS[lado]
		g["upperarm_" + lado] = _x(-38.0 + 4.0 * trote) * _braco(s, 10.0)
		g["lowerarm_" + lado] = _x(-78.0 + 6.0 * trote) * _braco(s, -4.0)
		g["thigh_" + lado] = _z(s * 52.0) * _x(-58.0)
		g["calf_" + lado] = _z(s * 14.0) * _x(14.0)
		g["foot_" + lado] = _z(s * 6.0) * _x(-6.0)
	g["spine_01"] = _x(5.0 + 2.0 * trote)
	return g


## Arco na esquerda, corda na direita: puxa até 0,6 e solta.
static func _atirar(t: float) -> Dictionary:
	var g := {}
	var puxa := smoothstep(0.0, 0.5, t) if t < 0.6 else 1.0 - smoothstep(0.6, 0.72, t)
	var vira := Quaternion(Vector3.UP, deg_to_rad(-38.0))
	for osso: String in ["spine_01", "spine_02", "spine_03"]:
		g[osso] = Quaternion(Vector3.UP, deg_to_rad(-38.0))
	# Braço esquerdo esticado para a frente.
	g["upperarm_l"] = Quaternion(Vector3.UP, deg_to_rad(-86.0))
	g["lowerarm_l"] = Quaternion(Vector3.UP, deg_to_rad(-88.0))
	g["hand_l"] = Quaternion(Vector3.UP, deg_to_rad(-88.0))
	# Direito dobrado, cotovelo para trás conforme puxa.
	g["upperarm_r"] = Quaternion(Vector3.UP, deg_to_rad(lerpf(78.0, 8.0, puxa))) * vira.slerp(Quaternion.IDENTITY, 0.6)
	g["lowerarm_r"] = Quaternion(Vector3.UP, deg_to_rad(lerpf(96.0, 158.0, puxa)))
	g["neck_01"] = Quaternion.IDENTITY
	g["thigh_l"] = _x(-14.0)
	g["calf_l"] = _x(8.0)
	g["thigh_r"] = _x(16.0)
	g["calf_r"] = _x(22.0)
	return g


static func _dormir(t: float) -> Dictionary:
	var g := {}
	var ar := sin(TAU * t) * 2.0
	for lado: String in LADOS:
		var s: float = LADOS[lado]
		g["upperarm_" + lado] = _x(-14.0 + ar) * _braco(s, 14.0)
		g["lowerarm_" + lado] = _x(-62.0 + ar) * _braco(s, -30.0)
	return g
