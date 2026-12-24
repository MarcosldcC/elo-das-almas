class_name Porta
extends Node3D
## Folha de porta que gira na dobradiça.

var aberta := false
var _corpo: AnimatableBody3D


static func nova(material: Material, largura := 1.3, altura := 2.25) -> Porta:
	var porta := Porta.new()
	var corpo := AnimatableBody3D.new()
	corpo.sync_to_physics = false
	porta._corpo = corpo
	porta.add_child(corpo)
	var folha := Formas.caixa(Vector3(largura, altura, 0.09), material)
	folha.position = Vector3(largura * 0.5, altura * 0.5, 0)
	folha.visibility_range_end = 140.0
	corpo.add_child(folha)
	var ferro := Acervo.material("iron", 1.0, Color("6a6460"), 0.7)
	for y: float in [0.45, altura - 0.4]:
		var tira := Formas.caixa(Vector3(largura * 0.8, 0.09, 0.12), ferro)
		tira.position = Vector3(largura * 0.42, y, 0)
		tira.visibility_range_end = 60.0
		corpo.add_child(tira)
	var macaneta := Formas.esfera(0.05, ferro, 8)
	macaneta.position = Vector3(largura - 0.14, altura * 0.46, 0.08)
	macaneta.visibility_range_end = 30.0
	corpo.add_child(macaneta)
	var forma := BoxShape3D.new()
	forma.size = Vector3(largura, altura, 0.12)
	var colisor := CollisionShape3D.new()
	colisor.shape = forma
	colisor.position = folha.position
	corpo.add_child(colisor)
	return porta


## Abre para o lado oposto de quem empurra.
func alternar(quem: Vector3) -> void:
	aberta = not aberta
	var de_fora := to_local(quem).z > 0.0
	var alvo := 0.0 if not aberta else (1.75 if de_fora else -1.75)
	Audio.tocar("golpe", -14.0)
	var t := create_tween()
	t.tween_property(_corpo, "rotation:y", alvo, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
