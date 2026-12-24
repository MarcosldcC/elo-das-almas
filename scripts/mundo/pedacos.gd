class_name Pedacos
extends Node3D
## Carrega o reino em quadrados em volta de quem joga e solta os que ficaram para trás.
##
## As contas de cada pedaço rodam em outras threads; a principal só entrega o resultado
## à placa de vídeo, um pouco por quadro, para não travar a imagem.
## Perto: chão detalhado, colisão, árvores inteiras e capim. Longe: chão simples e
## árvores em cartela. Além disso, uma malha só com o relevo do reino inteiro.

const LADO := 96.0
const PONTOS_PERTO := 40
const PONTOS_LONGE := 12
const ANEL_PERTO := 1
## Microssegundos por quadro para entregar pedaços: jogando e com a tela de carregamento.
const ORCAMENTO := 1500
const ORCAMENTO_ESPERANDO := 40000
const FILA_COM_PRESSA := 16
const SAIA := 4.0 ## desce as bordas para esconder frestas entre pedaços
const CELULA_ARVORE := 48.0
const CELULA_CAPIM := 32.0
const PASSO_HORIZONTE := 50.0
## Por qualidade: anéis carregados, alcance das árvores inteiras, do capim, fartura do capim.
const ANEIS := [6, 5, 4]
const ALCANCE_ARVORE := [104.0, 86.0, 66.0]
const ALCANCE_CAPIM := [48.0, 38.0, 28.0]
const FARTURA := [1.0, 0.7, 0.4]

var foco := Vector2.ZERO
var direcao := Vector2.ZERO
var com_pressa := false
var material_chao: ShaderMaterial

var _feitos := {} ## Vector2i -> {"no", "perto"}
var _tarefas := {} ## Vector2i -> {"id", "perto", "dados", "vez"}
var _entregas: Array[Callable] = []
var _a_caminho := {} ## pedaços calculados, esperando a entrega
var _vez := 0 ## muda quando a qualidade muda: descarta contas antigas
var _maximo := 2
var _material_horizonte: ShaderMaterial
var _material_cartela: ShaderMaterial
var _cartela: ArrayMesh
var _quadros := PackedFloat32Array()
static var _indices := {}


func _ready() -> void:
	_maximo = clampi(OS.get_processor_count() - 2, 1, 3)
	for nome: String in Plantas.ARVORES:
		_quadros.append(Plantas.quadro(nome))
	_preparar_cartela()
	_criar_horizonte()


func _exit_tree() -> void:
	for tarefa: Dictionary in _tarefas.values():
		WorkerThreadPool.wait_for_task_completion(tarefa.id)
	_tarefas.clear()


func _process(_delta: float) -> void:
	_recolher()
	var fim := Time.get_ticks_usec() + (ORCAMENTO_ESPERANDO if com_pressa else ORCAMENTO)
	while not _entregas.is_empty():
		(_entregas.pop_front() as Callable).call()
		if Time.get_ticks_usec() > fim:
			break
	_soltar()
	while _tarefas.size() < (FILA_COM_PRESSA if com_pressa else _maximo) and _entregas.size() < (4000 if com_pressa else 60):
		if not _pedir():
			break


## Recomeça com a fartura e os alcances da qualidade atual.
func refazer() -> void:
	_vez += 1
	_material_cartela.set_shader_parameter("perto", ALCANCE_ARVORE[Opcoes.qualidade] - CELULA_ARVORE * 0.71)
	for c: Vector2i in _feitos:
		_feitos[c].velho = true


## Verdadeiro quando o chão em volta do ponto já existe e segura quem pisar nele.
func pronto_em(p: Vector2, aneis := ANEL_PERTO) -> bool:
	var c := _casa(p)
	for x in range(-aneis, aneis + 1):
		for y in range(-aneis, aneis + 1):
			var feito: Dictionary = _feitos.get(c + Vector2i(x, y), {})
			if feito.is_empty() or feito.get("velho", false) or (maxi(absi(x), absi(y)) <= ANEL_PERTO and not feito.perto):
				return false
	return true


## Fração de pedaços prontos em volta do foco, para a tela de carregamento.
func progresso(aneis: int) -> float:
	var total := (aneis * 2 + 1) * (aneis * 2 + 1)
	var c := _casa(foco)
	var prontos := 0
	for casa: Vector2i in _feitos:
		if _anel(casa, c) <= aneis:
			prontos += 1
	return minf(float(prontos) / total, 1.0)


func _casa(p: Vector2) -> Vector2i:
	return Vector2i((p / LADO).floor())


func _anel(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))


# --- Quem entra e quem sai ----------------------------------------------------------

## Encomenda o pedaço que mais falta. Devolve false quando não falta nenhum.
func _pedir() -> bool:
	var centro := _casa(foco)
	var aneis: int = ANEIS[Opcoes.qualidade]
	var melhor := Vector2i.ZERO
	var menor := INF
	var inteiro := aneis
	for x in range(-aneis, aneis + 1):
		for y in range(-aneis, aneis + 1):
			var c := centro + Vector2i(x, y)
			var anel := maxi(absi(x), absi(y))
			var feito: Dictionary = _feitos.get(c, {})
			if feito.is_empty():
				inteiro = mini(inteiro, anel - 1)
			var serve: bool = not feito.is_empty() and not feito.get("velho", false) and (feito.perto == (anel <= ANEL_PERTO) or (feito.perto and anel == ANEL_PERTO + 1))
			if serve or _tarefas.has(c) or _a_caminho.has(c):
				continue
			# Primeiro o que está perto; no empate, o que está à frente da câmera.
			var d := (Vector2(c) + Vector2(0.5, 0.5)) * LADO - foco
			var peso := d.length() - 0.45 * d.dot(direcao) + (0.0 if anel <= ANEL_PERTO else 200.0)
			if peso < menor:
				menor = peso
				melhor = c
	_material_horizonte.set_shader_parameter("centro", (Vector2(centro) + Vector2(0.5, 0.5)) * LADO)
	_material_horizonte.set_shader_parameter("raio", (inteiro + 0.5) * LADO - PASSO_HORIZONTE * 1.2)
	if menor == INF:
		return false
	var tarefa := {"perto": _anel(melhor, centro) <= ANEL_PERTO, "dados": {}, "vez": _vez}
	tarefa.id = WorkerThreadPool.add_task(_calcular.bind(melhor, tarefa.perto, FARTURA[Opcoes.qualidade], tarefa.dados), false, "pedaço do reino")
	_tarefas[melhor] = tarefa
	return true


func _soltar() -> void:
	var centro := _casa(foco)
	var longe: int = int(ANEIS[Opcoes.qualidade]) + 1
	for c: Vector2i in _feitos.keys():
		if _anel(c, centro) > longe:
			(_feitos[c].no as Node).queue_free()
			_feitos.erase(c)
			return


func _recolher() -> void:
	for c: Vector2i in _tarefas.keys():
		var tarefa: Dictionary = _tarefas[c]
		if not WorkerThreadPool.is_task_completed(tarefa.id):
			continue
		WorkerThreadPool.wait_for_task_completion(tarefa.id)
		_tarefas.erase(c)
		if tarefa.vez == _vez:
			_entregar(c, tarefa.perto, tarefa.dados)


## Divide a montagem em passos curtos, um por quadro.
func _entregar(c: Vector2i, perto: bool, dados: Dictionary) -> void:
	var no := Node3D.new()
	_a_caminho[c] = true
	_entregas.append(_por_chao.bind(no, dados, perto))
	if perto:
		for nome: Array in dados.plantas:
			_entregas.append(_por_plantas.bind(no, nome[0], nome[1]))
	var desta_vez := _vez
	_entregas.append(func() -> void:
		if _feitos.has(c):
			(_feitos[c].no as Node).queue_free()
		add_child(no)
		_a_caminho.erase(c)
		_feitos[c] = {"no": no, "perto": perto, "velho": desta_vez != _vez})


# --- Contas do pedaço, fora da thread principal ------------------------------------------

static func _calcular(c: Vector2i, perto: bool, fartura: float, saida: Dictionary) -> void:
	var canto := Vector2(c) * LADO
	var n := PONTOS_PERTO if perto else PONTOS_LONGE
	var passo := LADO / n
	var linha := n + 3
	var alturas := PackedFloat32Array()
	alturas.resize(linha * linha)
	for y in linha:
		for x in linha:
			alturas[y * linha + x] = Terreno.altura(canto + Vector2(x - 1, y - 1) * passo)
	var pontos := PackedVector3Array()
	var normais := PackedVector3Array()
	var cores := PackedColorArray()
	var extra := PackedVector2Array()
	var chao := PackedFloat32Array()
	var tintas := PackedColorArray()
	for y in linha:
		for x in linha:
			# A volta de fora é a saia: encosta na borda e desce.
			var bx := clampi(x, 1, n + 1)
			var by := clampi(y, 1, n + 1)
			var i := by * linha + bx
			var saia := bx != x or by != y
			var p := canto + Vector2(bx - 1, by - 1) * passo
			pontos.append(Vector3(p.x, alturas[i] - (SAIA if saia else 0.0), p.y))
			normais.append(Vector3(alturas[i - 1] - alturas[i + 1], passo * 2.0, alturas[i - linha] - alturas[i + linha]).normalized())
			var tinta := Terreno.superficie(p)
			cores.append(tinta)
			extra.append(Vector2(Terreno.terra_morta(p), 0))
			if not saia:
				chao.append(alturas[i])
				tintas.append(tinta)
	saida.partes = [pontos, normais, cores, extra]
	saida.pontos = n
	var semente := hash(c)
	var arvores := Plantas.arvores(canto, LADO, semente)
	var cartelas := PackedFloat32Array()
	var troncos := PackedVector3Array()
	for a: Array in arvores:
		var onde: Vector3 = a[1]
		var cor: Color = a[4]
		var e: float = a[2]
		cartelas.append_array([e, 0, 0, onde.x, 0, e, 0, onde.y, 0, 0, e, onde.z, cor.r, cor.g, cor.b, 1.0, float(a[0]), fposmod(onde.x * 3.7, TAU), 0, 0])
		troncos.append(onde)
	saida.cartelas = cartelas
	if not perto:
		return
	saida.alturas = chao
	saida.troncos = troncos
	var pilhas := {}
	for a: Array in arvores:
		_separar(pilhas, Plantas.ARVORES[a[0]], a, canto, CELULA_ARVORE)
	var pedras := Plantas.pedras(canto, LADO, semente)
	for a: Array in pedras:
		_separar(pilhas, a[0], a, canto, LADO)
	saida.pedras = pedras
	for a: Array in Plantas.rasteiras(canto, LADO, semente, chao, tintas, n, fartura):
		_separar(pilhas, a[0], a, canto, CELULA_CAPIM)
	var plantas := []
	for chave: Array in pilhas:
		plantas.append([chave[0], pilhas[chave]])
	saida.plantas = plantas


## Agrupa por malha e célula, para a placa descartar o que está fora da tela.
static func _separar(pilhas: Dictionary, nome: String, a: Array, canto: Vector2, celula: float) -> void:
	var onde: Vector3 = a[1]
	var chave := [nome, Vector2i(((Vector2(onde.x, onde.z) - canto) / celula).floor())]
	var pilha: PackedFloat32Array = pilhas.get(chave, PackedFloat32Array())
	Plantas.empilhar(pilha, onde, a[3], a[2], a[4])
	pilhas[chave] = pilha


# --- Entrega à placa de vídeo -----------------------------------------------------------------

static func _malha_da_grade(partes: Array, n: int) -> ArrayMesh:
	if not _indices.has(n):
		var linha := n + 3
		var lista := PackedInt32Array()
		for y in linha - 1:
			for x in linha - 1:
				var i := y * linha + x
				lista.append_array([i, i + 1, i + linha, i + 1, i + linha + 1, i + linha])
		_indices[n] = lista
	var dados := []
	dados.resize(Mesh.ARRAY_MAX)
	dados[Mesh.ARRAY_VERTEX] = partes[0]
	dados[Mesh.ARRAY_NORMAL] = partes[1]
	dados[Mesh.ARRAY_COLOR] = partes[2]
	dados[Mesh.ARRAY_TEX_UV2] = partes[3]
	dados[Mesh.ARRAY_INDEX] = _indices[n]
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dados)
	return malha


func _por_chao(no: Node3D, dados: Dictionary, perto: bool) -> void:
	var chao := Formas.malha(_malha_da_grade(dados.partes, dados.pontos), material_chao)
	if not perto:
		chao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.add_child(chao)
	if not (dados.cartelas as PackedFloat32Array).is_empty():
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.use_colors = true
		multi.use_custom_data = true
		multi.mesh = _cartela
		@warning_ignore("integer_division")
		multi.instance_count = dados.cartelas.size() / 20
		multi.buffer = dados.cartelas
		var cartelas := MultiMeshInstance3D.new()
		cartelas.multimesh = multi
		cartelas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cartelas.extra_cull_margin = 24.0
		no.add_child(cartelas)
	if not perto:
		return
	var corpo := StaticBody3D.new()
	no.add_child(corpo)
	var passo := LADO / PONTOS_PERTO
	var relevo := HeightMapShape3D.new()
	relevo.map_width = PONTOS_PERTO + 1
	relevo.map_depth = PONTOS_PERTO + 1
	# A forma tem um metro entre pontos; a escala leva ao passo do pedaço.
	var medidas: PackedFloat32Array = dados.alturas
	for i in medidas.size():
		medidas[i] /= passo
	relevo.map_data = medidas
	var colisor := CollisionShape3D.new()
	colisor.shape = relevo
	colisor.scale = Vector3.ONE * passo
	var primeiro: Vector3 = dados.partes[0][PONTOS_PERTO + 4]
	colisor.position = Vector3(primeiro.x + LADO * 0.5, 0, primeiro.z + LADO * 0.5)
	corpo.add_child(colisor)
	var tronco := CylinderShape3D.new()
	tronco.radius = 0.5
	tronco.height = 6.0
	for onde: Vector3 in dados.troncos:
		_solidificar(corpo, tronco, onde + Vector3.UP * 2.6)
	for pedra: Array in dados.pedras:
		var forma := CylinderShape3D.new()
		forma.radius = (1.9 if String(pedra[0]).begins_with("Rock_Big") else 1.2) * float(pedra[2])
		forma.height = 4.0
		_solidificar(corpo, forma, (pedra[1] as Vector3) + Vector3.UP)


func _solidificar(corpo: StaticBody3D, forma: Shape3D, onde: Vector3) -> void:
	var dono := corpo.create_shape_owner(corpo)
	corpo.shape_owner_set_transform(dono, Transform3D(Basis.IDENTITY, onde))
	corpo.shape_owner_add_shape(dono, forma)


func _por_plantas(no: Node3D, nome: String, pilha: PackedFloat32Array) -> void:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = Plantas.malha(nome)
	@warning_ignore("integer_division")
	multi.instance_count = pilha.size() / 16
	multi.buffer = pilha
	var item := MultiMeshInstance3D.new()
	item.multimesh = multi
	var q := Opcoes.qualidade
	if nome in Plantas.ARVORES:
		# As copas são cartelas: simplificar cedo demais as rasga.
		item.lod_bias = [4.0, 2.5, 1.5][q]
		item.visibility_range_end = ALCANCE_ARVORE[q]
	elif nome.begins_with("Rock"):
		item.visibility_range_end = 190.0
	else:
		item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		item.visibility_range_end = float(ALCANCE_CAPIM[q]) * (1.0 if nome.begins_with("Grass") else 1.8)
		item.visibility_range_end_margin = 10.0
		item.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	no.add_child(item)


# --- Longe ----------------------------------------------------------------------------------------

## Duas fotos da árvore em cruz: quatro triângulos no lugar de milhares.
func _preparar_cartela() -> void:
	_material_cartela = ShaderMaterial.new()
	_material_cartela.shader = load("res://sombreadores/cartela.gdshader")
	_material_cartela.set_shader_parameter("fotos", load(Plantas.RETRATOS))
	var lados := _quadros.duplicate()
	lados.resize(16)
	_material_cartela.set_shader_parameter("lados", lados)
	_material_cartela.set_shader_parameter("perto", ALCANCE_ARVORE[Opcoes.qualidade] - CELULA_ARVORE * 0.71)
	var partes := []
	partes.resize(Mesh.ARRAY_MAX)
	partes[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-0.5, 0, 0), Vector3(0.5, 0, 0), Vector3(0.5, 1, 0), Vector3(-0.5, 1, 0),
		Vector3(0, 0, -0.5), Vector3(0, 0, 0.5), Vector3(0, 1, 0.5), Vector3(0, 1, -0.5)])
	partes[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.RIGHT, Vector3.RIGHT, Vector3.RIGHT, Vector3.RIGHT])
	partes[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)])
	partes[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3, 4, 5, 6, 4, 6, 7])
	_cartela = ArrayMesh.new()
	_cartela.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, partes)
	_cartela.surface_set_material(0, _material_cartela)


## O reino inteiro em uma malha grossa: montanhas e vales que se veem de longe.
func _criar_horizonte() -> void:
	var lado_total := Regioes.LIMITE_MEDIO * 2.0 + 1100.0
	var n := int(lado_total / PASSO_HORIZONTE)
	var linha := n + 1
	var alturas := PackedFloat32Array()
	alturas.resize(linha * linha)
	for i in alturas.size():
		@warning_ignore("integer_division")
		alturas[i] = Terreno.altura(Vector2(i % linha, i / linha) * PASSO_HORIZONTE - Vector2.ONE * lado_total * 0.5)
	var pontos := PackedVector3Array()
	var normais := PackedVector3Array()
	var cores := PackedColorArray()
	var indices := PackedInt32Array()
	for y in linha:
		for x in linha:
			var i := y * linha + x
			var p := Vector2(x, y) * PASSO_HORIZONTE - Vector2.ONE * lado_total * 0.5
			var dx := alturas[y * linha + maxi(x - 1, 0)] - alturas[y * linha + mini(x + 1, n)]
			var dy := alturas[maxi(y - 1, 0) * linha + x] - alturas[mini(y + 1, n) * linha + x]
			pontos.append(Vector3(p.x, alturas[i] - 1.5, p.y))
			normais.append(Vector3(dx, PASSO_HORIZONTE * 2.0, dy).normalized())
			var mata := smoothstep(-0.35, 0.3, Regioes.ruido().get_noise_2dv(p * 0.55 + Vector2(40, 7)))
			cores.append(Color(mata, Terreno.superficie(p).g, Terreno.terra_morta(p), 1))
			if x < n and y < n:
				indices.append_array([i, i + 1, i + linha, i + 1, i + linha + 1, i + linha])
	var partes := []
	partes.resize(Mesh.ARRAY_MAX)
	partes[Mesh.ARRAY_VERTEX] = pontos
	partes[Mesh.ARRAY_NORMAL] = normais
	partes[Mesh.ARRAY_COLOR] = cores
	partes[Mesh.ARRAY_INDEX] = indices
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, partes)
	_material_horizonte = ShaderMaterial.new()
	_material_horizonte.shader = load("res://sombreadores/horizonte.gdshader")
	if Regioes.reino > 0:
		var f: Dictionary = Reinos.FICHAS[Regioes.reino]
		var chao := (f.chao.tom_a as Color) * 0.24
		var copa := (f.arvores[0][2][0] as Color).srgb_to_linear() * 0.6
		_material_horizonte.set_shader_parameter("campo", Vector3(chao.r, chao.g, chao.b))
		_material_horizonte.set_shader_parameter("copas", Vector3(copa.r, copa.g, copa.b))
		_material_horizonte.set_shader_parameter("rocha", Vector3(f.chao.rocha.r, f.chao.rocha.g, f.chao.rocha.b) * 0.18)
		_material_horizonte.set_shader_parameter("neve_em", f.chao.neve + 10.0)
		_material_horizonte.set_shader_parameter("densidade", f.mata)
	var no := Formas.malha(malha, _material_horizonte)
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(no)
