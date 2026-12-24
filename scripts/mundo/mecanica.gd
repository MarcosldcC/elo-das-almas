class_name Mecanica
extends Node
## O perigo próprio de cada reino: frio, areia, lodo, calor, falta de ar, vento e queda.

const PASSO := 0.5 ## segundos entre uma conta e outra
const NOMES := {"frio": "Calor do corpo", "ar": "Ar", "calor": "Resistência"}
const CORES := {"frio": Color("8fd8ff"), "ar": Color("bff0ff"), "calor": Color("ff9a4a")}
const PERTO_DO_FOGO := 10.0
const PERTO_DA_VILA := 34.0

var tipo := ""
var medida := 1.0 ## 0 a 1, para a barra na tela
var _tempo := 0.0
var _seguro := Vector3.INF
var _rajada := 4.0
var _sopro := Vector3.ZERO
var _soprando := 0.0
var _ferida := 0.0


static func nova() -> Mecanica:
	var m := Mecanica.new()
	m.tipo = Reinos.FICHAS[Regioes.reino].mecanica if Regioes.reino > 0 else ""
	return m


func nome() -> String:
	return NOMES.get(tipo, "")


func _physics_process(delta: float) -> void:
	var j := Jogo.jogador
	if tipo == "" or not is_instance_valid(j) or j.morto or Jogo.bloqueado or Jogo.mundo.masmorra:
		if is_instance_valid(j):
			j.vento = Vector3.ZERO
			j.ritmo_do_folego = 1.0
		return
	if tipo == "vento" or tipo == "queda":
		_ventar(j, delta)
	if tipo == "queda":
		_vigiar_queda(j)
	_tempo += delta
	if _tempo < PASSO:
		return
	_tempo = 0.0
	var p := Vector2(j.global_position.x, j.global_position.z)
	match tipo:
		"frio": _frio(j, p)
		"areia": _areia(j, p)
		"lodo": _lodo(j, p)
		"calor": _calor(j, p)
		"ar": _ar(j, p)


func _abrigado(p: Vector2) -> bool:
	if p.distance_to(Regioes.chegada()) < PERTO_DA_VILA:
		return true
	for fogo in Jogo.mundo.fogueiras:
		if Vector2(fogo.x, fogo.z).distance_to(p) < PERTO_DO_FOGO:
			return true
	return false


func _ferir(j: Jogador, fracao: float, cada: float, texto: String) -> void:
	_ferida += PASSO
	if _ferida >= cada:
		_ferida = 0.0
		j.desmontar()
		j.perder_vida(j.vida_maxima * fracao, CORES.get(tipo, Color("ff8a7a")), texto)


func _frio(j: Jogador, p: Vector2) -> void:
	var tempo := Jogo.mundo.clima.atual
	var gasto := 0.0033 * (2.2 if tempo == "nevasca" else (1.0 if tempo == "neve" else 0.45)) * (1.5 if Jogo.mundo.clima.noite() > 0.5 else 1.0)
	medida = minf(medida + 0.12, 1.0) if _abrigado(p) else maxf(medida - gasto, 0.0)
	j.ritmo_do_folego = lerpf(0.35, 1.0, clampf(medida * 2.0, 0.0, 1.0))
	if medida <= 0.0:
		_ferir(j, 0.03, 2.5, "Congelando")


func _areia(j: Jogador, p: Vector2) -> void:
	var exposto := Jogo.mundo.clima.atual == "areia" and not _abrigado(p)
	if exposto:
		exposto = not Jogo.mundo.lugares.any(func(l: Dictionary) -> bool: return p.distance_to(l.centro) < float(l.raio) + 3.0)
	j.ritmo_do_folego = 0.5 if exposto else 1.0
	j.vento = Vector3(1.3, 0, 0.5) if exposto else Vector3.ZERO


func _lodo(j: Jogador, p: Vector2) -> void:
	if Terreno.margem(p) < -0.5 and j.global_position.y < 0.2:
		j.desacelerar(0.8)
		if not j.montado:
			_ferir(j, 0.02, 1.0, "")
	else:
		_ferida = 0.0


func _calor(j: Jogador, p: Vector2) -> void:
	if Terreno.margem(p) < 0.0 and j.global_position.y < 0.5:
		medida = 0.0
		_ferir(j, 0.12, 0.5, "")
		return
	var sobre_brasa := Terreno.superficie(p).g > 0.78
	medida = clampf(medida + (0.08 if not sobre_brasa or _abrigado(p) else -0.05), 0.0, 1.0)
	if medida <= 0.0:
		_ferir(j, 0.025, 1.5, "Queimando")


func _ar(j: Jogador, p: Vector2) -> void:
	var no_jato := Jogo.mundo.respiros.any(func(r: Vector2) -> bool: return r.distance_to(p) < 4.0)
	medida = minf(medida + 0.2, 1.0) if no_jato or _abrigado(p) else maxf(medida - PASSO / 85.0, 0.0)
	if medida <= 0.0:
		_ferir(j, 0.06, 1.0, "Sem ar")


## Rajadas de alguns segundos. As partículas mostram o lado antes de empurrar.
func _ventar(j: Jogador, delta: float) -> void:
	_rajada -= delta
	if _rajada <= 0.0:
		var forte := Jogo.mundo.clima.atual in ["ventania", "tempestade"]
		_rajada = randf_range(5.0, 10.0) if forte else 20.0
		if forte:
			_sopro = Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * (3.2 if tipo == "vento" else 2.2)
			_soprando = 2.6
			Efeitos.sopro(j.global_position - _sopro.normalized() * 9.0 + Vector3.UP * 1.5, _sopro.normalized(), 14.0, Color(1, 1, 1, 0.25))
			Audio.tocar("esquiva", -2.0)
	_soprando = maxf(_soprando - delta, 0.0)
	var ligado := _soprando > 0.0 and _soprando < 2.0
	j.vento = j.vento.lerp(_sopro if ligado and not Jogo.mundo.clima.abrigo_do_vento(j.global_position) else Vector3.ZERO, 4.0 * delta)


func _vigiar_queda(j: Jogador) -> void:
	if j.is_on_floor() and not Terreno.no_vazio(j.global_position.y - 14.0):
		_seguro = j.global_position
	if not Terreno.no_vazio(j.global_position.y):
		return
	j.desmontar()
	if _seguro == Vector3.INF:
		_seguro = Jogo.mundo.no_chao(Regioes.chegada(), 0.5)
	# Um passo para dentro da ilha, para não cair de novo.
	var dentro := (Vector2(_seguro.x, _seguro.z)).move_toward(Regioes.LISTA[Regioes.indice_mais_proximo(Vector2(_seguro.x, _seguro.z))].centro, 1.5)
	j.global_position = Jogo.mundo.no_chao(dentro, 0.6) if Jogo.mundo.pisavel(dentro, true) else _seguro + Vector3.UP * 0.5
	j.velocity = Vector3.ZERO
	j.centralizar_camera()
	Efeitos.subida(j, Color("dfe8ff"))
	j.perder_vida(j.vida_maxima * 0.2, Color("dfe8ff"), "A nuvem devolve")
