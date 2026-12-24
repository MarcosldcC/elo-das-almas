class_name Combatente
extends CharacterBody3D
## Base de quem luta: vida, dano, empurrão, lentidão e atordoamento.

signal morreu(quem: Combatente)
signal vida_mudou

const GRAVIDADE := 26.0
const GRUPO := "combatentes"
const LINHA_DAGUA := 1.3 ## quanto do corpo fica debaixo d'água ao nadar
const RITMO_NADO := 0.62

var nome := ""
var nivel := 1
var vida := 1.0
var vida_maxima := 1.0
var aliado := false
var morto := false
var raio := 0.45
var corpo: Corpo

var _empurrao := Vector3.ZERO
var _atordoado := 0.0
var _lento := 0.0
var _veneno := 0.0 ## segundos restantes
var _forca_veneno := 0.0
var _cor_veneno := Color.WHITE
var _pulso := 0.0
var voa := false
var vento := Vector3.ZERO
var gravidade := GRAVIDADE
## Atravessa água funda. Quem não nada para na margem.
var nada := false
var nadando := false


func preparar_colisao(tamanho: float) -> void:
	raio = 0.42 * tamanho
	collision_layer = 2
	collision_mask = 1
	floor_max_angle = deg_to_rad(55)
	floor_snap_length = 0.5
	var forma := CapsuleShape3D.new()
	forma.radius = raio
	forma.height = maxf(1.7 * tamanho, raio * 2.0)
	var colisor := CollisionShape3D.new()
	colisor.shape = forma
	colisor.position.y = forma.height * 0.5
	add_child(colisor)
	add_to_group(GRUPO)


## Devolve true se o golpe realmente feriu.
func receber_dano(valor: float, origem: Vector3, critico := false, forca_empurrao := 4.0) -> bool:
	if morto:
		return false
	vida = maxf(vida - valor, 0.0)
	var direcao := global_position - origem
	direcao.y = 0.0
	_empurrao = direcao.normalized() * forca_empurrao / maxf(raio * 2.0, 0.6)
	corpo.levar_golpe()
	var cor := Color("ff8a7a") if aliado else (Color("ffd45e") if critico else Color.WHITE)
	Efeitos.numero(centro() + Vector3.UP * raio * 2.0, str(int(ceilf(valor))) + ("!" if critico else ""), cor, 1.5 if critico else 1.0)
	vida_mudou.emit()
	if vida <= 0.0:
		morto = true
		_ao_morrer()
		morreu.emit(self)
	return true


func curar(valor: float) -> void:
	vida = minf(vida + valor, vida_maxima)
	vida_mudou.emit()


func atordoar(segundos: float) -> void:
	_atordoado = maxf(_atordoado, segundos)


func desacelerar(segundos: float) -> void:
	_lento = maxf(_lento, segundos)


## Veneno ou sangramento: fere um pouco a cada segundo.
func envenenar(por_segundo: float, segundos: float, cor := Color("c86aff")) -> void:
	_forca_veneno = maxf(por_segundo, _forca_veneno if _veneno > 0.0 else 0.0)
	_veneno = maxf(_veneno, segundos)
	_cor_veneno = cor


func _sofrer_veneno(delta: float) -> void:
	if _veneno <= 0.0 or morto:
		return
	_veneno -= delta
	_pulso += delta
	if _pulso < 1.0:
		return
	_pulso = 0.0
	perder_vida(_forca_veneno, _cor_veneno)


## Dano que não vem de um golpe: sem empurrão, sem aparar.
func perder_vida(valor: float, cor: Color, texto := "") -> void:
	if morto:
		return
	vida = maxf(vida - valor, 0.0)
	Efeitos.numero(centro() + Vector3.UP * raio * 2.0, texto if texto != "" else str(ceili(valor)), cor, 0.85)
	vida_mudou.emit()
	if vida <= 0.0:
		morto = true
		_ao_morrer()
		morreu.emit(self)


func centro() -> Vector3:
	return global_position + Vector3.UP * raio * 2.2


## Distância entre as bordas dos dois corpos, no plano do chão.
func distancia_ate(outro: Combatente) -> float:
	var d := outro.global_position - global_position
	return maxf(Vector2(d.x, d.z).length() - outro.raio - raio, 0.0)


func rivais() -> Array[Combatente]:
	var lista: Array[Combatente] = []
	for no: Node in get_tree().get_nodes_in_group(GRUPO):
		var outro := no as Combatente
		if outro and outro.aliado != aliado and not outro.morto:
			lista.append(outro)
	return lista


func virar_para(direcao: Vector3, peso: float) -> void:
	if Vector2(direcao.x, direcao.z).length_squared() > 0.001:
		corpo.rotation.y = lerp_angle(corpo.rotation.y, atan2(direcao.x, direcao.z), clampf(peso, 0.0, 1.0))


func frente() -> Vector3:
	return Vector3(sin(corpo.rotation.y), 0, cos(corpo.rotation.y))


## Aplica o movimento pedido somando gravidade, empurrão e separação dos vizinhos.
func deslocar(desejado: Vector3, delta: float) -> void:
	_lento = maxf(_lento - delta, 0.0)
	_sofrer_veneno(delta)
	var fator := 0.4 if _lento > 0.0 else 1.0
	_empurrao = _empurrao.move_toward(Vector3.ZERO, 22.0 * delta)
	_sentir_agua()
	if nadando:
		fator *= RITMO_NADO
	var plano := desejado * fator + _empurrao + _separacao() + vento
	if not nada and not voa and Jogo.mundo.masmorra == null and global_position.y < 3.0:
		plano = _parar_na_margem(plano)
	if nadando:
		var boiar := (Terreno.NIVEL_AGUA - LINHA_DAGUA * corpo.scale.y - global_position.y) * 5.0
		velocity = Vector3(plano.x, clampf(boiar, -6.0, 5.0), plano.z)
	else:
		velocity = Vector3(plano.x, velocity.y - gravidade * delta, plano.z)
		if is_on_floor() and velocity.y < 0.0:
			velocity.y = -1.0
	move_and_slide()
	_manter_no_mundo()


## Só vale a conta do relevo quando os pés já estão abaixo do nível da água.
func _sentir_agua() -> void:
	if global_position.y > Terreno.NIVEL_AGUA - 0.8 or Jogo.mundo.masmorra != null:
		nadando = false
	else:
		nadando = nada and Terreno.fundo_demais(Vector2(global_position.x, global_position.z))


func _parar_na_margem(plano: Vector3) -> Vector3:
	if plano.length_squared() < 0.01:
		return plano
	var passo := plano.normalized() * (raio + 0.7)
	var adiante := Vector2(global_position.x + passo.x, global_position.z + passo.z)
	if Terreno._agua != "agua" and Terreno._agua != "lava":
		return plano
	if Terreno.margem(adiante) > 1.0 or Terreno.altura(adiante) > -0.7:
		return plano
	return Vector3.ZERO


func _separacao() -> Vector3:
	var soma := Vector3.ZERO
	for no: Node in get_tree().get_nodes_in_group(GRUPO):
		var outro := no as Combatente
		if outro == null or outro == self or outro.morto:
			continue
		var d := global_position - outro.global_position
		d.y = 0.0
		var minimo := raio + outro.raio
		if d.length() < minimo:
			# Os maiores cedem menos espaço.
			var peso := outro.raio / (raio + outro.raio)
			soma += (d.normalized() if d.length() > 0.01 else Vector3.RIGHT) * (minimo - d.length()) * 9.0 * peso
	return soma


func _manter_no_mundo() -> void:
	if Jogo.mundo.masmorra != null:
		if global_position.y < Masmorra.FUNDO - 6.0:
			global_position = Jogo.mundo.masmorra.ponto_seguro(global_position)
			velocity = Vector3.ZERO
		return
	var plano := Vector2(global_position.x, global_position.z)
	var limite := Regioes.limite(plano) + 3.0
	if plano.length() > limite:
		plano = plano.normalized() * limite
		global_position.x = plano.x
		global_position.z = plano.y
	# Rede de segurança para quem aparece antes de o chão ser carregado.
	if not is_on_floor() and not nadando and velocity.y < -3.0:
		var chao := Terreno.altura(plano)
		if global_position.y < chao - 1.2:
			global_position.y = chao + 0.4
			velocity.y = 0.0


func _ao_morrer() -> void:
	pass
