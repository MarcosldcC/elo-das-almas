class_name Tecnicas
## O golpe especial de cada arma. Quem chama já cobrou o fôlego e prendeu o jogador.


static func usar(tipo: String, j: Jogador) -> void:
	match tipo:
		"espada": await _investida(j)
		"pesada": await _redemoinho(j)
		"machado": await _fenda(j)
		"adagas": await _danca(j)
		"lanca": await _trovao(j)
		"karambit": await _passo_sombrio(j)
		"corrente": await _ciclone(j)
		"cajado": await _chuva(j, 8, 2.8, 1.1, Color("8fd0ff"))
		"arco": await _chuva(j, 12, 2.0, 0.75, Color("ffe0a0"))


static func _espera(j: Jogador, segundos: float) -> void:
	await j.get_tree().create_timer(segundos).timeout


static func _gesto(j: Jogador, anim: String, ritmo: float, trava: float) -> void:
	(j.corpo as CorpoHumano).gesto(anim, ritmo, trava)


## Corre em linha reta até bater. Devolve o trecho percorrido.
static func _avancar(j: Jogador, longe: float) -> Array[Vector3]:
	var de := j.global_position
	j.move_and_collide(Vector3.UP * 0.6)
	j.move_and_collide(j.frente() * longe)
	return [de, j.global_position]


static func _no_trecho(j: Jogador, trecho: Array[Vector3], largo: float) -> Array[Combatente]:
	return j.rivais().filter(func(r: Combatente) -> bool:
		return Geometry3D.get_closest_point_to_segment(r.global_position, trecho[0], trecho[1]).distance_to(r.global_position) < largo + r.raio)


static func _em_volta(j: Jogador, longe: float) -> Array[Combatente]:
	return j.rivais().filter(func(r: Combatente) -> bool: return j.distancia_ate(r) < longe)


static func _investida(j: Jogador) -> void:
	_gesto(j, "Shield_Bash", 1.2, 0.5)
	await _espera(j, 0.18)
	var trecho := _avancar(j, 7.0)
	Efeitos.rastro(trecho[0], trecho[1], Color("ffe3b0"))
	j.tremer(0.3)
	Audio.tocar("pesado")
	for rival in _no_trecho(j, trecho, 1.6):
		j.ferir(rival, 2.4, 12.0, 1.6)
	await _espera(j, 0.3)


static func _redemoinho(j: Jogador) -> void:
	_gesto(j, "Spin_Twohand", 1.4, 1.3)
	for i in 3:
		await _espera(j, 0.34)
		if j.morto:
			return
		Efeitos.arco(j.centro(), i * 2.1, 3.8, Color("ffd9a0"), true)
		Efeitos.arco(j.centro(), i * 2.1 + PI, 3.8, Color("ffd9a0"), true)
		Audio.tocar("corte")
		j.tremer(0.15)
		for rival in _em_volta(j, 3.3):
			j.ferir(rival, 1.5, 3.0)


static func _fenda(j: Jogador) -> void:
	_gesto(j, "Sword_Slam", 1.1, 0.8)
	await _espera(j, 0.45)
	var de := j.global_position
	var rumo := j.frente()
	j.tremer(0.5)
	Audio.tocar("terremoto")
	var feridos: Array[Combatente] = []
	for i in 6:
		var p := de + rumo * (2.0 + i * 1.9)
		p.y = Jogo.mundo.altura(Vector2(p.x, p.z))
		Efeitos.impacto(p, 1.8, Color("ffa04a"))
		for rival in j.rivais():
			if not rival in feridos and rival.global_position.distance_to(p) < 2.0 + rival.raio:
				feridos.append(rival)
				j.ferir(rival, 3.0, 8.0, 1.0)
		await _espera(j, 0.06)


static func _danca(j: Jogador) -> void:
	var alvo := j._alvo_do_golpe()
	for i in 5:
		if j.morto:
			return
		_gesto(j, ["Punch_Cross", "Claw_Lunge"][i % 2], 2.0, 0.16)
		if is_instance_valid(alvo) and not alvo.morto:
			j.virar_para(alvo.global_position - j.global_position, 1.0)
		var trecho := _avancar(j, 3.6)
		j._invulneravel = maxf(j._invulneravel, 0.3)
		Efeitos.rastro(trecho[0], trecho[1], Color("ffd0e0"))
		Audio.tocar("corte")
		for rival in _no_trecho(j, trecho, 1.5):
			j.ferir(rival, 1.3, 1.0)
		await _espera(j, 0.13)


static func _trovao(j: Jogador) -> void:
	_gesto(j, "Throw", 1.4, 0.6)
	await _espera(j, 0.25)
	var de := j.global_position
	var ate := de + j.frente() * 16.0
	Efeitos.rastro(de, ate, Color("fff09a"))
	Audio.tocar("magia", 3.0)
	for rival in _no_trecho(j, [de, ate], 1.4):
		Efeitos.relampago(rival.global_position, Color(1.0, 0.95, 0.6, 0.95), 5.0)
		j.ferir(rival, 2.8, 5.0, 0.6)
	await _espera(j, 0.25)


static func _passo_sombrio(j: Jogador) -> void:
	var alvo := j._alvo_do_golpe()
	if alvo == null:
		var perto := _em_volta(j, 12.0)
		perto.sort_custom(func(a: Combatente, b: Combatente) -> bool: return j.distancia_ate(a) < j.distancia_ate(b))
		alvo = perto[0] if not perto.is_empty() else null
	if alvo == null:
		j.espera_tecnica = 1.0
		return
	Efeitos.faisca(j.centro(), Color("7a5aa8"), 30)
	var atras := alvo.global_position - alvo.frente() * (alvo.raio + j.raio + 0.5)
	if Jogo.mundo.pisavel(Vector2(atras.x, atras.z), true):
		j.global_position = atras + Vector3.UP * 0.1
	j.virar_para(alvo.global_position - j.global_position, 1.0)
	_gesto(j, "Claw_Lunge", 1.8, 0.4)
	await _espera(j, 0.14)
	if is_instance_valid(alvo) and not alvo.morto:
		j.ferir(alvo, 3.4, 3.0, 0.8, true)
		alvo.envenenar(Jogo.dano_base() * 0.35, 6.0, Color("ff5a5f"))
		Audio.tocar("pesado")
	await _espera(j, 0.2)


static func _ciclone(j: Jogador) -> void:
	_gesto(j, "Spin_Whirlwind", 1.3, 1.1)
	for no: Node in j.corpo.find_children("*", "Corrente", true, false):
		(no as Corrente).varrer(j.corpo.rotation.y, PI * 3.0, 6.0, 0.9)
	for rival in _em_volta(j, 8.0):
		var rumo := (rival.global_position - j.global_position) * Vector3(1, 0, 1)
		rival._empurrao = -rumo.normalized() * clampf(rumo.length() * 3.0, 4.0, 18.0)
	for i in 3:
		await _espera(j, 0.3)
		if j.morto:
			return
		Efeitos.arco(j.centro(), i * 2.0, 5.0, Color("cfd8ff"), true)
		Audio.tocar("corte")
		for rival in _em_volta(j, 4.8):
			j.ferir(rival, 1.35, 0.0)


static func _chuva(j: Jogador, quantos: int, alcance: float, multiplicador: float, cor: Color) -> void:
	_gesto(j, "Spell_Simple_Shoot", 0.9, 0.7)
	var alvo := j._alvo_do_golpe()
	var meio := alvo.global_position if alvo else j.global_position + j.frente() * 8.0
	await _espera(j, 0.3)
	j._estado = Jogador.Estado.LIVRE
	for i in quantos:
		if j.morto:
			return
		if is_instance_valid(alvo) and not alvo.morto:
			meio = alvo.global_position
		var p := meio + Vector3(randf_range(-3.4, 3.4), 0, randf_range(-3.4, 3.4)) * (0.0 if i == 0 else 1.0)
		p.y = Jogo.mundo.altura(Vector2(p.x, p.z))
		Efeitos.rastro(p + Vector3(1.5, 9.0, 0), p, cor)
		j._estourar_em(p, alcance, multiplicador, cor)
		await _espera(j, 0.11)
