class_name Habilidades
## Poderes que Kaion ganha das almas presas. Crescem com o Espírito.


static func usar(tipo: String, jogador: Jogador) -> void:
	var alma := Jogo.almas[Jogo.alma_ativa]
	var poder := (Jogo.dano_base() * 0.45 + int(Jogo.atributos.espirito) * 3.0 + int(alma.n) * 2.0) * (1.0 + Jogo.forma_da_alma(alma) * 0.25)
	poder *= (1.0 + Jogo.bonus("alma") * 0.01) * (1.3 if Jogo.tem("eco") else 1.0)
	match tipo:
		"viscoso": _chao_viscoso(jogador, poder)
		"investida": _investida(jogador, poder)
		"orbes": _orbes(jogador, poder)
		"terremoto": _terremoto(jogador, poder)
		"nevasca": _nevasca(jogador, poder)
		"veneno": _ferrao(jogador, poder)
		"sopro": _sopro(jogador, poder)
		"mare": _mare(jogador, poder)
		"raio": _raio(jogador, poder)
		"cura": _cura(jogador, poder)


static func _chao_viscoso(jogador: Jogador, poder: float) -> void:
	const RAIO := 5.5
	const PULSOS := 6
	var centro := jogador.global_position
	Efeitos.poca(centro, RAIO, Color("c9b8a8"), PULSOS * 0.7)
	Audio.tocar("gosma")
	for i in PULSOS:
		for rival in jogador.rivais():
			if rival.global_position.distance_to(centro) < RAIO + rival.raio:
				rival.desacelerar(1.2)
				rival.receber_dano(poder * 0.3, centro, false, 0.0)
		await jogador.get_tree().create_timer(0.65).timeout


static func _investida(jogador: Jogador, poder: float) -> void:
	const ALCANCE := 7.0
	var origem := jogador.global_position
	var direcao := jogador.frente()
	jogador._invulneravel = 0.4
	Audio.tocar("esquiva")
	# move_and_collide respeita paredes e árvores.
	jogador.move_and_collide(Vector3.UP * 0.6)
	jogador.move_and_collide(direcao * ALCANCE)
	var fim := jogador.global_position
	for i in 6:
		Efeitos.faisca(origem.lerp(fim, i / 5.0) + Vector3.UP, Color("8f7bff"), 8)
	for rival in jogador.rivais():
		var perto := Geometry3D.get_closest_point_to_segment(rival.global_position, origem, fim)
		if perto.distance_to(rival.global_position) < rival.raio + 1.6:
			rival.receber_dano(poder * 1.5, origem, false, 3.0)
			rival.atordoar(0.5)


static func _orbes(jogador: Jogador, poder: float) -> void:
	var alvos := jogador.rivais()
	alvos.sort_custom(func(a: Combatente, b: Combatente) -> bool:
		return jogador.distancia_ate(a) < jogador.distancia_ate(b))
	if alvos.is_empty() or jogador.distancia_ate(alvos[0]) > 20.0:
		return
	var alvo := jogador.alvo if jogador.alvo else alvos[0]
	for desvio: float in [-0.5, 0.0, 0.5]:
		Projetil.lancar(jogador, alvo, poder * 0.75, Color("8fe0ff"), desvio)


static func _terremoto(jogador: Jogador, poder: float) -> void:
	const RAIO := 6.0
	await jogador.get_tree().create_timer(0.3).timeout
	Efeitos.impacto(jogador.global_position, RAIO)
	Audio.tocar("terremoto")
	jogador.tremer(0.5)
	for rival in jogador.rivais():
		if jogador.distancia_ate(rival) < RAIO:
			rival.receber_dano(poder * 1.9, jogador.global_position, false, 10.0)
			rival.atordoar(1.6)


static func _em_volta(jogador: Jogador, longe: float) -> Array[Combatente]:
	return jogador.rivais().filter(func(r: Combatente) -> bool: return jogador.distancia_ate(r) < longe)


static func _nevasca(jogador: Jogador, poder: float) -> void:
	Efeitos.impacto(jogador.global_position, 7.0, Color("8fdcff"))
	Audio.tocar("magia")
	for rival in _em_volta(jogador, 7.0):
		rival.receber_dano(poder * 1.3, jogador.global_position, false, 2.0)
		rival.desacelerar(4.0)
		rival.atordoar(0.9)
		Efeitos.faisca(rival.centro(), Color("dff4ff"), 20)


static func _ferrao(jogador: Jogador, poder: float) -> void:
	Efeitos.poca(jogador.global_position, 6.5, Color("a05ad0"), 1.4)
	Audio.tocar("gosma")
	for rival in _em_volta(jogador, 6.5):
		rival.receber_dano(poder * 0.5, jogador.global_position, false, 1.0)
		rival.envenenar(poder * 0.45, 6.0)


static func _sopro(jogador: Jogador, poder: float) -> void:
	Efeitos.sopro(jogador.centro(), jogador.frente(), 10.0, Color("ff7a2a"))
	Audio.tocar("magia", 2.0)
	for rival in _em_volta(jogador, 10.0):
		var d := rival.global_position - jogador.global_position
		d.y = 0.0
		if jogador.frente().angle_to(d) < 0.7:
			rival.receber_dano(poder * 2.0, jogador.global_position, false, 5.0)
			rival.envenenar(poder * 0.2, 4.0, Color("ff8a3a"))


static func _mare(jogador: Jogador, poder: float) -> void:
	Efeitos.impacto(jogador.global_position, 8.0, Color("5ab8ff"))
	Audio.tocar("terremoto", -6.0)
	jogador.curar(jogador.vida_maxima * 0.18)
	Efeitos.subida(jogador, Color("5ab8ff"))
	for rival in _em_volta(jogador, 8.0):
		rival.receber_dano(poder * 1.2, jogador.global_position, false, 18.0)


static func _raio(jogador: Jogador, poder: float) -> void:
	var alvos := _em_volta(jogador, 16.0)
	alvos.sort_custom(func(a: Combatente, b: Combatente) -> bool: return jogador.distancia_ate(a) < jogador.distancia_ate(b))
	for rival in alvos.slice(0, 5):
		if not is_instance_valid(rival) or rival.morto:
			continue
		Efeitos.relampago(rival.global_position, Color(1.0, 0.95, 0.6, 0.95), 12.0 if Jogo.mundo.masmorra == null else 5.0)
		Audio.tocar("magia", 2.0)
		rival.receber_dano(poder * 1.8, rival.global_position + Vector3.UP, false, 2.0)
		rival.atordoar(0.4)
		await jogador.get_tree().create_timer(0.12).timeout


static func _cura(jogador: Jogador, poder: float) -> void:
	jogador.curar(jogador.vida_maxima * 0.3 + poder * 0.3)
	Efeitos.subida(jogador, Color("ffa8d8"))
	Audio.tocar("alma")
	for alma in jogador.aliados:
		if is_instance_valid(alma) and not alma.morto:
			alma.curar(alma.vida_maxima * 0.5)
			Efeitos.subida(alma, Color("ffa8d8"))
