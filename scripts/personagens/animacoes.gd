class_name Animacoes
## Adapta animações de outros arquivos ao esqueleto de cada corpo.
##
## Os movimentos vêm sem malha, em nós soltos com nomes de ossos. Aqui cada giro é
## convertido da pose de repouso de origem para a pose de repouso do corpo.

const PASTA := "res://modelos/animacoes/"
const QUADRIS := ["pelvis", "DEF-hips", "Body"]

static var _prontas := {}


## "arquivos" são caminhos relativos a PASTA, sem extensão. Reaproveita o que já foi convertido.
static func biblioteca(chave: String, arquivos: Array, esqueleto: Skeleton3D, raiz: Node) -> AnimationLibrary:
	if _prontas.has(chave):
		return _prontas[chave]
	var livro := AnimationLibrary.new()
	for arquivo: String in arquivos:
		var fonte: Node = (load(arquivo if arquivo.begins_with("res://") else PASTA + arquivo + ".glb") as PackedScene).instantiate()
		var tocador: AnimationPlayer = fonte.find_children("*", "AnimationPlayer", true, false)[0]
		for nome in tocador.get_animation_list():
			livro.add_animation(nome, _adaptar(tocador.get_animation(nome), fonte, esqueleto, raiz))
		fonte.free()
	_prontas[chave] = livro
	return livro


static func _adaptar(origem: Animation, fonte: Node, esqueleto: Skeleton3D, raiz: Node) -> Animation:
	var nova := Animation.new()
	nova.length = origem.length
	nova.loop_mode = origem.loop_mode
	var ossos := {}
	for i in esqueleto.get_bone_count():
		var nome := esqueleto.get_bone_name(i).replace(".", "_")
		ossos[nome] = i
		ossos[nome.trim_suffix("_2").trim_suffix("2") if nome.begins_with("Head") else nome] = i
	var base := _mundo(esqueleto, raiz)
	for faixa in origem.get_track_count():
		var no := fonte.get_node_or_null(NodePath(origem.track_get_path(faixa).get_concatenated_names())) as Node3D
		if no == null or not ossos.has(String(no.name)):
			continue
		var osso: int = ossos[String(no.name)]
		var pai := esqueleto.get_bone_parent(osso)
		var alvo := base * esqueleto.get_bone_global_rest(osso)
		var alvo_pai := base * esqueleto.get_bone_global_rest(pai) if pai >= 0 else base
		var de := _mundo(no, fonte)
		var de_pai := _mundo(no.get_parent() as Node3D, fonte)
		var caminho := NodePath("%s:%s" % [raiz.get_path_to(esqueleto), esqueleto.get_bone_name(osso)])
		match origem.track_get_type(faixa):
			Animation.TYPE_ROTATION_3D:
				var antes := alvo_pai.basis.get_rotation_quaternion().inverse() * de_pai.basis.get_rotation_quaternion()
				var depois := de.basis.get_rotation_quaternion().inverse() * alvo.basis.get_rotation_quaternion()
				var t := nova.add_track(Animation.TYPE_ROTATION_3D)
				nova.track_set_path(t, caminho)
				for k in origem.track_get_key_count(faixa):
					var giro: Quaternion = origem.track_get_key_value(faixa, k)
					nova.rotation_track_insert_key(t, origem.track_get_key_time(faixa, k), (antes * giro * depois).normalized())
			Animation.TYPE_POSITION_3D:
				if not String(no.name) in QUADRIS:
					continue
				var razao := alvo.origin.y / de.origin.y if de.origin.y > 0.2 else 1.0
				var t := nova.add_track(Animation.TYPE_POSITION_3D)
				nova.track_set_path(t, caminho)
				for k in origem.track_get_key_count(faixa):
					var passo: Vector3 = origem.track_get_key_value(faixa, k)
					var no_mundo := de_pai.basis * (passo - no.position) * razao
					# O deslocamento horizontal é do jogo; a animação só sobe e desce o quadril.
					no_mundo.x *= 0.35
					no_mundo.z *= 0.35
					var repouso := esqueleto.get_bone_rest(osso).origin
					nova.position_track_insert_key(t, origem.track_get_key_time(faixa, k), repouso + alvo_pai.basis.inverse() * no_mundo)
	return nova


static func _mundo(no: Node3D, ate: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	var atual: Node = no
	while atual != null and atual is Node3D:
		t = (atual as Node3D).transform * t
		if atual == ate:
			break
		atual = atual.get_parent()
	return t
