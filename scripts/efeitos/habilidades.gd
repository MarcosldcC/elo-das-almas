class_name Habilidades
## Poderes que Kaion ganha das almas presas. Crescem com o Espírito.


static func usar(tipo: String, jogador: Jogador) -> void:
	var poder := Jogo.dano_base() * 0.6 + int(Jogo.atributos.espirito) * 3.0
	match tipo:
		"viscoso": _chao_viscoso(jogador, poder)
		"investida": _investida(jogador, poder)
		"orbes": _orbes(jogador, poder)
		"terremoto": _terremoto(jogador, poder)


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
