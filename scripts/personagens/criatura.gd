class_name Criatura
extends Combatente
## Qualquer ser controlado pelo jogo: inimigo, chefe ou alma aliada.

signal enfureceu(quem: Criatura)

enum Estado { OCIOSO, PERSEGUINDO, PREPARANDO, RECUPERANDO }

const ABERTURA_SOPRO := 0.62 ## metade do cone, em radianos
const VISAO := 13.0
const VISAO_CHEFE := 17.0
const LIMITE_CASA := 32.0
const LIMITE_CASA_CHEFE := 75.0 ## investidas longas levam chefes para fora da arena
const DISTANCIA_SEGUIR := 3.5
const DISTANCIA_TELEPORTE := 24.0
const VISAO_ALIADO := 11.0
const COR_DO_TIRO := {"nevasca": Color("8fdcff"), "veneno": Color("c86aff"), "sopro": Color("ff7a2a"), "mare": Color("5ab8ff"), "raio": Color("fff09a"), "cura": Color("e07ad0"), "orbes": Color("b08aff")}
const COR_AVISO := Color(1.0, 0.25, 0.15, 0.3)

var tipo := ""
var forma := 0 ## 0 comum, 1 desperta, 2 ascensa (só almas)
var dados := {}
var chefe := false
var casa := Vector3.ZERO
var em_luta := false

var _estado := Estado.OCIOSO
var _tempo := 0.0
var _alvo: Combatente
var _ataque := {}
var _ponto_ataque := Vector3.ZERO
var _origem_salto := Vector3.ZERO
var _aviso: Node3D
var _marcas: Array[Vector3] = []
var _direcao_ataque := Vector3.BACK
var _enfurecido := false
var _passeio := Vector3.ZERO
var _tempo_passeio := 0.0
var _reavaliar := 0.0
var _forca := 1.0 ## dano conforme o nível
var _molhado := 0.0


## nivel_pedido 0 usa o nível da ficha.
static func nova(tipo_criatura: String, eh_aliado := false, nivel_pedido := 0, forma_dela := 0) -> Criatura:
	var criatura := Criatura.new()
	criatura.forma = forma_dela
	criatura.nivel = nivel_pedido
	criatura.tipo = tipo_criatura
	criatura.dados = Criaturas.DADOS[tipo_criatura]
	criatura.aliado = eh_aliado
	return criatura


func _ready() -> void:
	nome = dados.nome
	nivel = nivel if nivel > 0 else int(dados.nivel)
	nada = dados.get("nada", false)
	voa = dados.get("voa", false)
	chefe = dados.get("chefe", false) and not aliado
	var escala: float = dados.escala
	var diferenca := nivel - int(dados.nivel)
	vida_maxima = float(dados.vida) * maxf(1.0 + 0.16 * diferenca, 0.45)
	_forca = maxf(1.0 + 0.09 * diferenca, 0.5)
	if not aliado:
		vida_maxima *= Opcoes.VIDA_INIMIGO[Opcoes.dificuldade]
	if aliado:
		# Chefes viram companheiros de tamanho e vida razoáveis.
		vida_maxima = (80.0 + nivel * 22.0 + int(Jogo.atributos.espirito) * 6.0) * (1.35 if dados.get("chefe", false) else 1.0) * (1.0 + forma * 0.35) * (1.25 if Jogo.tem("laco_forte") else 1.0)
		escala = minf(escala * (0.72 if dados.get("chefe", false) else 0.95), 1.15) * (1.0 + forma * 0.14)
	vida = vida_maxima
	preparar_colisao(escala)
	corpo = Corpo.criar(dados)
	corpo.scale = Vector3.ONE * escala
	if voa:
		corpo.position.y = 0.5 * escala
	add_child(corpo)
	corpo.rotation.y = randf() * TAU
	if aliado:
		corpo.tornar_espectral()


func _physics_process(delta: float) -> void:
	if morto:
		return
	_tempo += delta
	_reavaliar -= delta
	if Jogo.bloqueado:
		_cancelar_ataque()
		corpo.mover(0.0)
		deslocar(Vector3.ZERO, delta)
		return
	if _atordoado > 0.0:
		_atordoado -= delta
		_cancelar_ataque()
		corpo.mover(0.0)
		deslocar(Vector3.ZERO, delta)
		return
	if not aliado and dados.get("fogo", false) and em_luta:
		_apagar(delta)
	if _reavaliar <= 0.0:
		_reavaliar = 0.3
		_escolher_alvo()
	match _estado:
		Estado.OCIOSO: _ociar(delta)
		Estado.PERSEGUINDO: _perseguir(delta)
		Estado.PREPARANDO: _preparar(delta)
		Estado.RECUPERANDO:
			corpo.mover(0.0)
			deslocar(Vector3.ZERO, delta)
			if _tempo >= float(_ataque.rec) * (0.65 if _enfurecido else 1.0):
				_mudar(Estado.PERSEGUINDO)


## Altura em que o nome aparece, logo acima da cabeça.
func altura_placa() -> float:
	var base: float = {"fera": {"lobo": 1.45, "aranha": 1.15, "cervo": 2.9, "dragao": 2.6}.get(dados.get("fera", ""), 1.6), "golem": 3.0}.get(dados.corpo, 2.1)
	return base * corpo.scale.x + 0.15


## Chuva fere quem é feito de fogo.
func _apagar(delta: float) -> void:
	if not Jogo.mundo.clima.chovendo():
		return
	_molhado += delta
	if _molhado > 2.0:
		_molhado = 0.0
		receber_dano(vida_maxima * 0.012, global_position, false, 0.0)


# --- Decisão -------------------------------------------------------------------

func _escolher_alvo() -> void:
	if _estado == Estado.PREPARANDO or _estado == Estado.RECUPERANDO:
		return
	var visao := VISAO_ALIADO if aliado else (VISAO_CHEFE if chefe else VISAO)
	if em_luta:
		visao *= 2.6 if chefe else 1.8
	elif not aliado:
		visao *= Jogo.mundo.clima.visibilidade()
	var melhor: Combatente
	var menor := visao
	for rival in rivais():
		if aliado and not _aliado_deve_atacar(rival):
			continue
		# Inimigos preferem o jogador às almas.
		var distancia := distancia_ate(rival) * (0.7 if rival is Jogador else 1.0)
		if distancia < menor and (em_luta or aliado or Jogo.mundo.masmorra == null or _enxerga(rival)):
			menor = distancia
			melhor = rival
	if not aliado and Jogo.mundo.masmorra == null and global_position.distance_to(casa) > (LIMITE_CASA_CHEFE if chefe else LIMITE_CASA):
		melhor = null
	_alvo = melhor
	if melhor:
		em_luta = true
		if _estado == Estado.OCIOSO:
			_mudar(Estado.PERSEGUINDO)
	elif _estado == Estado.PERSEGUINDO:
		_desistir()


## Em dungeon, parede esconde.
func _enxerga(rival: Combatente) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(centro(), rival.centro(), 1)).is_empty()


## Almas não provocam chefes nem inimigos parados: só entram em lutas já abertas.
func _aliado_deve_atacar(rival: Combatente) -> bool:
	var criatura := rival as Criatura
	return criatura != null and criatura.em_luta and Jogo.jogador.distancia_ate(rival) < DISTANCIA_TELEPORTE


func _desistir() -> void:
	em_luta = false
	_mudar(Estado.OCIOSO)
	if not aliado:
		curar(vida_maxima)
		_enfurecido = false


func _mudar(novo: Estado) -> void:
	_estado = novo
	_tempo = 0.0


# --- Movimento -----------------------------------------------------------------

func _ociar(delta: float) -> void:
	if aliado:
		_seguir_jogador(delta)
		return
	_tempo_passeio -= delta
	if _tempo_passeio <= 0.0:
		_tempo_passeio = randf_range(2.0, 5.0)
		var destino := casa + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))
		_passeio = (destino - global_position) if randf() < 0.6 and not chefe else Vector3.ZERO
		_passeio.y = 0.0
		if global_position.distance_to(casa) > 6.0:
			_passeio = casa - global_position
	var direcao := _passeio.normalized()
	var ritmo := float(dados.velocidade) * 0.4
	virar_para(direcao, 5.0 * delta)
	deslocar(direcao * ritmo, delta)
	_mexer(ritmo if direcao != Vector3.ZERO else 0.0)


func _mexer(ritmo: float) -> void:
	var humano := corpo as CorpoHumano
	if nadando and humano:
		humano.nadar(ritmo)
		humano.rotation.x = lerp_angle(humano.rotation.x, 1.2 if ritmo > 0.4 else 0.1, 0.1)
		return
	corpo.rotation.x = 0.0
	corpo.mover(ritmo)


func _seguir_jogador(delta: float) -> void:
	var d := Jogo.jogador.global_position - global_position
	d.y = 0.0
	if d.length() > DISTANCIA_TELEPORTE and not (Jogo.jogador.nadando and not nada):
		global_position = Jogo.jogador.global_position + Vector3(randf_range(-2, 2), 0.5, randf_range(-2, 2))
		return
	var ritmo := 0.0
	if d.length() > DISTANCIA_SEGUIR:
		ritmo = clampf(d.length() * 1.5, 2.0, 18.0 if Jogo.jogador.montado else 9.0)
	virar_para(d, 8.0 * delta)
	deslocar(d.normalized() * ritmo, delta)
	_mexer(ritmo)


func _perseguir(delta: float) -> void:
	if not is_instance_valid(_alvo) or _alvo.morto:
		_reavaliar = 0.0
		corpo.mover(0.0)
		deslocar(Vector3.ZERO, delta)
		return
	var d := _alvo.global_position - global_position
	d.y = 0.0
	virar_para(d, 9.0 * delta)
	var distancia := distancia_ate(_alvo)
	var ataque := _ataque_possivel(distancia)
	if not ataque.is_empty() and not nadando:
		_iniciar_ataque(ataque)
		return
	var ritmo := float(dados.velocidade) * (1.25 if _enfurecido or aliado else 1.0)
	deslocar(d.normalized() * ritmo, delta)
	_mexer(ritmo)


# --- Ataque ----------------------------------------------------------------------

func _ataque_possivel(distancia: float) -> Dictionary:
	var opcoes: Array[Dictionary] = []
	for ataque: Dictionary in dados.ataques:
		var alcance := float(dados.alcance) - 0.5
		match ataque.tipo:
			"area": alcance = float(ataque.raio) * 0.6
			"salto": alcance = 8.0
			"projetil": alcance = 13.0
			"linha": alcance = float(ataque.longe) * 0.75
			"chuva": alcance = 14.0
			"sopro": alcance = float(ataque.longe) * 0.7
		var minimo := 2.5 if ataque.tipo == "salto" else 0.0
		# À distância, saltos e projéteis são sorteados aos poucos para não virarem spam.
		if ataque.tipo in ["salto", "projetil", "linha", "chuva", "sopro"] and dados.ataques.size() > 1 and distancia > float(dados.alcance) - 0.5 and randf() > (0.035 if chefe else 0.02):
			continue
		if distancia <= alcance and distancia >= minimo:
			opcoes.append(ataque)
	return opcoes.pick_random() if not opcoes.is_empty() else {}


func _iniciar_ataque(ataque: Dictionary) -> void:
	_ataque = ataque
	_mudar(Estado.PREPARANDO)
	_ponto_ataque = _alvo.global_position
	_origem_salto = global_position
	corpo.mover(0.0)
	corpo.atacar(ataque.get("anim", ""), ataque.prep, ataque.rec)
	_marcas.clear()
	_direcao_ataque = frente()
	if ataque.tipo in ["linha", "sopro"]:
		virar_para(_alvo.global_position - global_position, 1.0)
		_direcao_ataque = frente()
	if ataque.tipo == "chuva":
		for i in int(ataque.quantos):
			var longe := 0.0 if i == 0 else randf_range(2.0, 7.5)
			_marcas.append(_ponto_ataque + Vector3(1, 0, 0).rotated(Vector3.UP, randf() * TAU) * longe)
	if aliado:
		return
	corpo.piscar(COR_AVISO, float(ataque.prep))
	match ataque.tipo:
		"area": _aviso = Efeitos.aviso_circular(global_position, ataque.raio, ataque.prep)
		"salto": _aviso = Efeitos.aviso_circular(_ponto_ataque, ataque.raio, ataque.prep)
		"linha": _aviso = Efeitos.aviso_faixa(global_position, _direcao_ataque, ataque.longe, float(ataque.raio) * 2.0, ataque.prep)
		"sopro": _aviso = Efeitos.aviso_leque(global_position, _direcao_ataque, ataque.longe, ABERTURA_SOPRO, ataque.prep)
		"chuva":
			for marca in _marcas:
				Efeitos.aviso_circular(marca, ataque.raio, ataque.prep)


func _preparar(delta: float) -> void:
	var progresso := _tempo / float(_ataque.prep)
	if _ataque.tipo == "salto":
		_saltar(progresso)
	else:
		if progresso < 0.6 and is_instance_valid(_alvo) and not _ataque.tipo in ["linha", "sopro"]:
			virar_para(_alvo.global_position - global_position, 6.0 * delta)
		deslocar(Vector3.ZERO, delta)
	if progresso >= 1.0:
		_golpear()
		_mudar(Estado.RECUPERANDO)


## Agacha na primeira metade e voa em arco até o ponto marcado na segunda.
func _saltar(progresso: float) -> void:
	var voo := clampf((progresso - 0.5) * 2.0, 0.0, 1.0)
	if voo <= 0.0:
		return
	var ponto := _origem_salto.lerp(_ponto_ataque, voo)
	ponto.y = maxf(Jogo.mundo.altura(Vector2(ponto.x, ponto.z)), 0.0 if Jogo.mundo.masmorra == null else -INF) + sin(voo * PI) * 2.6
	global_position = ponto
	velocity = Vector3.ZERO


func _golpear() -> void:
	var dano := float(dados.dano) * float(_ataque.dano) * _forca * randf_range(0.9, 1.1)
	if aliado:
		dano = (5.0 + nivel * 2.6) * float(_ataque.dano) * (0.8 + int(Jogo.atributos.espirito) * 0.012) * (1.0 + forma * 0.3) * (1.0 + Jogo.bonus("alma") * 0.01) * (1.25 if Jogo.tem("comunhao") else 1.0)
	else:
		dano *= Opcoes.DANO_INIMIGO[Opcoes.dificuldade]
	match _ataque.tipo:
		"projetil":
			if is_instance_valid(_alvo):
				var quantos := int(_ataque.get("quantos", 1))
				for i in quantos:
					Projetil.lancar(self, _alvo, dano, Corpo.COR_ESPECTRAL if aliado else COR_DO_TIRO.get(dados.habilidade, Color("ff7a4d")), (i - (quantos - 1) * 0.5) * 0.3)
		"linha":
			var de := global_position
			var ate := _onde_para(de, _direcao_ataque * float(_ataque.longe))
			Efeitos.rastro(de, ate, COR_DO_TIRO.get(dados.habilidade, Color("ffb27a")))
			create_tween().tween_property(self, "global_position", ate, 0.14)
			Audio.tocar("corte", -2.0)
			for rival in rivais():
				var perto := Geometry3D.get_closest_point_to_segment(rival.global_position, de, ate)
				if perto.distance_to(rival.global_position) < float(_ataque.raio) + rival.raio:
					rival.receber_dano(dano, de, false, 7.0)
		"sopro":
			Efeitos.sopro(centro(), _direcao_ataque, _ataque.longe, COR_DO_TIRO.get(dados.habilidade, Color("ff7a2a")))
			Audio.tocar("magia", 0.0)
			for rival in rivais():
				var d := rival.global_position - global_position
				d.y = 0.0
				if d.length() < float(_ataque.longe) + rival.raio and _direcao_ataque.angle_to(d) < ABERTURA_SOPRO:
					rival.receber_dano(dano, global_position)
		"chuva":
			Audio.tocar("terremoto", -4.0)
			for marca in _marcas:
				Efeitos.impacto(marca, _ataque.raio, COR_DO_TIRO.get(dados.habilidade, Color("ffb27a")))
				for rival in rivais():
					if Vector2(rival.global_position.x - marca.x, rival.global_position.z - marca.z).length() <= float(_ataque.raio) + rival.raio * 0.5:
						rival.receber_dano(dano, marca, false, 5.0)
		"corpo":
			Efeitos.arco(centro(), corpo.rotation.y, float(dados.alcance), Color("ff9a8a") if not aliado else Corpo.COR_ESPECTRAL, chefe)
			for rival in rivais():
				var d := rival.global_position - global_position
				d.y = 0.0
				if distancia_ate(rival) <= float(dados.alcance) and frente().angle_to(d) < deg_to_rad(65):
					rival.receber_dano(dano, global_position)
		_:
			Efeitos.impacto(global_position, _ataque.raio)
			Audio.tocar("terremoto", -4.0)
			Jogo.jogador.tremer(0.25)
			for rival in rivais():
				if distancia_ate(rival) + raio <= float(_ataque.raio):
					rival.receber_dano(dano, global_position, false, 9.0)
	_aviso = null


## Até onde a investida vai sem entrar em parede nem cair no vazio.
func _onde_para(de: Vector3, salto: Vector3) -> Vector3:
	var consulta := PhysicsRayQueryParameters3D.create(de + Vector3.UP, de + Vector3.UP + salto, 1)
	var batida := get_world_3d().direct_space_state.intersect_ray(consulta)
	var ate: Vector3 = (batida.position as Vector3) - salto.normalized() * (raio + 0.3) - Vector3.UP if not batida.is_empty() else de + salto
	var plano := Vector2(ate.x, ate.z)
	if not Jogo.mundo.pisavel(plano, nada or voa):
		return de + salto.normalized() * 0.5
	ate.y = Jogo.mundo.altura(plano) + 0.1
	return ate


func _cancelar_ataque() -> void:
	if _estado != Estado.PREPARANDO:
		return
	if is_instance_valid(_aviso):
		_aviso.queue_free()
	_aviso = null
	_mudar(Estado.PERSEGUINDO)


# --- Dano --------------------------------------------------------------------------

func receber_dano(valor: float, origem: Vector3, critico := false, forca_empurrao := 4.0) -> bool:
	if not super(valor, origem, critico, forca_empurrao):
		return false
	em_luta = true
	_reavaliar = minf(_reavaliar, 0.05)
	if chefe and not _enfurecido and not morto and vida < vida_maxima * 0.5:
		_enfurecido = true
		enfureceu.emit(self)
	return true


## Chefes resistem a atordoamentos longos.
func atordoar(segundos: float) -> void:
	super(segundos * (0.25 if chefe else 1.0))


func _ao_morrer() -> void:
	_cancelar_ataque()
	corpo.morrer()
	Audio.tocar("morte", -6.0)
