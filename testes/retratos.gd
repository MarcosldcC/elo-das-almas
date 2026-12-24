extends Node3D
## Gera os retratos da interface a partir dos próprios modelos.
## Uso: godot res://testes/retratos.tscn 
## Só faz os que faltam e grava em extras/retratos. Para refazer um, apague o arquivo dele.

## Enquadramento de quem não é humano: ponto olhado, posição da câmera.
const ANGULOS := {
	"lobo": [Vector3(0, 0.85, 0.75), Vector3(0.75, 1.05, 2.1)], "aranha": [Vector3(0, 0.35, 0.3), Vector3(0.7, 0.95, 2.1)],
	"cervo": [Vector3(0, 3.0, 1.3), Vector3(2.0, 3.2, 4.6), 1.35], "dragao": [Vector3(0, 1.75, 0.2), Vector3(2.2, 2.1, 4.6)], "golem": [Vector3(0, 2.1, 0), Vector3(0.9, 2.3, 3.4)], "vorgath": [Vector3(0, 4.9, 0), Vector3(-2.2, 4.4, 6.6)],
}


func _ready() -> void:
	var fichas := {"kaion": Jogador.DADOS_CORPO}
	for tipo: String in Criaturas.DADOS:
		fichas[tipo] = Criaturas.DADOS[tipo]
	for quem: String in Elenco.MORADORES:
		fichas[quem] = Elenco.MORADORES[quem].corpo
	fichas["guarda"] = Elenco.GUARDA
	fichas["lia"] = Elenco.LIA.corpo
	fichas["marta"] = Elenco.MARTA.corpo
	fichas["morador"] = Elenco.PASSANTES[0][1]
	fichas["moradora"] = Elenco.PASSANTES[1][1]
	for reino: int in Reinos.FICHAS:
		fichas["guia_%d" % reino] = Elenco.guia(reino)
	for pronto: String in fichas.keys():
		if Elenco.retrato(pronto) != null:
			fichas.erase(pronto)
	var estudio := SubViewport.new()
	estudio.size = Vector2i(512, 512)
	estudio.transparent_bg = true
	estudio.own_world_3d = true
	estudio.msaa_3d = Viewport.MSAA_4X
	estudio.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(estudio)
	for luz: Array in [[Vector3(-28, 38, 0), Color("ffe0b8"), 1.9], [Vector3(-12, -145, 0), Color("ff8a4a"), 2.2], [Vector3(-10, 100, 0), Color("6f8fd8"), 0.7]]:
		var l := DirectionalLight3D.new()
		l.rotation_degrees = luz[0]
		l.light_color = luz[1]
		l.light_energy = luz[2]
		estudio.add_child(l)
	var camera := Camera3D.new()
	camera.fov = 26
	estudio.add_child(camera)
	var ambiente := Environment.new()
	ambiente.background_mode = Environment.BG_COLOR
	ambiente.background_color = Color(0, 0, 0, 0)
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.ambient_light_color = Color("8a7f98")
	ambiente.ambient_light_energy = 0.7
	ambiente.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	camera.environment = ambiente
	for quem: String in fichas:
		var corpo := Corpo.criar(fichas[quem].merged({"parado": "Idle"}, true))
		estudio.add_child(corpo)
		await get_tree().create_timer(0.3).timeout
		var ficha: Dictionary = fichas[quem]
		var base: String = quem if ANGULOS.has(quem) else ficha.get("fera", "golem" if ficha.corpo == "golem" else "")
		if ANGULOS.has(base):
			var e := corpo.scale.x / float(ANGULOS[base][2] if ANGULOS[base].size() > 2 else 1.0)
			camera.position = ANGULOS[base][1] * e
			camera.look_at(ANGULOS[base][0] * e)
		else:
			var ossos: Skeleton3D = corpo.find_children("*", "Skeleton3D", true, false)[0]
			var cabeca := 0
			for b in ossos.get_bone_count():
				if ossos.get_bone_name(b).to_lower().trim_prefix("def-").begins_with("head"):
					cabeca = b
					break
			var onde := ossos.global_transform * ossos.get_bone_global_pose(cabeca).origin
			var e := corpo.scale.x
			camera.position = onde + Vector3(0.36, 0.08, 1.12) * e
			camera.look_at(onde + Vector3(0.0, 0.07, 0.02) * e)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var imagem := estudio.get_texture().get_image()
		imagem.resize(224, 224, Image.INTERPOLATE_LANCZOS)
		imagem.save_png("res://extras/retratos/%s.png" % quem)
		corpo.free()
	get_tree().quit()
