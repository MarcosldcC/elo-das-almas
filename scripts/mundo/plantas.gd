class_name Plantas
## O que nasce em cada pedaço do reino. plantar() roda fora da thread principal:
## só faz contas e devolve listas de números prontas para a placa de vídeo.

const ARVORES := ["CommonTree_1", "CommonTree_2", "CommonTree_4", "Birch_1", "Birch_3", "Birch_5", "Pine_1", "Pine_2", "Pine_4",
	"TwistedTree_1", "TwistedTree_2", "DeadTree_1", "DeadTree_2", "DeadTree_3"]
const RETRATOS := "res://sombreadores/imagens/arvores.png"
const COLUNAS := 4 ## o arquivo RETRATOS é uma grade de 4 x 4
const OUTONO := [Color("d98a3a"), Color("e0a34c"), Color("c96a30"), Color("dba850"), Color("b8582f"), Color("cf8436"), Color("a8402c")]
const DOURADO := [Color("dba23c"), Color("e0b456"), Color("cf8a34")]
const CONIFERA := [Color("9a6a3a"), Color("8a5a38"), Color("a87c44"), Color("6f5a4c")]
const ANTIGA := [Color("b8382c"), Color("a63a34")]
const PALHA := [Color("c9a560"), Color("b98a4c"), Color("d1b377"), Color("a8763f")]
## espécie -> [primeira e última malha em ARVORES, cores, escala mínima e máxima]
const ESPECIES := {
	"carvalho": [0, 2, OUTONO, Vector2(1.0, 1.75)], "betula": [3, 5, DOURADO, Vector2(0.65, 1.0)], "pinheiro": [6, 8, CONIFERA, Vector2(1.1, 2.1)],
	"antiga": [9, 10, ANTIGA, Vector2(0.6, 0.85)], "seca": [11, 13, [Color.WHITE], Vector2(0.55, 1.0)],
}
const PEDRAS := ["Rock_Medium_1", "Rock_Medium_2", "Rock_Medium_3", "Rock_Medium_4", "Rock_Big_1", "Rock_Big_2"]
const VAO := 6.0 ## metros entre candidatas a árvore
const CAPIM_POR_METRO := 0.8

static var _malhas := {}
static var _ficha := {} ## cores e espécies do reino atual; vazio em Umbraval


static func preparar() -> void:
	_ficha = Reinos.FICHAS[Regioes.reino] if Regioes.reino > 0 else {}


# --- Contas, seguras em qualquer thread ----------------------------------------------

## Árvores de um quadrado: [malha, posição, escala, base, cor linear].
static func arvores(canto: Vector2, lado: float, semente: int) -> Array:
	var sorte := RandomNumberGenerator.new()
	sorte.seed = semente
	var r := Regioes._ruido
	var lista := []
	var n := int(lado / VAO)
	for x in n:
		for y in n:
			var p := canto + (Vector2(x, y) + Vector2(sorte.randf(), sorte.randf())) * VAO
			var sorteio := sorte.randf()
			var tamanho := sorte.randf()
			var giro := sorte.randf() * TAU
			var qual := sorte.randi()
			# As árvores nascem em grupos, com clareiras entre eles.
			var bosque := smoothstep(-0.35, 0.3, r.get_noise_2dv(p * 0.55 + Vector2(40, 7)))
			var densidade: float = _ficha.mata if not _ficha.is_empty() else 0.62
			if sorteio > bosque * densidade:
				continue
			var especie := _especie(p, sorteio / maxf(bosque * densidade, 0.01))
			if especie == "" or not _livre(p):
				continue
			var y0 := Terreno.altura(p)
			if y0 < 0.9 or y0 > 140.0 or Terreno.no_vazio(y0 - 25.0):
				continue
			var ficha: Array = ESPECIES[especie]
			var malha: int = int(ficha[0]) + qual % (int(ficha[1]) - int(ficha[0]) + 1)
			var faixa: Vector2 = ficha[3]
			var cores: Array = ficha[2] if _ficha.is_empty() else _cores_de(especie)
			var cor: Color = (cores[(qual >> 8) % cores.size()] as Color).darkened(tamanho * 0.22)
			var base := Basis.from_euler(Vector3(sin(giro * 7.0) * 0.05, giro, cos(giro * 5.0) * 0.05))
			lista.append([malha, Vector3(p.x, y0 - 0.15, p.y), lerpf(faixa.x, faixa.y, tamanho), base, cor.srgb_to_linear()])
	return lista


static func _cores_de(especie: String) -> Array:
	for par: Array in _ficha.arvores:
		if par[0] == especie:
			return par[2]
	return OUTONO


static func _especie(p: Vector2, sorteio: float) -> String:
	if not _ficha.is_empty():
		for par: Array in _ficha.arvores:
			sorteio -= float(par[1])
			if sorteio <= 0.0:
				return par[0]
		return _ficha.arvores[0][0]
	var caldeira := p.distance_to(Regioes.CALDEIRA)
	if caldeira < 420.0:
		return "seca" if sorteio < 0.12 + caldeira * 0.0006 else ""
	if Terreno.terra_morta(p) > 0.45:
		return "seca" if sorteio < 0.3 else ""
	if p.distance_to(Regioes.TRONO) < 620.0 or p.length() > Regioes.LIMITE_MEDIO - 150.0:
		return "pinheiro"
	var mancha := Regioes._ruido.get_noise_2dv(p * 0.3 + Vector2(200, 0))
	if p.distance_to(Regioes.LAGO) < 520.0:
		mancha -= 0.2
	if mancha > 0.2:
		return "pinheiro"
	if mancha < -0.2:
		return "betula"
	return "antiga" if sorteio < 0.05 else "carvalho"


## Estradas, clareiras das regiões, construções e margens ficam livres.
static func _livre(p: Vector2) -> bool:
	if Terreno.distancia_da_estrada(p) < 4.8 or Terreno.margem(p) < 3.0 or p.length() > Regioes.limite(p) + 230.0:
		return false
	for i in Regioes.LISTA.size():
		var regiao: Dictionary = Regioes.LISTA[i]
		if p.distance_to(regiao.centro) < 70.0 and Regioes.dentro(regiao, p) < (0.4 if i == 1 and _ficha.is_empty() else 1.02):
			return false
	for lugar: Array in Terreno._lugares.get(Vector2i((p / Terreno.CASA).floor()), []):
		if p.distance_to(lugar[0]) < float(lugar[2]) + 1.0:
			return false
	return true


## Capim, samambaias, arbustos e pedras. "chao" e "tintas" são a grade do pedaço, com n+1 pontos de lado.
static func rasteiras(canto: Vector2, lado: float, semente: int, chao: PackedFloat32Array, tintas: PackedColorArray, n: int, fartura: float) -> Array:
	var sorte := RandomNumberGenerator.new()
	sorte.seed = semente + 5
	var r := Regioes._ruido
	var lista := []
	var palha: Array = PALHA if _ficha.is_empty() else _ficha.capim
	var folhas: Array = OUTONO if _ficha.is_empty() else (_ficha.arvores[0][2] as Array)
	if not _ficha.is_empty():
		fartura *= float(_ficha.fartura)
	for i in int(lado * lado * CAPIM_POR_METRO * fartura):
		var g := Vector2(sorte.randf(), sorte.randf()) * n
		var giro := sorte.randf() * TAU
		var tamanho := sorte.randf()
		var sorteio := sorte.randf()
		var qual := sorte.randi()
		var x := int(g.x)
		var y := int(g.y)
		var k := y * (n + 1) + x
		var tinta := tintas[k]
		var y0 := _na_grade(chao, k, n + 1, g - Vector2(x, y))
		if tinta.r > 0.25 or tinta.g > 0.3 or tinta.a > 0.2 or y0 < 0.5 or y0 > 140.0 or Terreno.no_vazio(y0 - 25.0):
			continue
		var p := canto + g * lado / n
		var mancha := r.get_noise_2dv(p * 4.0 + Vector2(0, 60))
		if mancha < -0.18:
			continue
		var tom: Color = palha[qual % palha.size()]
		var morta := Terreno.terra_morta(p) if sorteio > 0.5 or qual % 4 == 0 else 0.0
		tom = tom.lerp(Color("8f8478"), 0.75 * morta)
		var escala := lerpf(0.28, 0.62, tamanho)
		var nome := "Grass_Common_Short"
		if sorteio > 0.992:
			if morta > 0.4 or not _livre(p):
				continue
			nome = "Bush_Common" if qual % 5 < 3 else "Bush_Large"
			escala *= 1.6
			tom = (folhas[qual % folhas.size()] as Color).darkened(0.15)
		elif sorteio > 0.98:
			nome = "Fern_1"
			escala *= 1.8
			tom = Color("a85f2e").lerp(Color("c98a3c"), tamanho) if _ficha.is_empty() else (folhas[qual % folhas.size()] as Color)
		elif sorteio > 0.94:
			nome = "Grass_Wispy_Tall"
		elif sorteio > 0.86:
			nome = "Grass_Wide_Short"
			tom = tom.lerp(Color("9a5a34"), 0.35 if _ficha.is_empty() else 0.0)
		lista.append([nome, Vector3(p.x, y0 - 0.03, p.y), escala, Basis(Vector3.UP, giro), tom.srgb_to_linear()])
	return lista


static func pedras(canto: Vector2, lado: float, semente: int) -> Array:
	var sorte := RandomNumberGenerator.new()
	sorte.seed = semente + 9
	var lista := []
	for i in 9:
		var p := canto + Vector2(sorte.randf(), sorte.randf()) * lado
		var grande := sorte.randf() < 0.14
		var qual := sorte.randi_range(4, 5) if grande else sorte.randi_range(0, 3)
		var escala := sorte.randf_range(0.35, 0.95)
		var base := Basis.from_euler(Vector3(sorte.randf_range(-0.2, 0.2), sorte.randf() * TAU, sorte.randf_range(-0.2, 0.2)))
		if not _livre(p):
			continue
		lista.append([PEDRAS[qual], Vector3(p.x, Terreno.altura(p) - 0.35 * escala, p.y), escala, base, Color.WHITE])
	return lista


static func _na_grade(chao: PackedFloat32Array, k: int, linha: int, f: Vector2) -> float:
	return lerpf(lerpf(chao[k], chao[k + 1], f.x), lerpf(chao[k + linha], chao[k + linha + 1], f.x), f.y)


## Uma instância no formato que a MultiMesh espera: 12 números de posição e 4 de cor.
static func empilhar(pilha: PackedFloat32Array, onde: Vector3, base: Basis, escala: float, cor: Color) -> void:
	var b := base.scaled(Vector3.ONE * escala)
	pilha.append_array([b.x.x, b.y.x, b.z.x, onde.x, b.x.y, b.y.y, b.z.y, onde.y, b.x.z, b.y.z, b.z.z, onde.z, cor.r, cor.g, cor.b, 1.0])


# --- Malhas, só na thread principal --------------------------------------------------------

static func malha(nome: String) -> Mesh:
	var chave := nome + str(Regioes.reino) if nome.begins_with("Rock") else nome
	if not _malhas.has(chave):
		var rasteira := nome.begins_with("Grass") or nome.begins_with("Bush") or nome.begins_with("Fern")
		_malhas[chave] = _vestir(nome, 0.16 if nome.begins_with("Grass") else 0.05, rasteira)
	return _malhas[chave]


## Lado do quadrado que enquadra a árvore, usado na foto e na versão de longe.
static func quadro(nome: String) -> float:
	var caixa := Acervo.malha_natural(nome).get_aabb()
	return maxf(maxf(-caixa.position.x, caixa.end.x) * 2.0, caixa.end.y) * 1.04


static func _vestir(nome: String, vento: float, rasteiro: bool) -> Mesh:
	var nova := Acervo.malha_natural(nome).duplicate() as Mesh
	for i in nova.get_surface_count():
		var original := nova.surface_get_material(i) as StandardMaterial3D
		if original == null:
			continue
		if original.resource_name.begins_with("Bark"):
			var casca := original.duplicate() as StandardMaterial3D
			casca.vertex_color_use_as_albedo = false
			casca.albedo_color = Color("a39a90") if original.resource_name != "Bark_Birch" else Color("d8d0c4")
			nova.surface_set_material(i, casca)
			continue
		if original.resource_name.begins_with("Rock"):
			nova.surface_set_material(i, Acervo.material("lichen_rock", 2.6, Color("b5a596") if _ficha.is_empty() else (_ficha.tinta as Color)))
			continue
		var folha := ShaderMaterial.new()
		folha.shader = load("res://sombreadores/folhagem.gdshader")
		folha.set_shader_parameter("desenho", original.albedo_texture)
		folha.set_shader_parameter("vento", vento)
		folha.set_shader_parameter("capim", nome.begins_with("Grass"))
		folha.set_shader_parameter("arbusto", rasteiro and not nome.begins_with("Grass"))
		nova.surface_set_material(i, folha)
	return nova
