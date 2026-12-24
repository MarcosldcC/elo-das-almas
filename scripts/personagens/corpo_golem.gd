class_name CorpoGolem
extends Corpo
## Gigante feito de rochas soltas, unidas por brasa viva. Animado por código.

const ROCHAS := ["Rock_Medium_1", "Rock_Medium_3", "Rock_Medium_4", "Rock_Medium_2"]

var _tronco: Node3D
var _bracos: Array[Node3D] = []
var _pernas: Array[Node3D] = []
var _velocidade := 0.0
var _tempo := randf() * 10.0
var _gesto: Tween
var _pecas := 0


func montar(dados: Dictionary) -> void:
	var pedra := Acervo.material("lichen_rock", 1.4, (dados.pedra as Color) * 1.7 if dados.has("pedra") else Color("6b5650")).duplicate() as StandardMaterial3D
	pedra.uv1_world_triplanar = false
	var lava := Formas.brilho(dados.cor, 3.0)
	_tronco = Node3D.new()
	_tronco.position.y = 1.15
	add_child(_tronco)
	_bloco(_tronco, Vector3(1.25, 1.0, 0.85), Vector3(0, 0.45, 0), pedra)
	_bloco(_tronco, Vector3(0.8, 0.45, 0.65), Vector3(0, -0.2, 0), pedra)
	_bloco(_tronco, Vector3(0.5, 0.42, 0.06), Vector3(0, 0.42, 0.43), lava)
	_bloco(_tronco, Vector3(0.6, 0.5, 0.55), Vector3(0, 1.18, 0.12), pedra)
	for lado: float in [-1.0, 1.0]:
		_bloco(_tronco, Vector3(0.13, 0.09, 0.05), Vector3(lado * 0.15, 1.22, 0.41), lava)
		var chifre := Formas.cone(0.12, 0.45, pedra, 5)
		chifre.position = Vector3(lado * 0.42, 1.1, -0.15)
		chifre.rotation.z = -lado * 0.35
		_tronco.add_child(chifre)
		var braco := Node3D.new()
		braco.position = Vector3(lado * 0.85, 0.75, 0)
		_tronco.add_child(braco)
		_bloco(braco, Vector3(0.45, 0.75, 0.48), Vector3(0, -0.25, 0), pedra)
		_bloco(braco, Vector3(0.32, 0.12, 0.34), Vector3(0, -0.68, 0), lava)
		_bloco(braco, Vector3(0.6, 0.65, 0.62), Vector3(0, -1.05, 0.05), pedra)
		_bracos.append(braco)
		var perna := Node3D.new()
		perna.position = Vector3(lado * 0.33, 0.85, 0)
		add_child(perna)
		_bloco(perna, Vector3(0.46, 0.85, 0.52), Vector3(0, -0.42, 0), pedra)
		_pernas.append(perna)


func _process(delta: float) -> void:
	_tempo += delta * (1.6 + _velocidade * 1.6)
	var passo := sin(_tempo) * (0.55 if _velocidade > 0.3 else 0.0)
	_pernas[0].rotation.x = passo
	_pernas[1].rotation.x = -passo
	if _gesto and _gesto.is_running():
		return
	_bracos[0].rotation.x = -passo * 0.8
	_bracos[1].rotation.x = passo * 0.8
	_tronco.position.y = 1.15 + sin(_tempo * 2.0) * 0.04


func mover(velocidade: float) -> void:
	_velocidade = velocidade


func atacar(_anim: String, prep: float, _rec: float) -> void:
	_gesto = create_tween()
	for i in 2:
		_mover_braco(i, -2.9, prep * 0.8, i > 0)
	_gesto.chain()
	for i in 2:
		_mover_braco(i, -0.5, prep * 0.2, i > 0)
	_gesto.parallel().tween_property(_tronco, "rotation:x", 0.4, prep * 0.2)
	_gesto.tween_interval(0.2)
	for i in 2:
		_mover_braco(i, 0.0, 0.3, i > 0)
	_gesto.parallel().tween_property(_tronco, "rotation:x", 0.0, 0.3)


func morrer() -> void:
	_gesto = create_tween()
	_gesto.tween_property(_tronco, "position:y", 0.35, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_gesto.parallel().tween_property(_tronco, "rotation:x", 1.2, 0.5)
	_gesto.tween_interval(60.0)


func _mover_braco(indice: int, angulo: float, tempo: float, junto: bool) -> void:
	var alvo := _gesto.parallel() if junto else _gesto
	alvo.tween_property(_bracos[indice], "rotation:x", angulo, tempo)


## Rocha moldada para caber no tamanho pedido. Peças de brasa continuam lisas.
func _bloco(pai: Node3D, tamanho: Vector3, posicao: Vector3, material: Material) -> void:
	var bloco: MeshInstance3D
	if material is StandardMaterial3D and (material as StandardMaterial3D).emission_enabled:
		bloco = Formas.esfera(0.5, material, 10)
		bloco.scale = tamanho
		bloco.position = posicao
	else:
		var malha := Acervo.malha_natural(ROCHAS[_pecas % ROCHAS.size()])
		_pecas += 1
		var caixa := malha.get_aabb()
		bloco = Formas.malha(malha, material)
		bloco.scale = tamanho * 1.22 / caixa.size
		bloco.position = posicao - caixa.get_center() * bloco.scale
	pai.add_child(bloco)
