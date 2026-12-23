class_name Combatente
extends CharacterBody3D
## Base de quem luta: vida, dano, empurrão, lentidão e atordoamento.

signal morreu(quem: Combatente)
signal vida_mudou

const GRAVIDADE := 26.0
const GRUPO := "combatentes"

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
	var fator := 0.4 if _lento > 0.0 else 1.0
	_empurrao = _empurrao.move_toward(Vector3.ZERO, 22.0 * delta)
	var plano := desejado * fator + _empurrao + _separacao()
	velocity = Vector3(plano.x, velocity.y - GRAVIDADE * delta, plano.z)
	if is_on_floor() and velocity.y < 0.0:
		velocity.y = -1.0
	move_and_slide()
	_manter_no_mundo()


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
	var plano := Vector2(global_position.x, global_position.z)
	var limite := Regioes.limite(plano) + 3.0
	if plano.length() > limite:
		plano = plano.normalized() * limite
		global_position.x = plano.x
		global_position.z = plano.y
	if global_position.y < -30.0:
		global_position.y = Jogo.mundo.altura(plano) + 1.0


func _ao_morrer() -> void:
	pass
